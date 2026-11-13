#pragma semicolon 1
#pragma newdecls required
#include <sourcemod>
#include <sdkhooks>
#include <sdktools>
#include <colors>

#define TEAM_SURVIVOR				 2
#define TEAM_INFECTED				 3
#define LIST_PLAYERS		1
#define L4D1_ZOMBIECLASS_TANK		 5
#define L4D2_ZOMBIECLASS_TANK		 8

bool g_bL4D2;
int g_iTankClass;
int ZC_TANK;

Handle g_tTimerSpawnTank;
float g_fTimerSpawnTank = 60.0;

public Plugin myinfo = 
{
    name = "Coop Human Tank",
    author = "Asphyxia",
    description = "Human Tank Coop",
    url = ""
}

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
	EngineVersion engine = GetEngineVersion();
	g_bL4D2 = (engine == Engine_Left4Dead2);
	g_iTankClass = (g_bL4D2 ? L4D2_ZOMBIECLASS_TANK : L4D1_ZOMBIECLASS_TANK);

	return APLRes_Success;
}

public void OnPluginStart()
{
	static char game[12];
	GetGameFolderName(game, 12);
	if (StrEqual(game, "left4dead2", true))
	{
		ZC_TANK = 8;
	}
	else
	{
		ZC_TANK = 5;
	}

	RegServerCmd("sm_spawn_tank", SpawnHumanTank, "Spawn human tank in coop");
	RegAdminCmd("sm_tankplayer", Command_SpawnHumanTankPlayer, ADMFLAG_CHEATS, "sm_tankplayer <#userid|name>");
	RegAdminCmd("sm_tankme", SpawnHumanTankMe, ADMFLAG_CHEATS, "Spawn human tank in coop");

	HookEvent("round_start", Event_RoundStart);
	HookEvent("round_end", Event_RoundEnd);
}

void Event_RoundStart(Event event, const char[] name, bool dontBroadcast)
{
	delete g_tTimerSpawnTank;
	g_tTimerSpawnTank = CreateTimer(g_fTimerSpawnTank, TimerSpawnTank, _, TIMER_REPEAT);
}

void Event_RoundEnd(Event event, const char[] name, bool dontBroadcast)
{
	delete g_tTimerSpawnTank;
}

Action TimerSpawnTank(Handle timer)
{
	if (!HasAnySurvivorLeftSafeArea())
		return Plugin_Continue;

	if (GetHumanCount() < LIST_PLAYERS)
		return Plugin_Continue;

	if (HasAnyTankAlive())
		return Plugin_Continue;

	int userid = GetRandomUserId();

	if (userid == 0)
		return Plugin_Continue;

	ServerCommand("sm_tankplayer #%i", userid);

	return Plugin_Continue;
}

int GetRandomUserId()
{
	ArrayList aList = new ArrayList();

	for (int client = 1; client <= MaxClients; client++)
	{
		if (!IsClientInGame(client))
			continue;

		if (IsFakeClient(client))
			continue;

		if (GetClientTeam(client) != 2) /*SURVIVOR*/
			continue;

		aList.Push(client);
	}

	int selected_userid = 0;

	if (aList.Length > 0)
	{
		selected_userid = GetClientUserId(aList.Get(GetRandomInt(0, aList.Length - 1)));
	}

	return selected_userid;
}

public Action SpawnHumanTank(int args)
{
	int surv;
	if (args < 1)
	{
		//surv = GetHumanSurvivor();
	}
	else
	{
		static char arg[8];
		GetCmdArg(1, arg, 8);
	}
	if (surv)
	{
		ChangeClientTeam(surv, 3);
		CreateTimer(1.0, CheckHumanTeam, surv, 2);
		char command[8] = "z_spawn";
		int flags = GetCommandFlags(command);
		SetCommandFlags(command, flags & -FCVAR_CHEAT);
		FakeClientCommand(surv, "z_spawn tank");
		SetCommandFlags(command, flags);
		return Plugin_Continue;
	}
	return Plugin_Continue;
}

