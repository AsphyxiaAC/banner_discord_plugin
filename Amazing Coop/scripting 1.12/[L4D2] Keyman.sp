#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <sdkhooks>
#include <colors>
#include <left4dhooks>
#include <regex>

#define DATA "01/15/2017"
#define PLUGIN_VERSION "2.1"
#define CVAR_FLAGS 0
#define MAXLENGTH 128

#define ASC_PLAYER_PRO 5000
#define TEAM_SURVIVORS 2
#define TEAM_INFECTED 3
#define ZC_TANK 8

#define UNLOCK 0
#define LOCK 1
#define STARTROOM_MAX_DIST 1000
#define FLAG_IGNORE_USE 32768

#define SAFEDOOR_MODEL_01 "checkpoint_door_01.mdl"
#define SAFEDOOR_MODEL_02 "checkpoint_door_-01.mdl"

#define PANIC_SOUND "npc/mega_mob/mega_mob_incoming.wav"
#define SOUND_VOTE_SELECT "ui/alert_clink.wav"
#define SOUND_VOTE_WINNER "ui/critical_event_1.wav"
#define SOUND_VOTE_LOSER "ui/beep_error01.wav"

// ======================================================
// 🔧 Variables Globales Principales
// ======================================================
Handle g_hTimer;               // Timer general (Lockdown / antifarm)
Handle g_hKillTimer = null;    // Timer persistente del modo Lockdown ("AntiPussy")

int g_iClock;                  // Contador general Lockdown
int g_iUseCounter;             // Número de veces que se ha intentado usar la puerta
int g_iCountDown;              // Contador de segundos activo (door countdown)
int g_iSecs;                   // Segundos restantes en antifarm
int g_iPlayerUseCounter[MAXPLAYERS+1];  // Contador de usos por jugador

int g_iSafetyLock;             // Estado del seguro (LOCK / UNLOCK)
int g_iIdKeyman;               // ID del Keyman actual
int g_iIdGoal;                 // ID de la puerta objetivo

float g_GameTime[MAXPLAYERS+1]; // Tiempo de acción por jugador
float g_fSec;                   // Tiempo anti-spam (configurable por CVAR)

bool g_bInSafeRoom[MAXPLAYERS+1];  // Estado de los jugadores dentro del refugio
bool g_bIsTimerOpen;               // Si la cuenta regresiva de la puerta está activa
bool g_bIsAntifarmOn;              // Si el modo antifarm está activo
bool g_bTempBlock;                 // Bloqueo temporal de acciones
bool g_IsFinalMap;                 // Si el mapa actual es el final
bool g_IsFirstMap;                 // Si el mapa actual es el primero
bool g_IsStandartMap;              // Si es una campaña estándar
bool bRoundEnd = false;            // Se activa al terminar la ronda
bool bAnnounce = true;             // Mostrar mensajes al morir
bool g_bHasVoted[MAXPLAYERS + 1];  // ✅ NUEVO: control de votos individuales
bool g_bDoorAlreadyOpened;      // La puerta ya fue abierta definitivamente

// ======================================================
// 🎯 Variables de configuración visual y sonidos
// ======================================================
char MapName[55];                          // Nombre del mapa actual
char SoundNotice[MAXLENGTH]   = "doors/latchlocked2.wav"; // Sonido de bloqueo
char SoundDoorOpen[MAXLENGTH] = "doors/door_squeek1.wav"; // Sonido de apertura

int DOOR_LOCKED_COLOR[3]   = {244, 67, 54};   // Color glow de puerta bloqueada
int DOOR_UNLOCKED_COLOR[3] = {76, 175, 80};   // Color glow de puerta desbloqueada

// ======================================================
// 🧩 Variables de sistema de votación
// ======================================================
static int g_iYesCount, g_iNoCount, g_iVoters, g_iPlayers;
static bool g_bAllVoted;
ConVar g_hTimout;    // Duración del tiempo de votación
int g_iSeconds;      // Segundos restantes del proceso de votación

// ======================================================
// ⚙️ CVARs de tiempos configurables
// ======================================================
ConVar gC_TimeToDie;          // Tiempo para entrar al refugio o morir
ConVar gC_TimeNextTry;        // Tiempo antes de poder abrir puerta otra vez
ConVar gC_DoorUnlockTime;     // Tiempo de cuenta regresiva del Keyman
ConVar gC_AntiSpamTime;       // Tiempo entre intentos de uso de puerta
ConVar gC_AntiFarmDelay;      // Tiempo de espera antes de activar antifarm
ConVar gC_AntiFarmSecs;       // Duración total del antifarm antes de activarse
ConVar gC_TimerLoad1;         // Tiempo para ejecutar cfg post-apertura
ConVar gC_TimerLoad2;         // Tiempo para lanzar segunda horda
ConVar gC_LockdownLoop;       // Intervalo entre verificaciones Lockdown (muerte fuera del refugio)
ConVar gC_UseTYSTATS;         // 0 = Usa TYSTATS_GetPoints(), 1 = modo aleatorio
ConVar gC_TankAlerts;         // Activa o desactiva los avisos del Tank
ConVar gC_VotePersist; 	      // control de cierre del menú de votación

public Plugin myinfo =
{
	name = "[L4D2] Keyman",
	author = "ztar, SupermenCJ, Aleexxx (Rework by Asphyxia)",
	description = "Only Keyman can open saferoom door.",
	version = PLUGIN_VERSION,
	url = "amazing_coop.com"
};

