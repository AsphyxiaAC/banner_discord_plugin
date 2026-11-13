#define PLUGIN_NAME                   "[L4D1 & L4D2] sm_join on Tank death"
#define PLUGIN_AUTHOR                 "Mart y Asphyxia"
#define PLUGIN_DESCRIPTION            "Call sm_join when Tank dies"
#define PLUGIN_VERSION                "1.0.1"
#define PLUGIN_URL                    ""

public Plugin myinfo =
{
    name        = PLUGIN_NAME,
    author      = PLUGIN_AUTHOR,
    description = PLUGIN_DESCRIPTION,
    version     = PLUGIN_VERSION,
    url         = PLUGIN_URL
}

#include <sourcemod>
#include <sdktools>
#include <sdkhooks>

#pragma semicolon 1
#pragma newdecls required

#define TEAM_INFECTED 3
#define TEAM_SURVIVOR 1

bool g_bEventsHooked;
bool g_bCvar_Enabled = true;
static bool bLeft4DeadTwo;

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
    EngineVersion engine = GetEngineVersion();
    if (engine != Engine_Left4Dead && engine != Engine_Left4Dead2)
    {
        strcopy(error, err_max, "This plugin only runs in \"Left 4 Dead\" and \"Left 4 Dead 2\" game");
        return APLRes_SilentFailure;
    }
    bLeft4DeadTwo = ( engine == Engine_Left4Dead2 );
    return APLRes_Success;
}

public void OnConfigsExecuted()
{
    HookEvents();
}

void HookEvents()
{
    if (g_bCvar_Enabled && !g_bEventsHooked)
    {
        g_bEventsHooked = true;

        //HookEvent("player_death", Event_PlayerDeath);
	HookEvent("tank_killed", Event_TankKilled);
        HookEvent("tank_frustrated", Event_TankFrustrated);
        HookEvent("round_start", Event_RoundStart);

        return;
    }

    if (!g_bCvar_Enabled && g_bEventsHooked)
    {
        g_bEventsHooked = false;

        //UnhookEvent("player_death", Event_PlayerDeath);
	UnhookEvent("tank_killed", Event_TankKilled);
        UnhookEvent("tank_frustrated", Event_TankFrustrated);
        UnhookEvent("round_start", Event_RoundStart);

        return;
    }
}

void Event_TankKilled(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    JoinBackToSurvivor(client);
    if (GetTankCount_Human() <= 1)
    {
    		ServerCommand("sm_acvar l4d2_scripted_hud_hud1_visible 1");
		ServerCommand("sm_acvar l4d2_scripted_hud_hud2_visible 0");
		CreateTimer(0.1, Timer_Tank_Human, TIMER_FLAG_NO_MAPCHANGE);
    }
}

void Event_TankFrustrated(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    JoinBackToSurvivor(client);
}

void Event_RoundStart(Event event, const char[] name, bool dontBroadcast)
{
    for (int client = 1; client <= MaxClients; client++)
    {
        JoinBackToSurvivor(client);
    }
}

void JoinBackToSurvivor(int client)
{
    if (!IsValidClient(client))
        return;

    if (IsFakeClient(client))
        return;

    if (GetClientTeam(client) == TEAM_INFECTED)
        FakeClientCommand(client, "sm_afk");
    if (GetClientTeam(client) == TEAM_SURVIVOR)
        FakeClientCommand(client, "sm_join");
    Hud_Tank_Human();	
}

void Hud_Tank_Human()
{
  	if (GetTankCount_Human() >= 1)
  	{
  	ServerCommand("sm_acvar l4d2_scripted_hud_update_interval 0.1");
  	ServerCommand("sm_acvar l4d2_scripted_hud_hud2_visible 1");
  	ServerCommand("sm_acvar l4d2_scripted_hud_hud1_visible 0");
	return;
  	}
    	if (GetTankCount_Human() <= 1)
    	{
    	ServerCommand("sm_acvar l4d2_scripted_hud_hud1_visible 1");
	ServerCommand("sm_acvar l4d2_scripted_hud_hud2_visible 0");
	CreateTimer(0.1, Timer_Tank_Human, TIMER_FLAG_NO_MAPCHANGE);
	return;
    	}
}

public Action Timer_Tank_Human(Handle hTimer, any client) {
  ServerCommand("sm_acvar l4d2_scripted_hud_update_interval 3.0");
  if (GetTankCount_Human() < 0)
  {
  Hud_Tank_Human();
  return Plugin_Stop;
  }
  return Plugin_Continue;
}

bool IsValidClientIndex(int client)
{
    return (1 <= client <= MaxClients);
}

bool IsValidClient(int client)
{
    return (IsValidClientIndex(client) && IsClientInGame(client));
}

int GetTankCount_Human()
{
	int iCount = 0;
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsClientInGame(i) && GetClientTeam(i) == 3 && GetEntProp(i, Prop_Send, "m_zombieClass") == ( bLeft4DeadTwo ? 8 : 5 ) && IsPlayerAlive(i))
		{
			iCount += 1;
		}
	}
	return iCount;
}