#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>

#define SPRITE                     "materials/sprites/laserbeam.vmt"
#define SUS                     "materials/sprites/energyball.vmt"

int BazookaEnt[MAXPLAYERS];
int RotatingEnt[MAXPLAYERS];

int BazookaEnt2[MAXPLAYERS];
int RotatingEnt2[MAXPLAYERS];
int BazookaEnt3[MAXPLAYERS];
int RotatingEnt3[MAXPLAYERS];
int BazookaEnt4[MAXPLAYERS];
int RotatingEnt4[MAXPLAYERS];
static int iCurrentPage[MAXPLAYERS+1];
int TrailType[MAXPLAYERS+1];
public Plugin myinfo = {
  name = "[L4D1 & L4D2] Respawn Custom + Menú",
  author = "vℓα∂ιмιr",
  description = "Revive automáticamente a los Supervivientes + Menú de objetivos",
  version = "2.0",
  url = "<-URL->"
}

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max) {
  EngineVersion engine = GetEngineVersion();
  if (engine != Engine_Left4Dead && engine != Engine_Left4Dead2) {
    strcopy(error, err_max, "This plugin only runs in \"Left 4 Dead 1 y 2\" game");
    return APLRes_SilentFailure;
  }
  return APLRes_Success;
}

public void OnPluginStart() {
  RegConsoleCmd("sm_trails2", SetAura, "Toggle Rotating Trails");
//  RegConsoleCmd("sm_kill", KillTrails, "Toggle Rotating Trails");
}

public void OnMapStart() {
  PrecacheModel(SPRITE, true);
  PrecacheModel(SUS, true);
}
/*
public Action ToggleTrails(int client, int args) {
  if(!IsClientInGame(client) && !IsPlayerAlive(client)) return Plugin_Handled;	
  SpawnTrails(client);
  return Plugin_Handled;
}

public Action KillTrails(int client, int args) {
  if(!IsClientInGame(client)) return Plugin_Handled;
  DeleteTrails(client);
  return Plugin_Handled;
}
*/
public Action SetAura(int client, int args) {
  if (!client || !IsClientInGame(client)) return Plugin_Handled;
  if (GetClientTeam(client) != 2) {
    iCurrentPage[client] = 0;
    return Plugin_Handled;
  }
  if (!IsPlayerAlive(client)) {
    return Plugin_Handled;
  }

  Handle hMenu = CreateMenu(VIPAuraMenuHandler);
  SetMenuTitle(hMenu, "☼ Rotating Trails Menu ☼\n |AMAZING-COOP|\n ");
  AddMenuItem(hMenu, "0", ("• Desactivar\n "), 		TrailType[client] == 0 ? ITEMDRAW_DISABLED : ITEMDRAW_DEFAULT);
  AddMenuItem(hMenu, "1", ("Verde"), 			TrailType[client] == 1 ? ITEMDRAW_DISABLED : ITEMDRAW_DEFAULT);
  AddMenuItem(hMenu, "2", ("Azul"), 			TrailType[client] == 2 ? ITEMDRAW_DISABLED : ITEMDRAW_DEFAULT);
  AddMenuItem(hMenu, "3", ("Among-Us"), 		TrailType[client] == 3 ? ITEMDRAW_DISABLED : ITEMDRAW_DEFAULT);

  SetMenuExitButton(hMenu, true);

  DisplayMenuAtItem(hMenu, client, iCurrentPage[client], 15);
  return Plugin_Continue;
}

public int VIPAuraMenuHandler(Handle hMenu, MenuAction action, int param1, int param2) {
  switch (action) {
    case MenuAction_Select: 
    {
      	TrailsAmazing(param1, param2);
      	//SetCookie(param1, cookie, param2);
      	iCurrentPage[param1] = GetMenuSelectionPosition();
      	SetAura(param1, 0);
    }
    case MenuAction_Cancel:
    {
    	iCurrentPage[param1] = 0;
    }
    case MenuAction_End:
    {
    	CloseHandle(hMenu);
    }
  }
  return 0;
}