public void OnPluginStart()
{
	LoadTranslations("tool_keyman.phrases");
	// ==========================
	// 🔧 Tiempos configurables
	// ==========================
	g_hTimout 	    = CreateConVar("sm_keyman_time_vote", "20.0", 	"Segundos de votacion", CVAR_FLAGS, true, 5.0, true, 30.0);
	gC_AntiFarmSecs     = CreateConVar("sm_keyman_antifarm_secs", "50", 	"Duración total (en segundos) del contador antifarm antes de activarse.", CVAR_FLAGS, true, 10.0, true, 300.0 );
	gC_DoorUnlockTime   = CreateConVar("sm_keyman_door_unlock_time", "30", 	"Tiempo de cuenta regresiva del Keyman al abrir la puerta. [DOOR OPENED]", CVAR_FLAGS, true, 5.0, true, 300.0);
	gC_AntiFarmDelay    = CreateConVar("sm_keyman_antifarm_delay", "40", 	"Retraso antes de que el modo antifarm empiece tras las primeras acciones.", CVAR_FLAGS, true, 10.0, true, 300.0);
	gC_TimerLoad1       = CreateConVar("sm_keyman_loadcfg_delay", "10", 	"Tiempo que espera el plugin tras abrir la puerta antes de ejecutar el archivo checkpointreached.cfg", CVAR_FLAGS, true, 1.0, true, 60.0);
	gC_TimerLoad2       = CreateConVar("sm_keyman_horde_delay", "10", 	"Tiempo tras abrir la puerta para lanzar la segunda horda", CVAR_FLAGS, true, 1.0, true, 120.0);
	gC_TimeNextTry      = CreateConVar("sm_keyman_time_for_next_try", 	"5", "Tiempo (segundos) antes de volver a intentar abrir la puerta", CVAR_FLAGS, true, 1.0, true, 30.0);
	gC_AntiSpamTime     = CreateConVar("sm_keyman_antispam_time", 		"3.0", "Tiempo mínimo entre intentos de uso de puerta por un mismo jugador. (anti-spam)", CVAR_FLAGS, true, 0.5, true, 10.0);
	gC_TimeToDie        = CreateConVar("sm_keyman_time_to_die", 		"90", "Tiempo (segundos) que los jugadores tienen para entrar al refugio antes de morir", CVAR_FLAGS, true, 10.0, true, 300.0);
	gC_LockdownLoop     = CreateConVar("sm_keyman_lockdown_loop", 		"2.0", "Intervalo entre verificaciones Lockdown para matar clientes fuera del saferoom al terminar contador", CVAR_FLAGS, true, 0.5, true, 10.0);
	gC_UseTYSTATS 	    = CreateConVar("sm_keyman_use_tystats", 		"1", "0 = Usar TYSTATS_GetPoints() para seleccionar Keyman, 1 = No usar (modo aleatorio)", FCVAR_NOTIFY, true, 0.0, true, 1.0);
	gC_TankAlerts 	    = CreateConVar("sm_keyman_tank_alerts", 		"0", "Muestra mensajes y avisos cuando aparece un Tank (1 = habilitado, 0 = desactivado)", CVAR_FLAGS, true, 0.0, true, 1.0 );
	gC_VotePersist      = CreateConVar("sm_keyman_vote_persist", 		"1", "0 = cerrar menú al votar o terminar tiempo, 1 = mantener menú abierto hasta que finalice el tiempo.", CVAR_FLAGS, true, 0.0, true, 1.0);

	// Cargar valores iniciales
	g_fSec = gC_AntiSpamTime.FloatValue;
	g_iSecs = gC_AntiFarmDelay.IntValue;

	HookEvent("player_death", Event_Player_Death);
	HookEvent("player_use", Event_Player_Use);
	HookEvent("round_start", Event_Round_Start);
	HookEvent("player_team", Event_Join_Team);
	HookEvent("player_spawn", Event_PlayerSpawn);
	HookEvent("item_pickup", Event_RoundStartAndItemPickup);
	HookEvent("bot_player_replace", OnBotPlayerReplace);
	HookEvent("round_end", Event_RoundEnd, EventHookMode_PostNoCopy);
	HookEvent("mission_lost", Event_RoundEnd, EventHookMode_PostNoCopy);
	HookEvent("map_transition", Event_RoundEnd, EventHookMode_PostNoCopy);
	HookEvent("player_left_checkpoint", OnPlayerLeftCheckpoint);
	HookEvent("player_entered_checkpoint", OnPlayerEnteredCheckpoint);

	RegAdminCmd("sm_initdoor", Command_InintDoor, ADMFLAG_CONFIG);
	RegAdminCmd("sm_checkweapons", Command_CheckWeapons, ADMFLAG_CONFIG);
	RegAdminCmd("sm_keyman_random", Command_SetRandomKeyman, ADMFLAG_ROOT, "Selects a random Keyman.");
	RegAdminCmd("sm_keyman_menu", Command_KeymanMenu, ADMFLAG_ROOT, "Opens a menu to manually choose the Keyman.");
}

native int TYSTATS_GetPoints(int client);

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
	MarkNativeAsOptional("TYSTATS_GetPoints");
	return APLRes_Success;
}

stock void L4D2_SetEntGlow(int entity, L4D2GlowType type, int range, int minrange, const int color[3], bool flashing)
{
	if (!IsValidEntity(entity))
		return;

	SetEntProp(entity, Prop_Send, "m_iGlowType", view_as<int>(type));
	SetEntProp(entity, Prop_Send, "m_nGlowRange", range);
	SetEntProp(entity, Prop_Send, "m_nGlowRangeMin", minrange);
	SetEntProp(entity, Prop_Send, "m_glowColorOverride",
		color[0] + (color[1] << 8) + (color[2] << 16));
	SetEntProp(entity, Prop_Send, "m_bFlashing", flashing ? 1 : 0);
}

public void OnMapStart()
{
	PrecacheSound(SoundNotice, true);
	PrecacheSound(SoundDoorOpen, true);
	PrecacheSound("ambient/alarms/klaxon1.wav", true);
	PrecacheSound("ui/beep07.wav", true);
	PrecacheSound("level/highscore.wav", true);
	PrecacheSound(PANIC_SOUND, true);
	PrecacheSound(SOUND_VOTE_SELECT, true);
	PrecacheSound(SOUND_VOTE_WINNER, true);
	PrecacheSound(SOUND_VOTE_LOSER, true);
	GetCurrentMap(MapName, sizeof(MapName));

	g_IsFirstMap = L4D_IsFirstMapInScenario();
	g_IsStandartMap = b_StandartMap();
	g_IsFinalMap = L4D_IsMissionFinalMap();

	ResetTimer();
}

public Action Event_RoundEnd(Event event, const char[] name, bool dontBroadcast)
{
	bRoundEnd = true; // marcar que terminó la ronda

	// detener cualquier timer activo del sistema de ejecuciones
	if (g_hKillTimer != null)
	{
		KillTimer(g_hKillTimer);
		g_hKillTimer = null;
	}

	ResetTimer();
	return Plugin_Continue;
}

public Action Event_Join_Team(Event event, const char[] name, bool dontBroadcast)
{
	int client = GetClientOfUserId(GetEventInt(event, "userid"));
	int clientTeam = GetEventInt(event, "team");
	bool isBot = GetEventBool(event, "isbot");

	if (!IsValidEntity(client) || isBot)
		return Plugin_Continue;

	if (clientTeam == TEAM_SURVIVORS && !g_bDoorAlreadyOpened)
		SelectKeyman();

	return Plugin_Continue;
}

public void OnClientDisconnect(int client)
{
	if (!IsValidEntity(client))
		return;

	// Solo reasignar si la puerta aún NO fue abierta
	if (client == g_iIdKeyman && !g_bDoorAlreadyOpened)
	{
		SelectKeyman(true);
	}

	g_bHasVoted[client] = false;

	if (g_iVoters > 0)
		g_iVoters--;
}

public Action Event_Round_Start(Event event, const char[] name, bool dontBroadcast)
{
	bRoundEnd = false; // 🔁 Reiniciar bandera de ronda activa (importante para _AntiPussy)

	g_bIsAntifarmOn = false;
	g_iUseCounter = 0;
	g_bIsTimerOpen = false;
	g_bTempBlock = false;
	g_iSecs = gC_AntiFarmDelay.IntValue;

	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsValidEntity(i) && IsClientInGame(i))
		{
			g_iPlayerUseCounter[i] = 0;
			if (GetClientTeam(i) == TEAM_SURVIVORS)
				g_bInSafeRoom[i] = false;
		}
	}

	CreateTimer(30.0, RoundStartDelay);
	return Plugin_Continue;
}

