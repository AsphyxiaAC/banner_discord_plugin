#include <sourcemod>
#include <sdktools>

#pragma semicolon 1
#pragma newdecls required

#define TEAM_INFECTED                 3
#define L4D2_ZOMBIECLASS_TANK         8
bool g_bAliveTank;
/* =============================================================================================================== *
 *                                		 		 	Plugin Info				   *
 *================================================================================================================ */

public Plugin myinfo =
{
	name = "L4D Elevator Teleport",
	version = "",
	description = "",
	author = "",
	url = ""
}

/* =============================================================================================================== *
 *                     		 		 	 	Plugin Support L4D 1 & 2											   *
 *================================================================================================================ */

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max) {
  if (GetEngineVersion() != Engine_Left4Dead2) {
    strcopy(error, err_max, "Plugin only supports Left 4 Dead 1 & 2.");
    return APLRes_SilentFailure;
  }
  return APLRes_Success;
}

/* =============================================================================================================== *
 *                     		 		 			 Plugin Start													   *
 *================================================================================================================ */

public void OnPluginStart()
{
	HookEvent("tank_spawn", Event_TankSpawn, EventHookMode_PostNoCopy);
	HookEvent("tank_killed", Event_TankKilled, EventHookMode_PostNoCopy);
    	CreateTimer(1.0, TimerAliveTankCheck, _, TIMER_REPEAT);
}

/* =============================================================================================================== *
 *                                 			  Silver's Method From Lift Plugin									   *
 *================================================================================================================ */
public void OnConfigsExecuted()
{
    LateLoad();
}

public void OnMapStart()
{
	ServerCommand("sm_cvar l4d2_scripted_hud_hud1_background 1");
}
void LateLoad()
{
        g_bAliveTank = HasAnyTankAlive();
}
Action TimerAliveTankCheck(Handle timer)
{
    if (g_bAliveTank)
        g_bAliveTank = HasAnyTankAlive();

    return Plugin_Continue;
}
/* =============================================================================================================== *
 *                     		 				 Round Start and Round End											   *
 *================================================================================================================ */

void Event_TankSpawn(Event event, const char[] name, bool dontBroadcast)
{
    	g_bAliveTank = true;
	ServerCommand("sm_cvar l4d2_scripted_hud_hud1_visible 0");
	ServerCommand("sm_cvar l4d2_scripted_hud_hud2_blink_tank 0");
	ServerCommand("sm_cvar l4d2_scripted_hud_hud2_background 1");
	ServerCommand("sm_cvar l4d2_scripted_hud_hud2_width 1.5");
	ServerCommand("sm_cvar l4d2_scripted_hud_hud2_x 0.02");
	ServerCommand("sm_cvar l4d2_scripted_hud_hud2_y 0.015");
	ServerCommand("sm_cvar l4d2_scripted_hud_hud2_text_align 2");
}

void Event_TankKilled(Event event, const char[] name, bool dontBroadcast)
{
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsClientInGame(client))
            continue;

        if (!IsPlayerAlive(client))
            continue;

        if (GetClientTeam(client) != TEAM_INFECTED)
            continue;

        if (GetZombieClass(client) != L4D2_ZOMBIECLASS_TANK)
            continue;

        if (IsPlayerIncapacitated(client))
        if (IsFakeClient(client))
	{
    	ServerCommand("sm_cvar l4d2_scripted_hud_hud1_visible 1");
	}
    }

}

int GetZombieClass(int client)
{
    return (GetEntProp(client, Prop_Send, "m_zombieClass"));
}

bool IsPlayerIncapacitated(int client)
{
    return (GetEntProp(client, Prop_Send, "m_isIncapacitated") == 1);
}

bool IsPlayerGhost(int client)
{
    return (GetEntProp(client, Prop_Send, "m_isGhost") == 1);
}

bool IsPlayerTank(int client)
{
    if (GetClientTeam(client) != TEAM_INFECTED)
        return false;

    if (GetZombieClass(client) != L4D2_ZOMBIECLASS_TANK)
        return false;

    if (!IsPlayerAlive(client))
        return false;

    if (IsPlayerGhost(client))
        return false;

    return true;
}
bool HasAnyTankAlive()
{
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsClientInGame(client))
            continue;

        if (!IsPlayerTank(client))
            continue;

        if (IsPlayerIncapacitated(client))
            continue;

        return true;
    }

    return false;
}