void TrailsAmazing(int client, int id) {
  TrailType[client] = id;
  switch (id) {
    case 0: {
      DeleteTrails(client);
    }
    case 1: {
      	DeleteTrails(client);

	float fvec1[3], fvec2[3], fvec3[3], fvec4[3];
	
	// Trail 1

	GetClientAbsOrigin(client, fvec1);
	fvec1[2] += 50;
	
	int g_i1 = CreateEntityByName("func_rotating");
	int g_is1 = CreateEntityByName("env_spritetrail");
	
	TeleportEntity(g_i1, fvec1, NULL_VECTOR, NULL_VECTOR);
	SetVariantString("!activator");
	AcceptEntityInput(g_i1, "SetParent", client);
	
	DispatchKeyValue(g_i1, "renderfx", "5");
	DispatchKeyValue(g_i1, "rendermode", "5");
	DispatchKeyValue(g_i1, "renderamt", "255");
	DispatchKeyValue(g_i1, "rendercolor", "0 255 0"); 
	DispatchKeyValue(g_i1, "maxspeed", "300");
	DispatchKeyValue(g_i1, "friction", "20");
	DispatchKeyValue(g_i1, "dmg", "0");
	DispatchKeyValue(g_i1, "solid", "0");
	DispatchKeyValue(g_i1, "spawnflags", "64");
	DispatchSpawn(g_i1);
	
	fvec1[0] += 35.0; 
	DispatchKeyValue(g_is1, "lifetime", "1.0");
	DispatchKeyValue(g_is1, "startwidth", "1.0");
	DispatchKeyValue(g_is1, "endwidth", "1.0");
	DispatchKeyValue(g_is1, "spritename", SPRITE);
	DispatchKeyValue(g_is1, "rendermode", "5");
	DispatchKeyValue(g_is1, "rendercolor", "0 255 0");
	DispatchKeyValue(g_is1, "renderamt", "255");
	DispatchSpawn(g_is1);
	
	TeleportEntity(g_is1, fvec1, NULL_VECTOR, NULL_VECTOR);
	SetVariantString("!activator");
	AcceptEntityInput(g_is1, "SetParent", g_i1);
	AcceptEntityInput(g_is1, "ShowSprite");
	AcceptEntityInput(g_i1, "Start");

	RotatingEnt[client] = g_i1;
	BazookaEnt[client] = g_is1;

	// Trail 2
	
	GetClientAbsOrigin(client, fvec2);
	fvec2[2] += 40;
	
	int g_i2 = CreateEntityByName("func_rotating");
	int g_is2 = CreateEntityByName("env_spritetrail");
	
	TeleportEntity(g_i2, fvec2, NULL_VECTOR, NULL_VECTOR);
	SetVariantString("!activator");
	AcceptEntityInput(g_i2, "SetParent", client);
	
	DispatchKeyValue(g_i2, "renderfx", "5");
	DispatchKeyValue(g_i2, "rendermode", "5");
	DispatchKeyValue(g_i2, "renderamt", "255");
	DispatchKeyValue(g_i2, "rendercolor", "0 255 0"); 
	DispatchKeyValue(g_i2, "maxspeed", "255");
	DispatchKeyValue(g_i2, "friction", "20");
	DispatchKeyValue(g_i2, "dmg", "0");
	DispatchKeyValue(g_i2, "solid", "0");
	DispatchKeyValue(g_i2, "spawnflags", "64");
	DispatchSpawn(g_i2);
	
	fvec2[0] -= 35.0;
	DispatchKeyValue(g_is2, "lifetime", "0.8");
	DispatchKeyValue(g_is2, "startwidth", "1.0");
	DispatchKeyValue(g_is2, "endwidth", "1.0");
	DispatchKeyValue(g_is2, "spritename", SPRITE);
	DispatchKeyValue(g_is2, "rendermode", "5");
	DispatchKeyValue(g_is2, "rendercolor", "0 255 0");
	DispatchKeyValue(g_is2, "renderamt", "225");
	
	TeleportEntity(g_is2, fvec2, NULL_VECTOR, NULL_VECTOR);
	SetVariantString("!activator");
	AcceptEntityInput(g_is2, "SetParent", g_i2);
	
	DispatchSpawn(g_is2);
	AcceptEntityInput(g_is2, "ShowSprite");
	AcceptEntityInput(g_i2, "Start");

	RotatingEnt2[client] = g_i2;
	BazookaEnt2[client] = g_is2;

	// Trail 3
	
	GetClientAbsOrigin(client, fvec3);
	fvec3[2] += 30;
	
	int g_i3 = CreateEntityByName("func_rotating");
	int g_is3 = CreateEntityByName("env_spritetrail");
	
	TeleportEntity(g_i3, fvec3, NULL_VECTOR, NULL_VECTOR);
	SetVariantString("!activator");
	AcceptEntityInput(g_i3, "SetParent", client);
	
	DispatchKeyValue(g_i3, "renderfx", "5");
	DispatchKeyValue(g_i3, "rendermode", "5");
	DispatchKeyValue(g_i3, "renderamt", "255");
	DispatchKeyValue(g_i3, "rendercolor", "0 255 0"); 
	DispatchKeyValue(g_i3, "maxspeed", "275");
	DispatchKeyValue(g_i3, "friction", "20");
	DispatchKeyValue(g_i3, "dmg", "0");
	DispatchKeyValue(g_i3, "solid", "0");
	DispatchKeyValue(g_i3, "spawnflags", "64");
	DispatchSpawn(g_i3);
	
	fvec3[0] += 35.0;
	DispatchKeyValue(g_is3, "lifetime", "1.0");
	DispatchKeyValue(g_is3, "startwidth", "1.0");
	DispatchKeyValue(g_is3, "endwidth", "1.0");
	DispatchKeyValue(g_is3, "spritename", SPRITE);
	DispatchKeyValue(g_is3, "rendermode", "5");
	DispatchKeyValue(g_is3, "rendercolor", "0 255 0");
	DispatchKeyValue(g_is3, "renderamt", "255");
	DispatchSpawn(g_is3);
	
	TeleportEntity(g_is3, fvec3, NULL_VECTOR, NULL_VECTOR);
	SetVariantString("!activator");
	AcceptEntityInput(g_is3, "SetParent", g_i3);
	
	AcceptEntityInput(g_is3, "ShowSprite");
	AcceptEntityInput(g_i3, "Start");

	RotatingEnt3[client] = g_i3;
	BazookaEnt3[client] = g_is3;

	// Trail 4
	
	GetClientAbsOrigin(client, fvec4);
	fvec4[2] += 30;
	
	int g_i4 = CreateEntityByName("func_rotating");
	int g_is4 = CreateEntityByName("env_spritetrail");
	
	TeleportEntity(g_i4, fvec4, NULL_VECTOR, NULL_VECTOR);
	SetVariantString("!activator");
	AcceptEntityInput(g_i4, "SetParent", client);
	
	DispatchKeyValue(g_i4, "renderfx", "5");
	DispatchKeyValue(g_i4, "rendermode", "5");
	DispatchKeyValue(g_i4, "renderamt", "250");
	DispatchKeyValue(g_i4, "rendercolor", "0 255 0"); 
	DispatchKeyValue(g_i4, "maxspeed", "255");
	DispatchKeyValue(g_i4, "friction", "20");
	DispatchKeyValue(g_i4, "dmg", "0");
	DispatchKeyValue(g_i4, "solid", "0");
	DispatchKeyValue(g_i4, "spawnflags", "64");
	DispatchSpawn(g_i4);
	
	fvec4[0] += 35.0;
	DispatchKeyValue(g_is4, "lifetime", "0.8");
	DispatchKeyValue(g_is4, "startwidth", "1.0");
	DispatchKeyValue(g_is4, "endwidth", "1.0");
	DispatchKeyValue(g_is4, "spritename", SPRITE);
	DispatchKeyValue(g_is4, "rendermode", "5");
	DispatchKeyValue(g_is4, "rendercolor", "0 255 0");
	DispatchKeyValue(g_is4, "renderamt", "255");
	DispatchSpawn(g_is4);
	
	TeleportEntity(g_is4, fvec4, NULL_VECTOR, NULL_VECTOR);
	SetVariantString("!activator");
	AcceptEntityInput(g_is4, "SetParent", g_i4);
	
	AcceptEntityInput(g_is4, "ShowSprite");
	AcceptEntityInput(g_i4, "Start");

	RotatingEnt4[client] = g_i4;
	BazookaEnt4[client] = g_is4;
    }
    case 2: {
      	DeleteTrails(client);

	float fvec1[3], fvec2[3], fvec3[3], fvec4[3];
	
	// Trail 1

	GetClientAbsOrigin(client, fvec1);
	fvec1[2] += 50;
	
	int g_i1 = CreateEntityByName("func_rotating");
	int g_is1 = CreateEntityByName("env_spritetrail");
	
	TeleportEntity(g_i1, fvec1, NULL_VECTOR, NULL_VECTOR);
	SetVariantString("!activator");
	AcceptEntityInput(g_i1, "SetParent", client);
	
	DispatchKeyValue(g_i1, "renderfx", "5");
	DispatchKeyValue(g_i1, "rendermode", "5");
	DispatchKeyValue(g_i1, "renderamt", "255");
	DispatchKeyValue(g_i1, "rendercolor", "0 0 255"); 
	DispatchKeyValue(g_i1, "maxspeed", "300");
	DispatchKeyValue(g_i1, "friction", "20");
	DispatchKeyValue(g_i1, "dmg", "0");
	DispatchKeyValue(g_i1, "solid", "0");
	DispatchKeyValue(g_i1, "spawnflags", "64");
	DispatchSpawn(g_i1);
	
	fvec1[0] += 35.0; 
	DispatchKeyValue(g_is1, "lifetime", "1.0");
	DispatchKeyValue(g_is1, "startwidth", "1.0");
	DispatchKeyValue(g_is1, "endwidth", "1.0");
	DispatchKeyValue(g_is1, "spritename", SPRITE);
	DispatchKeyValue(g_is1, "rendermode", "5");
	DispatchKeyValue(g_is1, "rendercolor", "0 0 255");
	DispatchKeyValue(g_is1, "renderamt", "255");
	DispatchSpawn(g_is1);
	
	TeleportEntity(g_is1, fvec1, NULL_VECTOR, NULL_VECTOR);
	SetVariantString("!activator");
	AcceptEntityInput(g_is1, "SetParent", g_i1);
	AcceptEntityInput(g_is1, "ShowSprite");
	AcceptEntityInput(g_i1, "Start");

	RotatingEnt[client] = g_i1;
	BazookaEnt[client] = g_is1;

	// Trail 2
	
	GetClientAbsOrigin(client, fvec2);
	fvec2[2] += 40;
	
	int g_i2 = CreateEntityByName("func_rotating");
	int g_is2 = CreateEntityByName("env_spritetrail");
	
	TeleportEntity(g_i2, fvec2, NULL_VECTOR, NULL_VECTOR);
	SetVariantString("!activator");
	AcceptEntityInput(g_i2, "SetParent", client);
	
	DispatchKeyValue(g_i2, "renderfx", "5");
	DispatchKeyValue(g_i2, "rendermode", "5");
	DispatchKeyValue(g_i2, "renderamt", "255");
	DispatchKeyValue(g_i2, "rendercolor", "0 0 255"); 
	DispatchKeyValue(g_i2, "maxspeed", "255");
	DispatchKeyValue(g_i2, "friction", "20");
	DispatchKeyValue(g_i2, "dmg", "0");
	DispatchKeyValue(g_i2, "solid", "0");
	DispatchKeyValue(g_i2, "spawnflags", "64");
	DispatchSpawn(g_i2);
	
	fvec2[0] -= 35.0;
	DispatchKeyValue(g_is2, "lifetime", "0.8");
	DispatchKeyValue(g_is2, "startwidth", "1.0");
	DispatchKeyValue(g_is2, "endwidth", "1.0");
	DispatchKeyValue(g_is2, "spritename", SPRITE);
	DispatchKeyValue(g_is2, "rendermode", "5");
	DispatchKeyValue(g_is2, "rendercolor", "0 0 255");
	DispatchKeyValue(g_is2, "renderamt", "225");
	
	TeleportEntity(g_is2, fvec2, NULL_VECTOR, NULL_VECTOR);
	SetVariantString("!activator");
	AcceptEntityInput(g_is2, "SetParent", g_i2);
	
	DispatchSpawn(g_is2);
	AcceptEntityInput(g_is2, "ShowSprite");
	AcceptEntityInput(g_i2, "Start");

	RotatingEnt2[client] = g_i2;
	BazookaEnt2[client] = g_is2;

	// Trail 3
	
	GetClientAbsOrigin(client, fvec3);
	fvec3[2] += 30;
	
	int g_i3 = CreateEntityByName("func_rotating");
	int g_is3 = CreateEntityByName("env_spritetrail");
	
	TeleportEntity(g_i3, fvec3, NULL_VECTOR, NULL_VECTOR);
	SetVariantString("!activator");
	AcceptEntityInput(g_i3, "SetParent", client);
	
	DispatchKeyValue(g_i3, "renderfx", "5");
	DispatchKeyValue(g_i3, "rendermode", "5");
	DispatchKeyValue(g_i3, "renderamt", "255");
	DispatchKeyValue(g_i3, "rendercolor", "0 0 255"); 
	DispatchKeyValue(g_i3, "maxspeed", "275");
	DispatchKeyValue(g_i3, "friction", "20");
	DispatchKeyValue(g_i3, "dmg", "0");
	DispatchKeyValue(g_i3, "solid", "0");
	DispatchKeyValue(g_i3, "spawnflags", "64");
	DispatchSpawn(g_i3);
	
	fvec3[0] += 35.0;
	DispatchKeyValue(g_is3, "lifetime", "1.0");
	DispatchKeyValue(g_is3, "startwidth", "1.0");
	DispatchKeyValue(g_is3, "endwidth", "1.0");
	DispatchKeyValue(g_is3, "spritename", SPRITE);
	DispatchKeyValue(g_is3, "rendermode", "5");
	DispatchKeyValue(g_is3, "rendercolor", "0 0 255");
	DispatchKeyValue(g_is3, "renderamt", "255");
	DispatchSpawn(g_is3);
	
	TeleportEntity(g_is3, fvec3, NULL_VECTOR, NULL_VECTOR);
	SetVariantString("!activator");
	AcceptEntityInput(g_is3, "SetParent", g_i3);
	
	AcceptEntityInput(g_is3, "ShowSprite");
	AcceptEntityInput(g_i3, "Start");

	RotatingEnt3[client] = g_i3;
	BazookaEnt3[client] = g_is3;

	// Trail 4
	
	GetClientAbsOrigin(client, fvec4);
	fvec4[2] += 30;
	
	int g_i4 = CreateEntityByName("func_rotating");
	int g_is4 = CreateEntityByName("env_spritetrail");
	
	TeleportEntity(g_i4, fvec4, NULL_VECTOR, NULL_VECTOR);
	SetVariantString("!activator");
	AcceptEntityInput(g_i4, "SetParent", client);
	
	DispatchKeyValue(g_i4, "renderfx", "5");
	DispatchKeyValue(g_i4, "rendermode", "5");
	DispatchKeyValue(g_i4, "renderamt", "250");
	DispatchKeyValue(g_i4, "rendercolor", "0 0 255"); 
	DispatchKeyValue(g_i4, "maxspeed", "255");
	DispatchKeyValue(g_i4, "friction", "20");
	DispatchKeyValue(g_i4, "dmg", "0");
	DispatchKeyValue(g_i4, "solid", "0");
	DispatchKeyValue(g_i4, "spawnflags", "64");
	DispatchSpawn(g_i4);
	
	fvec4[0] += 35.0;
	DispatchKeyValue(g_is4, "lifetime", "0.8");
	DispatchKeyValue(g_is4, "startwidth", "1.0");
	DispatchKeyValue(g_is4, "endwidth", "1.0");
	DispatchKeyValue(g_is4, "spritename", SPRITE);
	DispatchKeyValue(g_is4, "rendermode", "5");
	DispatchKeyValue(g_is4, "rendercolor", "0 0 255");
	DispatchKeyValue(g_is4, "renderamt", "255");
	DispatchSpawn(g_is4);
	
	TeleportEntity(g_is4, fvec4, NULL_VECTOR, NULL_VECTOR);
	SetVariantString("!activator");
	AcceptEntityInput(g_is4, "SetParent", g_i4);
	
	AcceptEntityInput(g_is4, "ShowSprite");
	AcceptEntityInput(g_i4, "Start");

	RotatingEnt4[client] = g_i4;
	BazookaEnt4[client] = g_is4;
    }
    case 3: {
      	DeleteTrails(client);

	float fvec1[3], fvec2[3], fvec3[3], fvec4[3];
	
	// Trail 1

	GetClientAbsOrigin(client, fvec1);
	fvec1[2] += 50;
	
	int g_i1 = CreateEntityByName("func_rotating");
	int g_is1 = CreateEntityByName("env_spritetrail");
	
	TeleportEntity(g_i1, fvec1, NULL_VECTOR, NULL_VECTOR);
	SetVariantString("!activator");
	AcceptEntityInput(g_i1, "SetParent", client);
	
	DispatchKeyValue(g_i1, "renderfx", "5");
	DispatchKeyValue(g_i1, "rendermode", "5");
	DispatchKeyValue(g_i1, "renderamt", "255");
	DispatchKeyValue(g_i1, "rendercolor", "255 255 255"); 
	DispatchKeyValue(g_i1, "maxspeed", "300");
	DispatchKeyValue(g_i1, "friction", "20");
	DispatchKeyValue(g_i1, "dmg", "0");
	DispatchKeyValue(g_i1, "solid", "0");
	DispatchKeyValue(g_i1, "spawnflags", "64");
	DispatchSpawn(g_i1);
	
	fvec1[0] += 35.0; 
	DispatchKeyValue(g_is1, "lifetime", "1.0");
	DispatchKeyValue(g_is1, "startwidth", "3.0");
	DispatchKeyValue(g_is1, "endwidth", "3.0");
	DispatchKeyValue(g_is1, "spritename", SUS);
	DispatchKeyValue(g_is1, "rendermode", "5");
	DispatchKeyValue(g_is1, "rendercolor", "255 255 255");
	DispatchKeyValue(g_is1, "renderamt", "255");
	DispatchSpawn(g_is1);
	
	TeleportEntity(g_is1, fvec1, NULL_VECTOR, NULL_VECTOR);
	SetVariantString("!activator");
	AcceptEntityInput(g_is1, "SetParent", g_i1);
	AcceptEntityInput(g_is1, "ShowSprite");
	AcceptEntityInput(g_i1, "Start");
        SetEntPropFloat(g_is1, Prop_Send, "m_flTextureRes", 0.05);

	RotatingEnt[client] = g_i1;
	BazookaEnt[client] = g_is1;

	// Trail 2
	
	GetClientAbsOrigin(client, fvec2);
	fvec2[2] += 40;
	
	int g_i2 = CreateEntityByName("func_rotating");
	int g_is2 = CreateEntityByName("env_spritetrail");
	
	TeleportEntity(g_i2, fvec2, NULL_VECTOR, NULL_VECTOR);
	SetVariantString("!activator");
	AcceptEntityInput(g_i2, "SetParent", client);
	
	DispatchKeyValue(g_i2, "renderfx", "5");
	DispatchKeyValue(g_i2, "rendermode", "5");
	DispatchKeyValue(g_i2, "renderamt", "255");
	DispatchKeyValue(g_i2, "rendercolor", "255 255 255"); 
	DispatchKeyValue(g_i2, "maxspeed", "255");
	DispatchKeyValue(g_i2, "friction", "20");
	DispatchKeyValue(g_i2, "dmg", "0");
	DispatchKeyValue(g_i2, "solid", "0");
	DispatchKeyValue(g_i2, "spawnflags", "64");
	DispatchSpawn(g_i2);
	
	fvec2[0] -= 35.0;
	DispatchKeyValue(g_is2, "lifetime", "1.0");
	DispatchKeyValue(g_is2, "startwidth", "3.0");
	DispatchKeyValue(g_is2, "endwidth", "3.0");
	DispatchKeyValue(g_is2, "spritename", SUS);
	DispatchKeyValue(g_is2, "rendermode", "5");
	DispatchKeyValue(g_is2, "rendercolor", "255 255 255");
	DispatchKeyValue(g_is2, "renderamt", "225");
	
	TeleportEntity(g_is2, fvec2, NULL_VECTOR, NULL_VECTOR);
	SetVariantString("!activator");
	AcceptEntityInput(g_is2, "SetParent", g_i2);
	
	DispatchSpawn(g_is2);
	AcceptEntityInput(g_is2, "ShowSprite");
	AcceptEntityInput(g_i2, "Start");
        SetEntPropFloat(g_is2, Prop_Send, "m_flTextureRes", 0.05);

	RotatingEnt2[client] = g_i2;
	BazookaEnt2[client] = g_is2;

	// Trail 3
	
	GetClientAbsOrigin(client, fvec3);
	fvec3[2] += 30;
	
	int g_i3 = CreateEntityByName("func_rotating");
	int g_is3 = CreateEntityByName("env_spritetrail");
	
	TeleportEntity(g_i3, fvec3, NULL_VECTOR, NULL_VECTOR);
	SetVariantString("!activator");
	AcceptEntityInput(g_i3, "SetParent", client);
	
	DispatchKeyValue(g_i3, "renderfx", "5");
	DispatchKeyValue(g_i3, "rendermode", "5");
	DispatchKeyValue(g_i3, "renderamt", "255");
	DispatchKeyValue(g_i3, "rendercolor", "255 255 255"); 
	DispatchKeyValue(g_i3, "maxspeed", "275");
	DispatchKeyValue(g_i3, "friction", "20");
	DispatchKeyValue(g_i3, "dmg", "0");
	DispatchKeyValue(g_i3, "solid", "0");
	DispatchKeyValue(g_i3, "spawnflags", "64");
	DispatchSpawn(g_i3);
	
	fvec3[0] += 35.0;
	DispatchKeyValue(g_is3, "lifetime", "1.0");
	DispatchKeyValue(g_is3, "startwidth", "3.0");
	DispatchKeyValue(g_is3, "endwidth", "3.0");
	DispatchKeyValue(g_is3, "spritename", SUS);
	DispatchKeyValue(g_is3, "rendermode", "5");
	DispatchKeyValue(g_is3, "rendercolor", "255 255 255");
	DispatchKeyValue(g_is3, "renderamt", "255");
	DispatchSpawn(g_is3);
	
	TeleportEntity(g_is3, fvec3, NULL_VECTOR, NULL_VECTOR);
	SetVariantString("!activator");
	AcceptEntityInput(g_is3, "SetParent", g_i3);
	
	AcceptEntityInput(g_is3, "ShowSprite");
	AcceptEntityInput(g_i3, "Start");
        SetEntPropFloat(g_is3, Prop_Send, "m_flTextureRes", 0.05);

	RotatingEnt3[client] = g_i3;
	BazookaEnt3[client] = g_is3;

	// Trail 4
	
	GetClientAbsOrigin(client, fvec4);
	fvec4[2] += 30;
	
	int g_i4 = CreateEntityByName("func_rotating");
	int g_is4 = CreateEntityByName("env_spritetrail");
	
	TeleportEntity(g_i4, fvec4, NULL_VECTOR, NULL_VECTOR);
	SetVariantString("!activator");
	AcceptEntityInput(g_i4, "SetParent", client);
	
	DispatchKeyValue(g_i4, "renderfx", "5");
	DispatchKeyValue(g_i4, "rendermode", "5");
	DispatchKeyValue(g_i4, "renderamt", "250");
	DispatchKeyValue(g_i4, "rendercolor", "255 255 255"); 
	DispatchKeyValue(g_i4, "maxspeed", "255");
	DispatchKeyValue(g_i4, "friction", "20");
	DispatchKeyValue(g_i4, "dmg", "0");
	DispatchKeyValue(g_i4, "solid", "0");
	DispatchKeyValue(g_i4, "spawnflags", "64");
	DispatchSpawn(g_i4);
	
	fvec4[0] += 35.0;
	DispatchKeyValue(g_is4, "lifetime", "1.0");
	DispatchKeyValue(g_is4, "startwidth", "3.0");
	DispatchKeyValue(g_is4, "endwidth", "3.0");
	DispatchKeyValue(g_is4, "spritename", SUS);
	DispatchKeyValue(g_is4, "rendermode", "5");
	DispatchKeyValue(g_is4, "rendercolor", "255 255 255");
	DispatchKeyValue(g_is4, "renderamt", "255");
	DispatchSpawn(g_is4);
	
	TeleportEntity(g_is4, fvec4, NULL_VECTOR, NULL_VECTOR);
	SetVariantString("!activator");
	AcceptEntityInput(g_is4, "SetParent", g_i4);
	
	AcceptEntityInput(g_is4, "ShowSprite");
	AcceptEntityInput(g_i4, "Start");
        SetEntPropFloat(g_is4, Prop_Send, "m_flTextureRes", 0.05);

	RotatingEnt4[client] = g_i4;
	BazookaEnt4[client] = g_is4;
    }
  }
}