public void OnClientConnected(int client)
{
	g_iPlayerUseCounter[client] = 0;
}

public Action Event_PlayerSpawn(Event event, const char[] name, bool dontBroadcast)
{
	int client = GetClientOfUserId(GetEventInt(event, "userid"));

	if (client > 0 && IsClientInGame(client) && GetClientTeam(client) == TEAM_SURVIVORS && IsValidEntity(client))
		CreateTimer(1.2, TimerCheckSafeRoom, client, TIMER_FLAG_NO_MAPCHANGE);

	return Plugin_Continue;
}

public Action OnBotPlayerReplace(Event event, const char[] name, bool dontBroadcast)
{
	TimerCheckSafeRoom(INVALID_HANDLE, GetClientOfUserId(GetEventInt(event, "player")));
	return Plugin_Continue;
}

public Action TimerCheckSafeRoom(Handle timer, any client)
{
	if (client <= 0 || !IsClientConnected(client) || !IsClientInGame(client) || !IsPlayerAlive(client) || GetClientTeam(client) != TEAM_SURVIVORS)
		return Plugin_Stop;

	float vec[3], vecPlayer[3];
	GetClientAbsOrigin(client, vecPlayer);

	for (int i = 1; i <= MaxClients; i++)
	{
		if (client != i && g_bInSafeRoom[i] && IsClientConnected(i) && IsClientInGame(i) && IsPlayerAlive(i) && GetClientTeam(i) == TEAM_SURVIVORS)
		{
			GetClientAbsOrigin(i, vec);
			if (FloatAbs(vec[0] - vecPlayer[0]) + FloatAbs(vec[1] - vecPlayer[1]) + FloatAbs(vec[2] - vecPlayer[2]) < 500.0)
			{
				g_bInSafeRoom[client] = true;
				break;
			}
		}
	}
	return Plugin_Stop;
}

public Action Event_RoundStartAndItemPickup(Event event, const char[] name, bool dontBroadcast)
{
	if (g_bTempBlock)
		return Plugin_Continue;

	g_bTempBlock = true;
	CreateTimer(1.0, LockSafeRoom, _, TIMER_FLAG_NO_MAPCHANGE);
	return Plugin_Continue;
}

public Action LockSafeRoom(Handle timer)
{
	if (g_IsFinalMap || StrEqual(MapName, "c10m3_ranchhouse", false) || StrEqual(MapName, "nt03_moria", false))
		return Plugin_Stop;

	float vSurvivor[3], vDoor[3];
	int iEnt = -1;

	while ((iEnt = FindEntityByClassname(iEnt, "prop_door_rotating_checkpoint")) != INVALID_ENT_REFERENCE)
	{
		char model[255];
		GetEntPropString(iEnt, Prop_Data, "m_ModelName", model, sizeof(model));

		if (StrContains(model, SAFEDOOR_MODEL_01, false) != -1 || StrContains(model, SAFEDOOR_MODEL_02, false) != -1)
			continue;

		if (GetEntProp(iEnt, Prop_Data, "m_spawnflags") == FLAG_IGNORE_USE)
			continue;

		GetEntPropVector(iEnt, Prop_Send, "m_vecOrigin", vDoor);
		if (GetVectorDistance(vSurvivor, vDoor) < STARTROOM_MAX_DIST)
			continue;

		g_iIdGoal = iEnt;
		ControlDoor(iEnt, LOCK);
		break;
	}
	g_iSafetyLock = LOCK;
	return Plugin_Stop;
}

public Action Command_InintDoor(int client, int args)
{
	CreateTimer(1.0, LockSafeRoom, _, TIMER_FLAG_NO_MAPCHANGE);
	SelectKeyman();
	return Plugin_Handled;
}

public Action RoundStartDelay(Handle timer, any client)
{
	SelectKeyman();
	return Plugin_Stop;
}
/* ======================================
   Selección del Keyman (Pro / Noob o Aleatorio)
   ====================================== */
stock void SelectKeyman(bool announce = false)
{
	int players_noobs[MAXPLAYERS + 1];
	int players_pro[MAXPLAYERS + 1];
	int counterPro = 0, counterNoob = 0;

	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsValidEntity(i) && IsClientInGame(i) && IsPlayerAlive(i) && !IsFakeClient(i) && GetClientTeam(i) == TEAM_SURVIVORS)
		{
			if (gC_UseTYSTATS.IntValue == 0)
			{
				if (TYSTATS_GetPoints(i) >= ASC_PLAYER_PRO)
					players_pro[counterPro++] = i;
				else
					players_noobs[counterNoob++] = i;
			}
			else
			{
				players_noobs[counterNoob++] = i;
			}
		}
	}

	if (counterPro > 0)
		g_iIdKeyman = players_pro[GetRandomInt(0, counterPro - 1)];
	else if (counterNoob > 0)
		g_iIdKeyman = players_noobs[GetRandomInt(0, counterNoob - 1)];
	else
		g_iIdKeyman = -1;

	if (announce && g_iIdKeyman > 0 && IsClientInGame(g_iIdKeyman))
	{
		for (int i = 1; i <= MaxClients; i++)
		{
			if (IsClientInGame(i) && !IsFakeClient(i))
			{
				CPrintToChat(i, "%T", "New keyman assigned chat", i, g_iIdKeyman);
				PrintHintText(i, "%T", "New keyman assigned hint", i, g_iIdKeyman);
			}
		}
		EmitSoundToAll("ui/alert_clink.wav", SOUND_FROM_PLAYER, SNDCHAN_STATIC, SNDLEVEL_NONE, SND_NOFLAGS, 1.0);	
	}
}

public Action Event_Player_Death(Event event, const char[] name, bool dontBroadcast)
{
	int victim = GetClientOfUserId(GetEventInt(event, "userid"));

	// Solo reasignar si la puerta aún NO fue abierta
	if (victim == g_iIdKeyman && !g_bDoorAlreadyOpened)
	{
		SelectKeyman(true);
	}

	return Plugin_Continue;
}