public Action SpawnHumanTankMe(int client, int args)
{
	ChangeClientTeam(client, 3);
	CreateTimer(1.0, CheckHumanTeam, client, TIMER_FLAG_NO_MAPCHANGE);
	char command[] = "z_spawn";
	int flags = GetCommandFlags(command);
	SetCommandFlags(command, flags & -FCVAR_CHEAT);
	FakeClientCommand(client, "z_spawn tank");
	SetCommandFlags(command, flags);
	return Plugin_Continue;
}

public Action CheckHumanTeam(Handle timer, any surv)
{
	if (IsClientInGame(surv) && GetClientTeam(surv) == 3 && !IsFakeClient(surv))
	{
		if (!IsPlayerTank(surv) || !IsPlayerAlive(surv))
		{
			ChangeClientTeam(surv, 1);
		}
	}
	return Plugin_Continue;
}

bool IsPlayerTank(int client)
{
	//return ZC_TANK == GetEntProp(client, PropType:0, "m_zombieClass", 4, 0);
	return (GetEntProp(client, Prop_Send, "m_zombieClass") == ZC_TANK);
}

public Action Command_SpawnHumanTankPlayer(int client, int args)
{
	if (args == 1)
	{
		static char arg[68];
		GetCmdArg(1, arg, 65);
		static char target_name[64];
		int target_list[65];
		int target_count;
		bool tn_is_ml;
		int targetclient;
		if (0 >= (target_count = ProcessTargetString(arg, client, target_list, 65, 0, target_name, 64, tn_is_ml)))
		{
			ReplyToTargetError(client, target_count);
			return Plugin_Handled;
		}
		CPrintToChatAll("\n{blue}ඞ {green}[{olive}AMONG-US{green}] {olive}+ {blue}%s {default}Es El Impostor {green}- {olive}Tank\n ", target_name);
		for (int i = 1; i <= target_count; i++)
		{
			targetclient = target_list[i];
			ChangeClientTeam(targetclient, 3);
			CreateTimer(1.0, CheckHumanTeam, targetclient, TIMER_FLAG_NO_MAPCHANGE);

			char command[] = "z_spawn";
			int flags = GetCommandFlags(command);
			SetCommandFlags(command, flags & -FCVAR_CHEAT);
			FakeClientCommand(targetclient, "z_spawn tank");
			SetCommandFlags(command, flags);
		}
		return Plugin_Handled;
	}
	ReplyToCommand(client, "sm_tankplayer <#userid|name>");
	return Plugin_Handled;
}

int g_iEntTerrorPlayerManager = INVALID_ENT_REFERENCE;
bool HasAnySurvivorLeftSafeArea()
{
	int entity = EntRefToEntIndex(g_iEntTerrorPlayerManager);

	if (entity == INVALID_ENT_REFERENCE)
		entity = FindEntityByClassname(-1, "terror_player_manager");

	if (entity == INVALID_ENT_REFERENCE)
	{
		g_iEntTerrorPlayerManager = INVALID_ENT_REFERENCE;
		return false;
	}

	g_iEntTerrorPlayerManager = EntIndexToEntRef(entity);

	return (GetEntProp(entity, Prop_Send, "m_hasAnySurvivorLeftSafeArea") == 1);
}

int GetHumanCount()
{
	int count;

	for(int client = 1; client <= MaxClients; client++)
	{
		if (!IsClientInGame(client))
			continue;

		if (IsFakeClient(client))
			continue;

		count++;
	}

	return count;
}

bool HasAnyTankAlive()
{
	for (int client = 1; client <= MaxClients; client++)
	{
		if (!IsClientInGame(client))
			continue;

		if (GetClientTeam(client) != TEAM_INFECTED)
			continue;

		if (!IsPlayerAlive(client))
			continue;

		if (GetZombieClass(client) != g_iTankClass)
			continue;

		return true;
	}

	return false;
}

int GetZombieClass(int client)
{
	return (GetEntProp(client, Prop_Send, "m_zombieClass"));
}