void DeleteTrails(int client) {
  RemoveBazooka(client);
  //RemoveRotating(client);
}

void RemoveBazooka(int client) {
  if (BazookaEnt[client] > 0 && IsValidEdict(BazookaEnt[client]) && IsValidEntity(BazookaEnt[client])) {
    AcceptEntityInput(BazookaEnt[client], "ClearParent");
    AcceptEntityInput(BazookaEnt[client], "kill");
  }

  if (BazookaEnt2[client] > 0 && IsValidEdict(BazookaEnt2[client]) && IsValidEntity(BazookaEnt2[client])) {
    AcceptEntityInput(BazookaEnt2[client], "ClearParent");
    AcceptEntityInput(BazookaEnt2[client], "kill");
  }

  if (BazookaEnt3[client] > 0 && IsValidEdict(BazookaEnt3[client]) && IsValidEntity(BazookaEnt3[client])) {
    AcceptEntityInput(BazookaEnt3[client], "ClearParent");
    AcceptEntityInput(BazookaEnt3[client], "kill");
  }

  if (BazookaEnt4[client] > 0 && IsValidEdict(BazookaEnt4[client]) && IsValidEntity(BazookaEnt4[client])) {
    AcceptEntityInput(BazookaEnt4[client], "ClearParent");
    AcceptEntityInput(BazookaEnt4[client], "kill");
  }

  if (RotatingEnt[client] > 0 && IsValidEdict(RotatingEnt[client]) && IsValidEntity(RotatingEnt[client])) {
    AcceptEntityInput(RotatingEnt[client], "ClearParent");
    AcceptEntityInput(RotatingEnt[client], "kill");
  }

  if (RotatingEnt2[client] > 0 && IsValidEdict(RotatingEnt2[client]) && IsValidEntity(RotatingEnt2[client])) {
    AcceptEntityInput(BazookaEnt2[client], "ClearParent");
    AcceptEntityInput(BazookaEnt2[client], "kill");
  }

  if (RotatingEnt3[client] > 0 && IsValidEdict(RotatingEnt3[client]) && IsValidEntity(RotatingEnt3[client])) {
    AcceptEntityInput(BazookaEnt3[client], "ClearParent");
    AcceptEntityInput(BazookaEnt3[client], "kill");
  }

  if (RotatingEnt4[client] > 0 && IsValidEdict(RotatingEnt4[client]) && IsValidEntity(RotatingEnt4[client])) {
    AcceptEntityInput(RotatingEnt4[client], "ClearParent");
    AcceptEntityInput(RotatingEnt4[client], "kill");
  }

  RotatingEnt[client] = 0;
  RotatingEnt2[client] = 0;
  RotatingEnt3[client] = 0;
  RotatingEnt4[client] = 0;

  BazookaEnt[client] = 0;
  BazookaEnt2[client] = 0;
  BazookaEnt3[client] = 0;
  BazookaEnt4[client] = 0;
}
/*
void RemoveRotating(int client) {
  if (RotatingEnt[client] > 0 && IsValidEdict(RotatingEnt[client]) && IsValidEntity(RotatingEnt[client])) {
    AcceptEntityInput(RotatingEnt[client], "ClearParent");
    AcceptEntityInput(RotatingEnt[client], "kill");
  }

  if (RotatingEnt2[client] > 0 && IsValidEdict(RotatingEnt2[client]) && IsValidEntity(RotatingEnt2[client])) {
    AcceptEntityInput(BazookaEnt2[client], "ClearParent");
    AcceptEntityInput(BazookaEnt2[client], "kill");
  }

  if (RotatingEnt3[client] > 0 && IsValidEdict(RotatingEnt3[client]) && IsValidEntity(RotatingEnt3[client])) {
    AcceptEntityInput(BazookaEnt3[client], "ClearParent");
    AcceptEntityInput(BazookaEnt3[client], "kill");
  }

  if (RotatingEnt4[client] > 0 && IsValidEdict(RotatingEnt4[client]) && IsValidEntity(RotatingEnt4[client])) {
    AcceptEntityInput(RotatingEnt4[client], "ClearParent");
    AcceptEntityInput(RotatingEnt4[client], "kill");
  }

  RotatingEnt[client] = 0;
  RotatingEnt2[client] = 0;
  RotatingEnt3[client] = 0;
  RotatingEnt4[client] = 0;
}
*/