public Action Event_Player_Use(Event event, const char[] name, bool dontBroadcast)
{
	int client = GetClientOfUserId(GetEventInt(event, "userid"));
	int Entity = GetEventInt(event, "targetid");

	// 🔒 Validación de cliente
	if (client <= 0 || client > MaxClients || !IsClientInGame(client) || IsFakeClient(client))
		return Plugin_Continue;

	// 🔒 Validación de entidad
	if (!IsValidEntity(Entity) || g_IsFinalMap || g_iSafetyLock != LOCK || Entity != g_iIdGoal)
		return Plugin_Continue;

	char entname[MAXLENGTH];
	GetEdictClassname(Entity, entname, sizeof(entname));
	if (!StrEqual(entname, "prop_door_rotating_checkpoint"))
		return Plugin_Continue;

	// ✅ Seguridad adicional por si aún no hay Keyman
	if (g_iIdKeyman <= 0)
		SelectKeyman();

	float fSec = GetGameTime();
	g_iPlayerUseCounter[client]++;
	g_GameTime[client] = fSec;

	if (g_iPlayerUseCounter[client] > 7)
	{
		if ((fSec - g_GameTime[client]) < g_fSec)
		{
			g_iPlayerUseCounter[client] = 0;
			SlapPlayer(client, 0, false);
		}
		else
		{
			g_iPlayerUseCounter[client] = 0;
		}
	}

	if (!g_bIsTimerOpen)
	{
		g_iUseCounter++;
		CheckUseCounter();
	}

	// 🚫 No se puede abrir si hay Tanks vivos
	if (IsTankAlive())
	{
		EmitSoundToAll(SoundNotice, Entity);
		PrintHintText(client, "%T", "All tanks must be killed first", client);
		return Plugin_Continue;
	}

	AcceptEntityInput(Entity, "Lock");
	SetEntProp(Entity, Prop_Data, "m_hasUnlockSequence", LOCK);

	// 🔄 Si el Keyman es inválido, reasignar
	if (!IsValidEntity(g_iIdKeyman) || !IsClientInGame(g_iIdKeyman) || !IsPlayerAlive(g_iIdKeyman) || IsFakeClient(g_iIdKeyman))
	{
		SelectKeyman();
	}

	// ======================================================
	// ==============     MODO ANTIFARM     =================
	// ======================================================
	if (g_bIsAntifarmOn)
	{
		if (!g_bIsTimerOpen)
		{
			if (client == g_iIdKeyman)
			{
				g_bIsTimerOpen = true;
				if (g_iCountDown > g_iSecs)
					g_iCountDown = gC_DoorUnlockTime.IntValue;

				CreateTimer(1.0, TimerDoorCountDown, Entity, TIMER_FLAG_NO_MAPCHANGE | TIMER_REPEAT);

				for (int i = 1; i <= MaxClients; i++)
				{
					if (IsClientInGame(i) && !IsFakeClient(i))
						CPrintToChat(i, "%T", "Keyman unlock door", i, g_iIdKeyman);
				}
			}
			else
			{
				EmitSoundToAll(SoundNotice, Entity);

				// 🔹 Hint (1 de cada 5 veces) muestra quién es el Keyman
				if (GetRandomInt(1, 5) == 1)
				{
					for (int i = 1; i <= MaxClients; i++)
					{
						if (IsClientInGame(i) && !IsFakeClient(i))
							PrintHintText(i, "%T", "The keyman is", i, g_iIdKeyman);
					}
				}
				else
				{
					PrintHintText(client, "%T", "Try to open the door again", client, g_iIdKeyman);
				}

				// 💬 Chat: siempre dice quién puede abrir
				CPrintToChat(client, "%T", "Only keyman can open door", client, g_iIdKeyman);
			}
		}
		else
		{
			if (GetRandomInt(1, 5) == 1)
				PrintHintText(client, "%T", "The door is already unlocked", client, g_iCountDown);
		}
	}

	// ======================================================
	// ==============     MODO NORMAL     ===================
	// ======================================================
	else
	{
		if (client == g_iIdKeyman)
		{
			if (g_iUseCounter > 1 && !g_bIsTimerOpen)
			{
				g_bIsTimerOpen = true;
				if (g_iCountDown > g_iSecs)
					g_iCountDown = gC_DoorUnlockTime.IntValue;

				CreateTimer(1.0, TimerDoorCountDown, Entity, TIMER_FLAG_NO_MAPCHANGE | TIMER_REPEAT);

				for (int i = 1; i <= MaxClients; i++)
				{
					if (IsClientInGame(i) && !IsFakeClient(i))
						CPrintToChat(i, "%T", "Keyman unlock door", i, g_iIdKeyman);
				}
			}
		}
		else
		{
			if (!g_bIsTimerOpen)
			{
				EmitSoundToAll(SoundNotice, Entity);

				// 🔹 Hint aleatorio: quién es el Keyman
				if (GetRandomInt(1, 5) == 1)
				{
					for (int i = 1; i <= MaxClients; i++)
					{
						if (IsClientInGame(i) && !IsFakeClient(i))
							PrintHintText(i, "%T", "The keyman is", i, g_iIdKeyman);
					}
				}
				else
				{
					PrintHintText(client, "%T", "Try to open the door again", client, g_iIdKeyman);
				}

				// 💬 Chat personal al jugador que intenta abrir
				CPrintToChat(client, "%T", "Only keyman can open door", client, g_iIdKeyman);
			}
			else
			{
				if (GetRandomInt(1, 5) == 1)
					PrintHintText(client, "%T", "The door is already unlocked", client, g_iCountDown);
			}
		}
	}

	// ✅ Hook post-apertura
	if (gC_TimeNextTry.IntValue > 0)
		HookSingleEntityOutput(Entity, "OnFullyOpen", DL_OutPutOnFullyOpen);

	return Plugin_Continue;
}

public Action TimerDoorCountDown(Handle timer, any Entity)
{
	if (g_iUseCounter > 0)
	{
		// 🔹 Mientras haya segundos restantes, seguimos mostrando el conteo
		if (g_iCountDown > 0)
		{
			// 🧩 Justo al iniciar la cuenta regresiva: spawnea el primer Tank
			if (g_iCountDown == gC_DoorUnlockTime.IntValue)
			{
				int bot = CreateFakeClient("tank_spawn_start");
				if (bot > 0 && IsFakeClient(bot))
				{
					int flags = GetCommandFlags("z_spawn_old");
					SetCommandFlags("z_spawn_old", flags & ~FCVAR_CHEAT);
					FakeClientCommand(bot, "z_spawn_old tank auto");
					SetCommandFlags("z_spawn_old", flags);
					KickClient(bot);

					// ⚙️ Mostrar mensajes si está activado el CVAR
					if (gC_TankAlerts.BoolValue)
					{
						for (int i = 1; i <= MaxClients; i++)
						{
							if (IsClientInGame(i) && !IsFakeClient(i))
							{
								CPrintToChat(i, "%T", "Tank appeared start chat", i);
								PrintHintText(i, "%T", "Tank appeared start hint", i);
							}
						}
					}
				}
			}

			// 🚨 Emitir sonido de alarma cada segundo durante todo el conteo
			EmitSoundToAll("ambient/alarms/klaxon1.wav", SOUND_FROM_PLAYER, SNDCHAN_STATIC, SNDLEVEL_NONE, SND_NOFLAGS, 1.0);

			// 🕒 Mostrar cuenta regresiva visual (center o hint)
			for (int i = 1; i <= MaxClients; i++)
			{
				if (IsClientInGame(i) && !IsFakeClient(i))
				{
					if (g_iCountDown > 30)
						PrintCenterText(i, "%T", "DOOR OPEN CENTER", i, g_iCountDown);
					else
						PrintHintText(i, "%T", "DOOR OPEN HINT", i, g_iCountDown);
				}
			}

			// 💀 Cuando llega a 1: spawnea Tank final
			if (g_iCountDown == 1)
			{
				ControlDoor(Entity, UNLOCK);

				int bot2 = CreateFakeClient("tank_spawn_final");
				if (bot2 > 0 && IsFakeClient(bot2))
				{
					int flags = GetCommandFlags("z_spawn_old");
					SetCommandFlags("z_spawn_old", flags & ~FCVAR_CHEAT);
					FakeClientCommand(bot2, "z_spawn_old tank auto");
					SetCommandFlags("z_spawn_old", flags);
					KickClient(bot2);

					// ⚙️ Mostrar mensajes si está activado el CVAR
					if (gC_TankAlerts.BoolValue)
					{
						for (int i = 1; i <= MaxClients; i++)
						{
							if (IsClientInGame(i) && !IsFakeClient(i))
							{
								CPrintToChat(i, "%T", "Tank appeared final chat", i);
								PrintHintText(i, "%T", "Tank appeared final hint", i);
							}
						}
					}
				}
			}

			g_iCountDown--;
			return Plugin_Continue;
		}

		// 🚪 Fin del conteo — Acciones normales de apertura (g_iCountDown == 0)
		if (g_bIsTimerOpen)
		{
			// 💥 Sonido especial al finalizar la cuenta regresiva
			EmitSoundToAll("level/highscore.wav", SOUND_FROM_PLAYER, SNDCHAN_STATIC, SNDLEVEL_NONE, SND_NOFLAGS, 1.0);

			EmitSoundToAll(SoundDoorOpen, Entity);
			g_iSafetyLock = UNLOCK;
			g_bDoorAlreadyOpened = true;

			if (FindConVar("hm_mapfinished") != null)
				FindConVar("hm_mapfinished").SetInt(1, false, false);

			ServerCommand("sm_checkweapons");

			if (g_bIsAntifarmOn)
				AntiFarmStop();

			// 🚨 Inicia el sistema Lockdown
			g_iClock = gC_TimeToDie.IntValue - 1;
			g_hTimer = CreateTimer(1.0, NSP_t_Notification, Entity, TIMER_REPEAT);
			bRoundEnd = false;

			CreateTimer(float(gC_TimerLoad1.IntValue), TimerLoadOnEnd1);
			CreateTimer(float(gC_TimerLoad2.IntValue), TimerLoadOnEnd2);

			for (int i = 1; i <= MaxClients; i++)
			{
				if (IsClientInGame(i) && !IsFakeClient(i))
					PrintHintText(i, "%T", "DOOR OPENED", i);
			}
		}
	}
	return Plugin_Stop;
}

public int ControlDoor(int Entity, int Operation)
{
	if (Operation == LOCK)
	{
		AcceptEntityInput(Entity, "Close");
		AcceptEntityInput(Entity, "ForceClosed");
		AcceptEntityInput(Entity, "Lock");
		SetEntProp(Entity, Prop_Data, "m_hasUnlockSequence", LOCK);

		if (g_IsStandartMap)
		{
			L4D2_SetEntGlow(Entity, L4D2Glow_Constant, 700, 0, DOOR_LOCKED_COLOR, false);
		}
	}
	else if (Operation == UNLOCK)
	{
		SetEntProp(Entity, Prop_Data, "m_hasUnlockSequence", UNLOCK);
		AcceptEntityInput(Entity, "Unlock");
		AcceptEntityInput(Entity, "ForceClosed");
		AcceptEntityInput(Entity, "Open");

		if (g_IsStandartMap)
		{
			L4D2_SetEntGlow(Entity, L4D2Glow_Constant, 700, 0, DOOR_UNLOCKED_COLOR, false);
		}
	}
	return 1;
}

public int DL_OutPutOnFullyOpen(const char[] output, int caller, int activator, float delay)
{
	if (!IsAllOnSafeRoom())
	{
		if (g_IsStandartMap)
		{
			L4D2_SetEntGlow(activator, L4D2Glow_Constant, 700, 0, DOOR_LOCKED_COLOR, false);
		}

		AcceptEntityInput(activator, "Lock");
		SetEntProp(activator, Prop_Data, "m_hasUnlockSequence", 1);
	}
	CreateTimer(float(gC_TimeNextTry.IntValue), DL_t_UnlockSafeRoom, EntIndexToEntRef(activator), TIMER_FLAG_NO_MAPCHANGE);
	return 0;
}

public Action DL_t_UnlockSafeRoom(Handle timer, any entity)
{
	if ((entity = EntRefToEntIndex(entity)) != INVALID_ENT_REFERENCE)
	{
		SetEntProp(entity, Prop_Data, "m_hasUnlockSequence", 0);
		AcceptEntityInput(entity, "Unlock");

		if (g_IsStandartMap)
		{
			L4D2_SetEntGlow(entity, L4D2Glow_Constant, 700, 0, DOOR_UNLOCKED_COLOR, false);
		}
	}
	return Plugin_Stop;
}

public void AntiFarmStart()
{
	g_bIsAntifarmOn = true;
	ServerCommand("sm_cvar monsterbots_on 0");
	ServerCommand("sm_cvar director_no_specials 1");

	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsClientInGame(i) && !IsFakeClient(i))
			CPrintToChat(i, "%T", "Antifarm enabled", i);
	}

	g_iCountDown = gC_DoorUnlockTime.IntValue;
	ServerCommand("sm_points_on");
}

public void AntiFarmStop()
{
	g_bIsAntifarmOn = false;
	ServerCommand("sm_cvar monsterbots_on 1");
	ServerCommand("sm_cvar director_no_specials 0");
	ServerCommand("sm_points_off");
}

public Action TimerAntiFarmStart(Handle timer)
{
	if (g_iSecs > 0 && g_iUseCounter > 0)
	{
		if (!g_bIsTimerOpen)
		{
			for (int i = 1; i <= MaxClients; i++)
			{
				if (IsClientInGame(i) && !IsFakeClient(i))
					PrintCenterText(i, "%T", "Antifarm start countdown", i, g_iSecs);
			}
		}
	}
	else if (g_iSecs == 0)
	{
		if (g_iUseCounter > 0)
		{
			if (FindConVar("hm_mapfinished") != null)
			{
				if (!FindConVar("hm_mapfinished").BoolValue)
					AntiFarmStart();
			}
			else
			{
				AntiFarmStart();
			}
		}
	}
	else if (g_iSecs < 0 || g_iUseCounter < 1)
	{
		return Plugin_Stop;
	}
	g_iSecs--;
	return Plugin_Continue;
}

public void StartTimerAntifarm()
{
	if (g_hTimer)
	{
		KillTimer(g_hTimer);
		g_hTimer = null;
	}

	// Usa el valor configurable
	g_iSecs = gC_AntiFarmSecs.IntValue;
	CreateTimer(1.0, TimerAntiFarmStart, _, TIMER_REPEAT);
}

public void CheckUseCounter()
{
	if (g_iUseCounter == 1)
	{
		VoteOpen();
	}
	// ❌ Eliminar o comentar este bloque
	/*
	else if (g_iUseCounter < 400 && ((g_iUseCounter % 60) == 0))
	{
		SelectKeyman();
	}
	*/
	else if (g_iUseCounter == 400)
	{
		SelectKeyman();
		AntiFarmStart();
		g_iSecs = -1;
	}
}

public void VoteOpen()
{
	if (!g_bIsTimerOpen)
		g_bIsTimerOpen = true;

	if (g_iUseCounter != 1)
		return;

	// ⚠️ Eliminado StartTimerAntifarm(), ahora solo se ejecutará si gana el "Sí"

	g_iYesCount = g_iNoCount = g_iVoters = g_iPlayers = 0;
	g_bAllVoted = false;

	// ✅ Reiniciar votos individuales (nuevo)
	for (int i = 1; i <= MaxClients; i++)
		g_bHasVoted[i] = false;

	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsClientInGame(i) && !IsFakeClient(i))
		{
			g_iVoters++;
			g_iPlayers++;
			ShowVoteMenu(i);
		}
	}

	g_iSeconds = g_hTimout.IntValue;
	CreateTimer(g_hTimout.FloatValue + 1.0, Timer_VoteCheck);
	CreateTimer(1.0, TimerInfo, _, TIMER_REPEAT);
}

public void ShowVoteMenu(int client)
{
	Menu hMenu = new Menu(MenuVote);

	char title[64];
	Format(title, sizeof(title), "%T", "Vote farm question", client);
	hMenu.SetTitle(title);

	char yesText[64], noText[64];
	Format(yesText, sizeof(yesText), "%T", "Vote farm yes", client);
	Format(noText, sizeof(noText), "%T", "Vote farm no", client);

	hMenu.AddItem("yes", yesText);
	hMenu.AddItem("no", noText);

	hMenu.ExitButton = false;
	hMenu.Display(client, g_iSeconds);
}

public int MenuVote(Menu menu, MenuAction action, int client, int item)
{
	switch (action)
	{
		case MenuAction_Select:
		{
			// ⚠️ Evitar votos múltiples
			if (g_bHasVoted[client])
			{
				PrintHintText(client, "Ya votaste, espera al resultado...");
				return 0;
			}
			g_bHasVoted[client] = true;

			char choice[5];
			menu.GetItem(item, choice, sizeof(choice));

			if (StrEqual(choice, "yes", false))
				g_iYesCount++;
			else if (StrEqual(choice, "no", false))
				g_iNoCount++;

			g_iVoters--; // reducir el número de jugadores que faltan votar
			EmitSoundToClient(client, "ui/beep07.wav");
			ShowResult(client, false);

			// ⚡ Si todos ya votaron
			if (g_iVoters <= 0 && !g_bAllVoted)
			{
				if (gC_VotePersist.IntValue == 0)
				{
					// 🔸 Modo normal: terminar inmediatamente
					g_bAllVoted = true;
					g_iSeconds = 0;
					CountVotes();
				}
				else
				{
					// 🔸 Modo persistente: espera al final del tiempo
					PrintHintTextToAll("Todos han votado, espera el final del conteo...");
				}
			}

			// ✅ No cerramos manualmente el menú aquí, SourceMod lo maneja
			return 0;
		}

		case MenuAction_End:
		{
			// ✅ Se destruye una sola vez al final, evitando invalid handles
			if (menu != null)
				delete menu;
		}
	}
	return 0;
}

public Action Timer_ShowMenuAgain(Handle timer, any userid)
{
	int client = GetClientOfUserId(userid);
	if (client > 0 && IsClientInGame(client))
		ShowVoteMenu(client);
	return Plugin_Stop;
}

public int ShowResult(int client, bool sound)
{
	if (!g_bAllVoted)
	{
		int g_iVotes = g_iYesCount + g_iNoCount;

		if (sound)
			EmitSoundToClient(client, SOUND_VOTE_SELECT);

		if (g_iYesCount >= g_iNoCount)
			PrintHintText(client, "Votes: %d/%d, left %d sec\nYes (%d)\nNo (%d)", g_iVotes, g_iPlayers, g_iSeconds, g_iYesCount, g_iNoCount);
		else
			PrintHintText(client, "Votes: %d/%d, left %d sec\nNo (%d)\nYes (%d)", g_iVotes, g_iPlayers, g_iSeconds, g_iNoCount, g_iYesCount);
	}
	return 0;
}

public Action Timer_VoteCheck(Handle timer)
{
	// Si ya se ejecutó la votación, detener el timer
	if (g_bAllVoted)
		return Plugin_Stop;

	// 🔹 Modo normal (persist = 0)
	// Ejecuta los resultados si todos votaron antes de que termine el tiempo
	if (gC_VotePersist.IntValue == 0)
	{
		if (g_iVoters <= 0)
		{
			g_bAllVoted = true;
			CountVotes();
			return Plugin_Stop;
		}
		else
		{
			// Si no todos votaron, se ejecutará igualmente al final del tiempo
			g_bAllVoted = true;
			CountVotes();
			return Plugin_Stop;
		}
	}

	// 🔹 Modo persistente (persist = 1)
	// Solo se ejecuta al final del tiempo (sin importar si todos votaron)
	if (gC_VotePersist.IntValue == 1)
	{
		g_bAllVoted = true;
		CountVotes();
		return Plugin_Stop;
	}

	return Plugin_Stop;
}

public Action TimerInfo(Handle timer)
{
	if (g_iSeconds > 0 && !g_bAllVoted)
	{
		for (int i = 1; i <= MaxClients; i++)
		{
			if (IsClientInGame(i) && !IsFakeClient(i))
			{
				ShowResult(i, false);
				EmitSoundToClient(i, "ui/beep07.wav");
			}
		}
		g_iSeconds--;
		return Plugin_Continue;
	}

	// ⏰ Cuando llega a 0, deja que Timer_VoteCheck cierre todo
	return Plugin_Stop;
}

public void CountVotes()
{
	int g_iVotes = g_iYesCount + g_iNoCount;
	int porcent = GetVotesForFarm(g_iYesCount, g_iNoCount);

	if (porcent < 60)
	{
		// ❌ Jugadores decidieron NO farmear
		g_iCountDown = gC_DoorUnlockTime.IntValue;

		for (int i = 1; i <= MaxClients; i++)
		{
			if (IsClientInGame(i) && !IsFakeClient(i))
			{
				CPrintToChat(i, "%T", "Players decided not to farm", i, porcent, g_iVotes);
				CPrintToChat(i, "%T", "Only keyman can open door", i, g_iIdKeyman);
			}
		}

		EmitSoundToAll(SOUND_VOTE_LOSER, SOUND_FROM_PLAYER, SNDCHAN_STATIC, SNDLEVEL_NONE, SND_NOFLAGS, 1.0);
		g_bIsTimerOpen = false;
	}
	else
	{
		// ✅ Jugadores decidieron SI farmear
		for (int i = 1; i <= MaxClients; i++)
		{
			if (IsClientInGame(i) && !IsFakeClient(i))
			{
				CPrintToChat(i, "%T", "Players decided to farm", i, porcent, g_iVotes);
				CPrintToChat(i, "%T", "Only keyman can open door", i, g_iIdKeyman);
			}
		}

		EmitSoundToAll(SOUND_VOTE_WINNER, SOUND_FROM_PLAYER, SNDCHAN_STATIC, SNDLEVEL_NONE, SND_NOFLAGS, 1.0);
		g_bIsTimerOpen = false;

		CheckWeapons();
		StartTimerAntifarm(); // 💥 solo aquí se activa antifarm
	}
}

public int GetVotesForFarm(int vote_Yes, int vote_No)
{
	int votes = vote_Yes + vote_No;
	if (votes == 0) return 0;
	return RoundToNearest((100.0 / votes) * vote_Yes);
}

// ======================================================
// 🔥 SISTEMA LOCKDOWN — Muerte instantánea + persistente
// ======================================================
public Action NSP_t_Notification(Handle timer, any entity)
{
	if (g_iClock > 0)
	{
		g_iClock--;

		for (int i = 1; i <= MaxClients; i++)
		{
			if (IsClientInGame(i) && GetClientTeam(i) == TEAM_SURVIVORS && IsPlayerAlive(i))
			{
				if (!L4D_IsInLastCheckpoint(i))
					PrintHintText(i, "%T", "Please go inside a safe room or you die", i, g_iClock);
				else
					PrintHintText(i, "%T", "Round ends after", i, g_iClock);
			}
		}
		EmitSoundToAll("ui/beep07.wav", SOUND_FROM_PLAYER, SNDCHAN_STATIC, SNDLEVEL_NONE, SND_NOFLAGS, 1.0);
		return Plugin_Continue;
	}

	// ======================================================
	// 💀 TIEMPO TERMINADO — EJECUCIÓN INMEDIATA Y PERSISTENTE
	// ======================================================

	if (g_hTimer != null)
	{
		KillTimer(g_hTimer);
		g_hTimer = null;
	}

	// 🔥 Mata inmediatamente a todos los fuera del refugio
	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsClientInGame(i) || GetClientTeam(i) != TEAM_SURVIVORS)
			continue;

		if (IsPlayerAlive(i) && !L4D_IsInLastCheckpoint(i))
		{
			ForcePlayerSuicide(i);
			if (bAnnounce)
			{
				PrintHintText(i, "%T", "You have been executed for outside the saferoom!", i);
				EmitSoundToClient(i, "ambient/alarms/doomsday_buzzer.wav");
			}
		}
	}

	// 🔒 Cierra y bloquea la puerta
	if ((entity = EntRefToEntIndex(entity)) != INVALID_ENT_REFERENCE)
	{
		AcceptEntityInput(entity, "Close");
		AcceptEntityInput(entity, "Lock");
	}

	// 🚀 Inicia el modo persistente: ejecuta cada 2 segundos
	if (g_hKillTimer != null)
	{
		KillTimer(g_hKillTimer);
		g_hKillTimer = null;
	}

	g_hKillTimer = CreateTimer(gC_LockdownLoop.FloatValue, _AntiPussy, _, TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE);

	return Plugin_Stop;
}

// ======================================================
// 💀 Timer de ejecución persistente (modo Lockdown activo)
// ======================================================
public Action _AntiPussy(Handle timer)
{
	if (bRoundEnd)
		return Plugin_Stop;
	
	for (int i = 1; i <= MaxClients; i++) 
	{
		if (IsClientInGame(i) && GetClientTeam(i) == TEAM_SURVIVORS && IsPlayerAlive(i))
		{
			if (!L4D_IsInLastCheckpoint(i))
			{
				ForcePlayerSuicide(i);

				if (bAnnounce)
				{
					PrintHintText(i, "%T", "You have been executed for outside the saferoom!", i);
					EmitSoundToClient(i, "ambient/alarms/doomsday_buzzer.wav");
				}
			}
		}
	}
	return Plugin_Continue;
}

public Action OnPlayerLeftCheckpoint(Event event, const char[] name, bool dontBroadcast)
{
	int client = GetClientOfUserId(GetEventInt(event, "userid"));
	if (client && IsClientInGame(client) && IsPlayerAlive(client) && GetClientTeam(client) == TEAM_SURVIVORS)
		g_bInSafeRoom[client] = false;
	return Plugin_Continue;
}

public Action OnPlayerEnteredCheckpoint(Event event, const char[] name, bool dontBroadcast)
{
	int client = GetClientOfUserId(GetEventInt(event, "userid"));
	if (client && IsClientInGame(client) && IsPlayerAlive(client) && GetClientTeam(client) == TEAM_SURVIVORS)
		g_bInSafeRoom[client] = true;
	return Plugin_Continue;
}

bool IsAllOnSafeRoom()
{
	int inside = 0, total = 0;
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsClientInGame(i) && GetClientTeam(i) == TEAM_SURVIVORS && !IsFakeClient(i) && IsPlayerAlive(i))
		{
			total++;
			if (g_bInSafeRoom[i])
				inside++;
		}
	}
	return (total > 0 && inside == total);
}

public void ResetTimer()
{
	g_bIsAntifarmOn = false;
	g_iUseCounter = 0;
	g_bIsTimerOpen = false;
	g_iClock = 0;
	g_bTempBlock = false;
	g_bDoorAlreadyOpened = false;   // ← NUEVO
	bRoundEnd = false; // 🔁 Reiniciar bandera de ronda terminada

	// 🔧 Matar el timer principal si existe
	if (g_hTimer)
	{
		KillTimer(g_hTimer);
		g_hTimer = null;
	}

	// 💀 Matar el timer de ejecuciones Lockdown si existe
	if (g_hKillTimer != null)
	{
		KillTimer(g_hKillTimer);
		g_hKillTimer = null;
	}
}

public Action TimerLoadOnEnd1(Handle timer, any client)
{
	if (g_bIsTimerOpen)
		LoadCFG();
	return Plugin_Stop;
}

public void LoadCFG()
{
	if (FileExists("cfg/hardmod/checkpointreached.cfg"))
		ServerCommand("exec hardmod/checkpointreached.cfg");

	EmitSoundToAll(PANIC_SOUND);
	int bot = CreateFakeClient("mob");
	if (bot > 0 && IsFakeClient(bot))
	{
		SpawntyCommand(bot, "z_spawn_old", "mob auto");
		KickClient(bot);
	}
}

public Action TimerLoadOnEnd2(Handle timer, any client)
{
	if (g_bIsTimerOpen)
		Panic();
	return Plugin_Stop;
}

public void Panic()
{
	EmitSoundToAll(PANIC_SOUND);
	int bot = CreateFakeClient("mob");
	if (bot > 0 && IsFakeClient(bot))
	{
		SpawntyCommand(bot, "z_spawn_old", "mob auto");
		KickClient(bot);
	}
}

public void SpawntyCommand(int client, char[] sCommand, char[] sArgument)
{
	if (client)
	{
		int iFlags = GetCommandFlags(sCommand);
		SetCommandFlags(sCommand, iFlags & ~FCVAR_CHEAT);
		FakeClientCommand(client, "%s %s", sCommand, sArgument);
		SetCommandFlags(sCommand, iFlags);
	}
}

public void CheckWeapons()
{
	int realsurvivors = GetSurvivorsCount();

	if (g_IsFirstMap)
	{
		if (realsurvivors < 5)
			g_iCountDown = gC_DoorUnlockTime.IntValue;
		else if (realsurvivors > 4 && realsurvivors < 14)
			g_iCountDown = isFarm() ? gC_DoorUnlockTime.IntValue + 300 : gC_DoorUnlockTime.IntValue;
		else if (realsurvivors > 13)
			g_iCountDown = isFarm() ? gC_DoorUnlockTime.IntValue + 360 : gC_DoorUnlockTime.IntValue;
	}
	else
	{
		if (realsurvivors < 5)
			g_iCountDown = gC_DoorUnlockTime.IntValue;
		else
			g_iCountDown = isFarm() ? gC_DoorUnlockTime.IntValue + 240 : gC_DoorUnlockTime.IntValue;
	}
}

public int GetSurvivorsCount()
{
	int survivors = 0;
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsClientInGame(i) && GetClientTeam(i) == TEAM_SURVIVORS && !IsFakeClient(i))
			survivors++;
	}
	return survivors;
}

public int CountGoodWeapons()
{
	int good_weapon = 0;
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsClientInGame(i) && GetClientTeam(i) == TEAM_SURVIVORS && !IsFakeClient(i) && IsPlayerAlive(i))
		{
			if (HaveGoodWeapon(i))
				good_weapon++;
		}
	}
	return good_weapon;
}

bool HaveGoodWeapon(int client)
{
	int KidSlot = GetPlayerWeaponSlot(client, 0);
	if (KidSlot != -1)
	{
		char getweapon[32];
		GetEdictClassname(KidSlot, getweapon, sizeof(getweapon));
		if (StrEqual(getweapon, "weapon_sniper_scout") ||
			StrEqual(getweapon, "weapon_sniper_awp") ||
			StrEqual(getweapon, "weapon_rifle_ak47") ||
			StrEqual(getweapon, "weapon_grenade_launcher") ||
			StrEqual(getweapon, "weapon_rifle_m60") ||
			StrEqual(getweapon, "weapon_shotgun_spas"))
			return true;
	}
	return false;
}

bool isFarm()
{
	float percent = 0.0;
	int survivors = GetSurvivorsCount();
	int good_weapon = CountGoodWeapons();

	if (survivors > 0)
	{
		percent = (100.0 / survivors) * good_weapon;
		if (RoundToNearest(percent) < 33)
			return true;
	}
	return false;
}

public Action Command_CheckWeapons(int client, int args)
{
	if (client)
	{
		int good_weapon = CountGoodWeapons();
		PrintToChat(client, "\x04[\x05KEYMAN\x04]\x01 Good weapons: \x05%d", good_weapon);
	}
	return Plugin_Handled;
}

/* ===========================================================
   🔧 COMANDOS ADMINISTRATIVOS — CONTROL DE KEYMAN
   =========================================================== */

// Comando 1: seleccionar un Keyman aleatorio manualmente
public Action Command_SetRandomKeyman(int client, int args)
{
	if (!IsClientInGame(client) || !CheckCommandAccess(client, "sm_keyman_random", ADMFLAG_ROOT))
		return Plugin_Handled;

	// 🔄 Seleccionar y anunciar automáticamente al nuevo Keyman
	SelectKeyman(true);

	CPrintToChat(client, "%T", "Random keyman selected", client, g_iIdKeyman);
	return Plugin_Handled;
}

// Comando 2: abrir menú de selección de Keyman manual
public Action Command_KeymanMenu(int client, int args)
{
	if (!IsClientInGame(client) || !CheckCommandAccess(client, "sm_keyman_menu", ADMFLAG_ROOT))
		return Plugin_Handled;

	Menu menu = new Menu(MenuHandler_SelectKeyman);
	menu.SetTitle("Select new Keyman");

	char name[64];
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsClientInGame(i) && GetClientTeam(i) == TEAM_SURVIVORS && IsPlayerAlive(i) && !IsFakeClient(i))
		{
			GetClientName(i, name, sizeof(name));
			menu.AddItem(name, name);
		}
	}

	if (menu.ItemCount == 0)
	{
		PrintToChat(client, "{olive}[KEYMAN]{default} No alive survivors available to assign as Keyman.");
		delete menu;
		return Plugin_Handled;
	}

	menu.Display(client, 15);
	return Plugin_Handled;
}

public int MenuHandler_SelectKeyman(Menu menu, MenuAction action, int client, int item)
{
	switch (action)
	{
		case MenuAction_End:
		{
			delete menu;
		}
		case MenuAction_Select:
		{
			char name[64];
			menu.GetItem(item, name, sizeof(name));

			int target = FindClientByName(name);
			if (target > 0 && IsClientInGame(target))
			{
				g_iIdKeyman = target;
				// 🔄 Mostrar mensajes y sonidos automáticamente
				SelectKeyman(true);
			}
			else
			{
				PrintToChat(client, "{olive}[KEYMAN]{default} Invalid player selected.");
			}
		}
	}
	return 0;
}

int FindClientByName(const char[] name)
{
	char sName[64];
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsClientInGame(i))
		{
			GetClientName(i, sName, sizeof(sName));
			if (StrEqual(sName, name, false))
				return i;
		}
	}
	return -1;
}

/* ===========================================================
   🔧 COMANDOS ADMINISTRATIVOS — CONTROL DE KEYMAN
   =========================================================== */

bool b_StandartMap()
{
	return SimpleRegexMatch(MapName, "^c[0-9]{1,2}m[1-9]", PCRE_CASELESS) > 0;
}

bool IsTankAlive()
{
	int entity = -1;
	while ((entity = FindEntityByClassname(entity, "tank")) != INVALID_ENT_REFERENCE)
	{
		if (IsValidEntity(entity))
			return true;
	}
	return false;
}

public int K_GetEntityRenderColor(int entity)
{
	if (entity > 0)
	{
		int offset = GetEntSendPropOffs(entity, "m_clrRender");
		int r = GetEntData(entity, offset, 1);
		int g = GetEntData(entity, offset+1, 1);
		int b = GetEntData(entity, offset+2, 1);
		char rgb[10];
		Format(rgb, sizeof(rgb), "%d%d%d", r, g, b);
		return StringToInt(rgb);
	}
	return 0;
}
