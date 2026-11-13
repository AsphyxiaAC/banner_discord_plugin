#pragma semicolon 1
#pragma newdecls required
#include <sourcemod>
#include <sdkhooks>
#include <sdktools>
#include <colors>
#include <glow>

#define FENCE_MODEL01 "models/props_wasteland/exterior_fence003b.mdl"
#define FENCE_MODEL02 "models/props_street/police_barricade.mdl"
#define FENCE_MODEL03 "models/props_street/police_barricade3.mdl"
#define FENCE_MODEL04 "models/props_street/police_barricade4.mdl"
#define FENCE_MODEL05 "models/props_wasteland/exterior_fence001a.mdl"
#define FENCE_MODEL06 "models/props_urban/fence_gate001_256.mdl"
#define FENCE_MODEL07 "models/props_wasteland/exterior_fence_notbarbed002c.mdl"
#define FENCE_MODEL08 "models/props_wasteland/exterior_fence_notbarbed002b.mdl"
#define FENCE_MODEL09 "models/props_wasteland/exterior_fence_notbarbed002d.mdl"
#define FENCE_MODEL10 "models/props_wasteland/exterior_fence_notbarbed002f.mdl"
#define FENCE_MODEL11 "models/props_wasteland/exterior_fence_notbarbed002e.mdl"
#define FENCE_MODEL12 "models/props_urban/fence_cover001_256.mdl"
#define FENCE_MODEL13 "models/props_exteriors/roadsidefence_512.mdl"
#define FENCE_MODEL14 "models/props_exteriors/roadsidefence_64.mdl"


int OFFSET_LOCKED,
SaferoomDoor,
g_iCooldown,
g_iRoundCounter,
clientTimeout[66];

bool g_bLocked,
g_bTempBlock,
gbFirstItemPickedUp,
isClientLoading[66];

ConVar cvarLockRoundOne,
cvarLockRoundTwo,
cvarLockGlowRange,
cvarLockHintText,
cvarLockNotify,
cvarClientTimeOut,
g_hStopbots;
Handle g_IsCheckpointDoorOpened;

char cmap[64];

public Plugin myinfo = {
 name = "L4D2 Lock",
 author = "Asphyxia",
 description = "Cierra todas las posibles salidad para esperar el reloj",
 version = "2022",
 url = "https://steamcommunity.com/profiles/76561198850236577/"
};


public void OnPluginStart() {
	LoadTranslations("amazing_lock.phrases");
	OFFSET_LOCKED = FindSendPropInfo("CPropDoorRotatingCheckpoint", "m_bLocked");
	RegAdminCmd("sm_lock", CmdLock, ADMFLAG_ROOT, "Cierra la puerta");
	RegAdminCmd("sm_unlock", CmdUnLock, ADMFLAG_ROOT, "Quitale el seguro a la puerta");
	g_IsCheckpointDoorOpened = CreateGlobalForward("Lock_CheckpointDoorStartOpened", ET_Ignore);
	HookEvent("player_left_checkpoint", Event_LeftSaferoom, EventHookMode_Pre);
	HookEvent("player_team", Event_Join_Team, EventHookMode_Pre);
	HookEvent("round_start", Event_RoundStart, EventHookMode_Pre);
	HookEvent("round_end", Event_RoundEnd, EventHookMode_Pre);
	HookEvent("door_unlocked", Event_DoorUnlocked, EventHookMode_Pre);
	HookEvent("item_pickup", Event_RoundStartAndItemPickup, EventHookMode_Pre);
	cvarLockRoundOne = CreateConVar("l4d2_lock_roundone", "80", "Cuánto tiempo está cerrada la puerta en la ronda 1: esta ronda tarda más en cargarse. (Predeterminado: 40)");
	cvarLockRoundTwo = CreateConVar("l4d2_lock_roundtwo", "80", "Cuánto tiempo la puerta está cerrada con llave en la segunda ronda. (Predeterminado: 30)");
	cvarLockGlowRange = CreateConVar("l4d2_lock_glowrange", "800", "Hasta dónde se aleja el brillo de la puerta de la sala de seguridad. (Predeterminado: 800)");
	cvarLockHintText = CreateConVar("l4d2_lock_hinttext", "1", "¿El complemento imprime la cuenta regresiva en el centro de la pantalla? (Predeterminado: 0)");
	cvarLockNotify = CreateConVar("l4d2_lock_notify", "15", "A qué hora notificar a los jugadores sobre la apertura de la puerta. (Predeterminado: 10)");
	cvarClientTimeOut = CreateConVar("l4d2_lock_timeout", "3", "Esperarán unos segundos después de que un mapa comience a esperar a los jugadores. (Predeterminado: 30)");
	g_hStopbots = FindConVar("sb_move");

	//AutoExecConfig(true, "asphyxia_loock");

	ClearVariables();

}

public void OnMapStart() {

	if (!IsModelPrecached(FENCE_MODEL01)) {
		PrecacheModel(FENCE_MODEL01, true);
	}
	if (!IsModelPrecached(FENCE_MODEL02)) {
		PrecacheModel(FENCE_MODEL02, true);
	}
	if (!IsModelPrecached(FENCE_MODEL03)) {
		PrecacheModel(FENCE_MODEL03, true);
	}
	if (!IsModelPrecached(FENCE_MODEL04)) {
		PrecacheModel(FENCE_MODEL04, true);
	}
	if (!IsModelPrecached(FENCE_MODEL05)) {
		PrecacheModel(FENCE_MODEL05, true);
	}
	if (!IsModelPrecached(FENCE_MODEL06)) {
		PrecacheModel(FENCE_MODEL06, true);
	}
	if (!IsModelPrecached(FENCE_MODEL07)) {
		PrecacheModel(FENCE_MODEL07, true);
	}
	if (!IsModelPrecached(FENCE_MODEL08)) {
		PrecacheModel(FENCE_MODEL08, true);
	}
	if (!IsModelPrecached(FENCE_MODEL09)) {
		PrecacheModel(FENCE_MODEL09, true);
	}
	if (!IsModelPrecached(FENCE_MODEL10)) {
		PrecacheModel(FENCE_MODEL10, true);
	}
	if (!IsModelPrecached(FENCE_MODEL11)) {
		PrecacheModel(FENCE_MODEL11, true);
	}
	if (!IsModelPrecached(FENCE_MODEL12)) {
		PrecacheModel(FENCE_MODEL12, true);
	}
	if (!IsModelPrecached(FENCE_MODEL13)) {
		PrecacheModel(FENCE_MODEL13, true);
	}
	if (!IsModelPrecached(FENCE_MODEL14)) {
		PrecacheModel(FENCE_MODEL14, true);
	}

	PrecacheSound("amazing/safelock/hallowen1.mp3", true);
	PrecacheSound("amazing/safelock/hallowen2.mp3", true);
	PrecacheSound("amazing/safelock/hallowen3.mp3", true);
	PrecacheSound("amazing/safelock/impostor.mp3", true);
	PrecacheSound("amazing/safelock/regresiva.mp3", true);

	AddFileToDownloadsTable("sound/amazing/safelock/hallowen1.mp3");
	AddFileToDownloadsTable("sound/amazing/safelock/hallowen2.mp3");
	AddFileToDownloadsTable("sound/amazing/safelock/hallowen3.mp3");
	AddFileToDownloadsTable("sound/amazing/safelock/impostor.mp3");
	AddFileToDownloadsTable("sound/amazing/safelock/regresiva.mp3");

	GetCurrentMap(cmap, sizeof(cmap));
	g_iRoundCounter = 1;
	ClearVariables();

}

stock void CheatCommand(int client = 0, char[] command, char[] arguments = "") {
	if (!client || !IsClientInGame(client)) {
		for (int target = 1; target <= MaxClients; target++) {
			if (IsClientInGame(target)) {
				client = target;
				break;
			}
		}
		if (!client || !IsClientInGame(client)) {
			return;
		}
	}

	int flags = GetCommandFlags(command);
	SetCommandFlags(command, flags & ~FCVAR_CHEAT);
	FakeClientCommand(client, "%s %s", command, arguments);
	SetCommandFlags(command, flags);
}

void Event_RoundStart(Event event, const char[] name, bool dontBroadcast) {
	ClearVariables();
	gbFirstItemPickedUp = false;
	g_bLocked = true;
	g_bTempBlock = false;
}

void Event_RoundStartAndItemPickup(Event event, const char[] name, bool dontBroadcast) {
	if (!gbFirstItemPickedUp) {
		gbFirstItemPickedUp = true;
		CreateTimer(0.2, PluginStartSequence01);
	}
	if (!g_bTempBlock) {
		g_bTempBlock = true;
		CreateTimer(1.0, LockSafeRoom);
	}
}
/*
void StopBots() {
	SetConVarString(g_hStopbots, "0");
}
*/
void StartBots() {
	SetConVarString(g_hStopbots, "1");
}

stock int isBugged() {
 char mapname[128];
 GetCurrentMap(mapname, sizeof(mapname));
 if ((StrEqual(mapname, "c1m2_streets", false)) || (StrEqual(mapname, "c1m2d_streets", false)) || (StrEqual(mapname, "c1m3_mall", false)) || (StrEqual(mapname, "c1m3d_mall", false)) || (StrEqual(mapname, "c1m4_atrium", false)) || (StrEqual(mapname, "c1m4d_atrium", false)) ||
  (StrEqual(mapname, "c2m2_fairgrounds", false)) || (StrEqual(mapname, "c2m3_coaster", false)) || (StrEqual(mapname, "c2m4_barns", false)) || (StrEqual(mapname, "c2m5_concert", false)) ||
  (StrEqual(mapname, "c3m2_swamp", false)) || (StrEqual(mapname, "c3m3_shantytown", false)) || (StrEqual(mapname, "c3m4_plantation", false)) ||
  (StrEqual(mapname, "c4m2_sugarmill_a", false)) || (StrEqual(mapname, "c4m3_sugarmill_b", false)) || (StrEqual(mapname, "c4m4_milltown_b", false)) || (StrEqual(mapname, "c4m5_milltown_escape", false)) ||
  (StrEqual(mapname, "c5m2_park", false)) || (StrEqual(mapname, "c5m3_cemetery", false)) || (StrEqual(mapname, "c5m4_quarter", false)) || (StrEqual(mapname, "c5m5_bridge", false)) ||
  (StrEqual(mapname, "c6m2_bedlam", false)) || (StrEqual(mapname, "c6m3_port", false)) ||
  (StrEqual(mapname, "c7m2_barge", false)) || (StrEqual(mapname, "c7m3_port", false)) ||
  (StrEqual(mapname, "cwm2_warehouse", false)) || (StrEqual(mapname, "cwm3_drain", false)) || (StrEqual(mapname, "cwm4_building", false)) ||
  (StrEqual(mapname, "c1_2_jam", false)) || (StrEqual(mapname, "c1_3_school", false)) || (StrEqual(mapname, "c1_4_roof_safe", false)) ||
  (StrEqual(mapname, "gasfever_2", false)) || (StrEqual(mapname, "gasfever_3", false)) ||
  (StrEqual(mapname, "c1_mario1_2", false)) || (StrEqual(mapname, "c1_mario1_3", false)) || (StrEqual(mapname, "c1_mario1_4", false)) ||
  (StrEqual(mapname, "lost02_", false)) || (StrEqual(mapname, "lost03", false)) || (StrEqual(mapname, "lost04", false)) || (StrEqual(mapname, "lost02_1", false)) || (StrEqual(mapname, "lost02_2", false)) ||
  (StrEqual(mapname, "bwm2_city")) || (StrEqual(mapname, "bwm3_forest")) || (StrEqual(mapname, "bwm4_rooftops")) || (StrEqual(mapname, "bwm5_bridge")) ||
  (StrEqual(mapname, "l4d2_pasiri2", false)) || (StrEqual(mapname, "l4d2_pasiri3", false)) || (StrEqual(mapname, "l4d2_pasiri4", false)) ||
  (StrEqual(mapname, "l4d2_forest")) || (StrEqual(mapname, "l4d2_tracks")) || (StrEqual(mapname, "l4d2_cave")) || (StrEqual(mapname, "l4d2_backtoboat")) ||
  (StrEqual(mapname, "cbm2_town")) || (StrEqual(mapname, "cbm3_bunker")) ||
  (StrEqual(mapname, "l4d2_garage02_lots_a")) || (StrEqual(mapname, "l4d2_garage02_lots_b")) || (StrEqual(mapname, "l4d2_garage01_alleys_b")) || (StrEqual(mapname, "l4d2_garage01_alleys_escape")) ||
  (StrEqual(mapname, "rivermotel")) || (StrEqual(mapname, "outskirts")) || (StrEqual(mapname, "cityhall")) ||
  (StrEqual(mapname, "jsarena202_alley")) || (StrEqual(mapname, "jsarena203_roof")) || (StrEqual(mapname, "jsarena204_arena")) ||
  (StrEqual(mapname, "ch_map2_temple")) ||
  (StrEqual(mapname, "devilscorridor")) || (StrEqual(mapname, "surface")) || (StrEqual(mapname, "ftlostonahill")) || (StrEqual(mapname, "goingup")) ||
  (StrEqual(mapname, "l4d2_win2")) || (StrEqual(mapname, "l4d2_win3")) || (StrEqual(mapname, "l4d2_win4")) || (StrEqual(mapname, "l4d2_win5")) || (StrEqual(mapname, "l4d2_win6")) ||
  (StrEqual(mapname, "QE_2_remember_me")) || (StrEqual(mapname, "qe_2_remember_me")) || (StrEqual(mapname, "QE_3_unorthodox_paradox")) || (StrEqual(mapname, "qe_3_unorthodox_paradox")) || (StrEqual(mapname, "QE_4_ultimate_test")) || (StrEqual(mapname, "qe_4_ultimate_test")) ||
  (StrEqual(mapname, "gridmap2")) || (StrEqual(mapname, "gridmap3")) || (StrEqual(mapname, "grid4")) ||
  (StrEqual(mapname, "l4d2_pdmesa02_shafted")) || (StrEqual(mapname, "l4d2_pdmesa03_office")) || (StrEqual(mapname, "l4d2_pdmesa04_pointinsert")) || (StrEqual(mapname, "l4d2_pdmesa05_returntoxen")) || (StrEqual(mapname, "l4d2_pdmesa06_xen")) ||
  (StrEqual(mapname, "carnage_basement", false)) || (StrEqual(mapname, "carnage_warehouse", false)) ||
  (StrEqual(mapname, "l4d2_naniwa02_arcade", false)) || (StrEqual(mapname, "l4d2_naniwa03_highway", false)) || (StrEqual(mapname, "l4d2_naniwa04_subway", false)) || (StrEqual(mapname, "l4d2_naniwa05_tower", false)) ||
  (StrEqual(mapname, "dead_death_03", false)) || (StrEqual(mapname, "dead_death_01", false)) || (StrEqual(mapname, "reactor_02_core", false)) ||
  (StrEqual(mapname, "forest_beta407", false)) ||
  (StrEqual(mapname, "2019_M1b", false)) || (StrEqual(mapname, "2019_m1b", false)) || (StrEqual(mapname, "2019_M2b", false)) || (StrEqual(mapname, "2019_m2b", false)) || (StrEqual(mapname, "2019_M3b", false)) || (StrEqual(mapname, "2019_m3b", false)) ||
  (StrEqual(mapname, "l4d2_ravenholmwar_2", false)) || (StrEqual(mapname, "l4d2_ravenholmwar_3", false)) ||
  (StrEqual(mapname, "c8m2_subway_daytime", false)) || (StrEqual(mapname, "c8m3_sewers_daytime", false)) || (StrEqual(mapname, "c8m4_interior_witchesday", false)) || (StrEqual(mapname, "c8m5_rooftop_daytime", false)) ||
  (StrEqual(mapname, "soi_m2_museum", false)) || (StrEqual(mapname, "soi_m3_biolab", false)) || (StrEqual(mapname, "soi_m4_underground", false))) {
  return true;
 }
 return false;
}

stock bool isBugged2() {
 char mapname[128];
 GetCurrentMap(mapname, sizeof(mapname));
 if ((StrEqual(mapname, "c8m2_subway", false)) || (StrEqual(mapname, "l4d2_hospital02_subway")) || (StrEqual(mapname, "c8m3_sewers", false)) || (StrEqual(mapname, "l4d2_hospital03_sewers")) || (StrEqual(mapname, "c8m4_interior", false)) || (StrEqual(mapname, "l4d2_hospital04_interior")) || (StrEqual(mapname, "c8m5_rooftop", false)) || (StrEqual(mapname, "l4d2_hospital05_rooftop")) ||
  (StrEqual(mapname, "c9m2_lots", false)) || (StrEqual(mapname, "c9m2_lots_daytime", false)) ||
  (StrEqual(mapname, "c10m2_drainage", false)) || (StrEqual(mapname, "l4d2_smalltown02_drainage", false)) || (StrEqual(mapname, "c10m3_ranchhouse", false)) || (StrEqual(mapname, "l4d2_smalltown03_ranchhouse", false)) || (StrEqual(mapname, "c10m4_mainstreet", false)) || (StrEqual(mapname, "l4d2_smalltown04_mainstreet", false)) || (StrEqual(mapname, "c10m5_houseboat", false)) || (StrEqual(mapname, "l4d2_smalltown05_houseboat", false)) ||
  (StrEqual(mapname, "c11m2_offices", false)) || (StrEqual(mapname, "c11m3_garage", false)) || (StrEqual(mapname, "c11m4_terminal", false)) || (StrEqual(mapname, "c11m5_runway", false)) ||
  (StrEqual(mapname, "c12m2_traintunnel", false)) || (StrEqual(mapname, "c12m3_bridge", false)) || (StrEqual(mapname, "c12m4_barn", false)) || (StrEqual(mapname, "c12m5_cornfield", false)) ||
  (StrEqual(mapname, "c13m2_southpinestream", false)) || (StrEqual(mapname, "c13m3_memorialbridge", false)) || (StrEqual(mapname, "c13m4_cutthroatcreek", false)) ||
  (StrEqual(mapname, "l4d2_city17_02", false)) || (StrEqual(mapname, "l4d2_city17_03", false)) || (StrEqual(mapname, "l4d2_city17_04", false)) || (StrEqual(mapname, "l4d2_city17_05", false)) ||
  (StrEqual(mapname, "jsgone02_end", false)) ||
  (StrEqual(mapname, "wth_2", false)) || (StrEqual(mapname, "wth_3", false)) || (StrEqual(mapname, "wth_4", false)) || (StrEqual(mapname, "wth_5", false)) ||
  (StrEqual(mapname, "l4d2_darkblood02_engine", false)) || (StrEqual(mapname, "l4d2_darkblood03_platform", false)) || (StrEqual(mapname, "l4d2_darkblood04_extraction", false)) ||
  (StrEqual(mapname, "left4cake201_start", false)) || (StrEqual(mapname, "left4cake202_dos", false)) || (StrEqual(mapname, "left4cake203_tres", false)) ||
  (StrEqual(mapname, "c13m2_southpinestream_night", false)) || (StrEqual(mapname, "c13m3_memorialbridge_night", false)) || (StrEqual(mapname, "c13m4_cutthroatcreek_night", false)) ||
  (StrEqual(mapname, "p84m2_train", false)) || (StrEqual(mapname, "p84m3_clubd", false)) || (StrEqual(mapname, "p84m4_precinct", false)) ||
  (StrEqual(mapname, "l4d2_draxmap2", false)) || (StrEqual(mapname, "l4d2_draxmap3", false)) || (StrEqual(mapname, "l4d2_draxmap4", false)) ||
  (StrEqual(mapname, "l4d2_forest_vs")) || (StrEqual(mapname, "l4d2_tracks_vs")) || (StrEqual(mapname, "l4d2_cave_vs")) || (StrEqual(mapname, "l4d2_backtoboat_vs")) ||
  (StrEqual(mapname, "l4d2_coldfear02_factory")) || (StrEqual(mapname, "l4d2_coldfear03_officebuilding")) || (StrEqual(mapname, "l4d2_coldfear04_roffs")) || (StrEqual(mapname, "l4d2_coldfear05_docks")) ||
  (StrEqual(mapname, "hotel")) || (StrEqual(mapname, "station-a")) || (StrEqual(mapname, "station")) ||
  (StrEqual(mapname, "hellishjourney02")) || (StrEqual(mapname, "hellishjourney02_l4d2")) || (StrEqual(mapname, "hellishjourney03")) || (StrEqual(mapname, "hellishjourney03_l4d2")) ||
  (StrEqual(mapname, "uf2_rooftops")) || (StrEqual(mapname, "uf3_harbor")) || (StrEqual(mapname, "uf4_airfield")) ||
  (StrEqual(mapname, "l4d2_orange02_mountain")) || (StrEqual(mapname, "l4d2_orange03_sky")) || (StrEqual(mapname, "l4d2_orange04_rocket")) ||
  (StrEqual(mapname, "l4d2_scream02_goingup")) || (StrEqual(mapname, "l4d2_scream03_rooftops")) || (StrEqual(mapname, "l4d2_scream04_train")) || (StrEqual(mapname, "l4d2_scream05_finale")) ||
  (StrEqual(mapname, "gemarshy02fac")) || (StrEqual(mapname, "gemarshy03aztec")) ||
  (StrEqual(mapname, "QE2_ep2")) || (StrEqual(mapname, "qe2_ep2")) || (StrEqual(mapname, "QE2_ep3")) || (StrEqual(mapname, "qe2_ep3")) || (StrEqual(mapname, "QE2_ep4")) || (StrEqual(mapname, "qe2_ep4")) || (StrEqual(mapname, "QE2_ep5")) || (StrEqual(mapname, "qe2_ep5")) ||
  (StrEqual(mapname, "wfp2_horn")) || (StrEqual(mapname, "wfp3_mill")) || (StrEqual(mapname, "wfp4_commstation")) ||
  (StrEqual(mapname, "l4d2_diescraper2_streets_35")) || (StrEqual(mapname, "l4d2_diescraper3_mid_35")) || (StrEqual(mapname, "l4d2_diescraper4_top_35")) ||
  (StrEqual(mapname, "busbahnhof1", false)) || (StrEqual(mapname, "l4d2_linz_ok", false)) || (StrEqual(mapname, "l4d2_linz_zurueck", false)) || (StrEqual(mapname, "l4d2_linz_bahnhof", false)) ||
  (StrEqual(mapname, "m2_burbs", false)) || (StrEqual(mapname, "m3_crowd_control", false)) || (StrEqual(mapname, "m4_launchpad", false)) || (StrEqual(mapname, "m5_station_finale", false)) ||
  (StrEqual(mapname, "hotel02_sewer_two", false)) || (StrEqual(mapname, "hotel03_ramsey_two", false)) || (StrEqual(mapname, "hotel04_scaling_two", false)) || (StrEqual(mapname, "hotel05_rooftop_two", false)) ||
  (StrEqual(mapname, "blood_hospital_01", false)) || (StrEqual(mapname, "blood_hospital_02", false)) || (StrEqual(mapname, "blood_hospital_03", false)) ||
  (StrEqual(mapname, "c11m2_offices_day", false)) || (StrEqual(mapname, "c11m3_garage_day", false)) || (StrEqual(mapname, "c11m4_terminal_day", false)) || (StrEqual(mapname, "c11m5_runway_day", false)) ||
  (StrEqual(mapname, "l4d2_the_complex_final_02", false)) || (StrEqual(mapname, "l4d2_the_complex_final_03", false)) ||
  (StrEqual(mapname, "l4d2_fallen02_trenches", false)) || (StrEqual(mapname, "l4d2_fallen03_tower", false)) || (StrEqual(mapname, "l4d2_fallen04_cliff", false)) || (StrEqual(mapname, "l4d2_fallen05_shaft", false))) {
  return true;
 }
 return false;
}


public Action LockSafeRoom(Handle timer) {

	if (isBugged() || isBugged2()) {

		char current_map[56];
		GetCurrentMap(current_map, sizeof(current_map));
		if (StrEqual(current_map, "c10m5_houseboat", false)) {
			SaferoomDoor = Now_FindAndLockSaferoomDoor();
		} else {
			static float vSurvivor[3];
			static float vDoor[3];

			for (int i = 1; i <= MaxClients; i++) {

				if (IsClientInGame(i) && GetClientTeam(i) == 2) {
					GetClientAbsOrigin(i, vSurvivor);

					if (vSurvivor[0] != 0 && vSurvivor[1] != 0 && vSurvivor[2] != 0) {
						int iEnt = -1;
						while ((iEnt = FindEntityByClassname(iEnt, "prop_door_rotating_checkpoint")) != -1) {
							if (! (GetEntProp(iEnt, Prop_Data, "m_spawnflags") == 32768)) {
								GetEntPropVector(iEnt, Prop_Send, "m_vecOrigin", vDoor);
								if (! (GetVectorDistance(vSurvivor, vDoor, false) > 1000)) {
									DispatchKeyValue(iEnt, "spawnflags", "32768");
									if (b_StandartMap()) {
										L4D2_SetEntGlow(iEnt, L4D2Glow_OnLookAt, GetConVarInt(cvarLockGlowRange), 0, {
											255,
											0,
											0
										},
										false);
										SetEntityRenderColor(iEnt, 255, 255, 255, 255);
									}
									HookSingleEntityOutput(iEnt, "OnFullyOpen", OnStartDoorFullyOpened, true);
									SaferoomDoor = iEnt;
								}
							}
						}
					}
				}
			}
			int iEnt = -1;
			while ((iEnt = FindEntityByClassname(iEnt, "prop_door_rotating_checkpoint")) != -1) {
				if (! (GetEntProp(iEnt, Prop_Data, "m_spawnflags") == 32768)) {
					GetEntPropVector(iEnt, Prop_Send, "m_vecOrigin", vDoor);
					if (! (GetVectorDistance(vSurvivor, vDoor, false) > 1000)) {
						DispatchKeyValue(iEnt, "spawnflags", "32768");
						if (b_StandartMap()) {
							L4D2_SetEntGlow(iEnt, L4D2Glow_OnLookAt, GetConVarInt(cvarLockGlowRange), 0, {
								255,
								0,
								0
							},
							false);
							SetEntityRenderColor(iEnt, 255, 255, 255, 255);
						}
						HookSingleEntityOutput(iEnt, "OnFullyOpen", OnStartDoorFullyOpened, true);
						SaferoomDoor = iEnt;
					}
				}
			}
		}

	} else {
		blockPath();
	}

	return Plugin_Continue;
}


public Action PluginStartSequence01(Handle timer) {
	for (int i = 1; i <= MaxClients; i++) {

		isClientLoading[i] = true;
		clientTimeout[i] = 0;

	}
	CreateTimer(0.2, Plugin_StartSequence02);
	return Plugin_Continue;
}

stock int Now_FindAndLockSaferoomDoor() {
	int ent = -1;
	while ((ent = FindEntityByClassnameEx(ent, "prop_door_rotating_checkpoint")) != -1) {
		if (IsValidEntity(ent)) {
			if (GetEntData(ent, OFFSET_LOCKED, 1)) {
				DispatchKeyValue(ent, "spawnflags", "32768");
				if (b_StandartMap()) {
					L4D2_SetEntGlow(ent, L4D2Glow_OnLookAt, GetConVarInt(cvarLockGlowRange), 0, {
						0,
						255,
						0
					},
					false);
					SetEntityRenderColor(ent, 255, 255, 255, 255);
				}
				HookSingleEntityOutput(ent, "OnFullyOpen", OnStartDoorFullyOpened, true);
				return ent;
			}
		}
	}

	return ent;
}

stock int FindEntityByClassnameEx(int startEnt, const char[] classname) {
	while (startEnt > -1 && !IsValidEntity(startEnt)) {
		startEnt--;
	}
	return FindEntityByClassname(startEnt, classname);
}

stock void Now_UnlockSaferoomDoor() {

	if (SaferoomDoor > 0 && IsValidEntity(SaferoomDoor)) {
		DispatchKeyValue(SaferoomDoor, "spawnflags", "8192");
		if (b_StandartMap()) {
			L4D2_SetEntGlow(SaferoomDoor, L4D2Glow_OnLookAt, GetConVarInt(cvarLockGlowRange), 0, {
				0,
				255,
				0
			},
			false);
			SetEntityRenderColor(SaferoomDoor, 255, 255, 255, 255);
		}
	}
	Call_StartForward(g_IsCheckpointDoorOpened);
	Call_Finish();
}

public Action Plugin_StartSequence02(Handle timer) {
	CreateTimer(1.0, LoadingTimer);
	return Plugin_Continue;
}

public Action LoadingTimer(Handle timer) {

	CreateTimer(1.0, timerLockSwitch, _, TIMER_FLAG_NO_MAPCHANGE | TIMER_REPEAT);
	return Plugin_Continue;

}

void Event_LeftSaferoom(Event event, const char[] name, bool dontBroadcast) {
	g_bLocked = false;
}

public Action Event_DoorUnlocked(Event event, const char[] name, bool dontBroadcast) {
	if (g_bLocked == true) {
		int client = GetClientOfUserId(GetEventInt(event, "userid"));

		if (!IsFakeClient(client) && IsClientInGame(client)) {
			//PrintToChat(client, "[DOORLOCK] EL CAMINO SE ABRIRA EN %i SEGUNDOS! ESPERE POR FAVOR", g_iCooldown);
		}
	}
	return Plugin_Handled;
}

public Action Event_RoundEnd(Event event, const char[] name, bool dontBroadcast) {
	g_iRoundCounter = 2;
	ClearVariables();
	return Plugin_Continue;
}

public Action CmdLock(int client, int args) {
	char class[128];
	int i = MaxClients + 1;
	while (i <= 2048) {
		if (IsValidEntity(i)) {
			GetEdictClassname(i, class, sizeof(class));
			if (StrEqual(class, "prop_door_rotating_checkpoint", true)) {
				AcceptEntityInput(i, "Close");
				AcceptEntityInput(i, "Lock");
				SetVariantString("spawnflags 40960");
				AcceptEntityInput(i, "AddOutput");
				if (b_StandartMap()) {
					L4D2_SetEntGlow(i, L4D2Glow_OnLookAt, GetConVarInt(cvarLockGlowRange), 0, {
						255,
						0,
						0
					},
					false);
					SetEntityRenderColor(i, 255, 255, 255, 255);
				}
			}
		}
		i++;
	}
	//PrintToChat(client, "\x05[\x04DOORLOCK\x05]\x01 Saferoom doors are locked!");
	return Plugin_Handled;
}


// ============================================ ROJO FENCE 1 ===================================================

stock int blockPath() {
	float fnOrigin[3],
	fnAngles[3];
	int fence = CreateEntityByName("prop_dynamic_override");
	SetEntityRenderColor(fence, 255, 0, 0, 255);
	if (StrEqual(cmap, "c1m1_hotel")) {
		DispatchKeyValue(fence, "model", FENCE_MODEL01);

		fnOrigin[0] = 392.003998;
		fnAngles[0] = 0.409058;
		fnOrigin[1] = 5635.555176;
		fnAngles[1] = 178.616119;
		fnOrigin[2] = 2925.031250;
		fnAngles[2] = 0.000000;
	} else if (StrEqual(cmap, "c2m1_highway")) {
		DispatchKeyValue(fence, "model", FENCE_MODEL13);

		fnOrigin[0] = 9982.000000;
		fnAngles[0] = 720.000000;
		fnOrigin[1] = 8422.000000;
		fnAngles[1] = 179.000000;
		fnOrigin[2] = -522.000000;
		fnAngles[2] = 0.000000;
	} else if (StrEqual(cmap, "c3m1_plankcountry")) {
		DispatchKeyValue(fence, "model", FENCE_MODEL06);

		fnOrigin[0] = -12486.348633;
		fnAngles[0] = 1.611764;
		fnOrigin[1] = 10438.381836;
		fnAngles[1] = -27.414877;
		fnOrigin[2] = 244.893372;
		fnAngles[2] = 0.000000;
	} else if (StrEqual(cmap, "c4m1_milltown_a")) {
		DispatchKeyValue(fence, "model", FENCE_MODEL01);

		fnOrigin[0] = -6358.857422;
		fnAngles[0] = 1.356968;
		fnOrigin[1] = 7455.994141;
		fnAngles[1] = 180.000000;
		fnOrigin[2] = 180.031250;
		fnAngles[2] = 0.000000;
	} else if (StrEqual(cmap, "c7m1_docks")) {
		DispatchKeyValue(fence, "model", FENCE_MODEL04);

		fnOrigin[0] = 13365.000000;
		fnAngles[0] = 0.000000;
		fnOrigin[1] = 2152.000000;
		fnAngles[1] = -178.000000;
		fnOrigin[2] = -94.000000;
		fnAngles[2] = 0.000000;
	} else if (StrEqual(cmap, "c8m1_apartment") || StrEqual(cmap, "l4d2_hospital01_apartment")) {
		DispatchKeyValue(fence, "model", FENCE_MODEL13);

		fnOrigin[0] = 2300.000000;
		fnAngles[0] = 360.000000;
		fnOrigin[1] = 1032.000000;
		fnAngles[1] = -0.000000;
		fnOrigin[2] = 484.000000;
		fnAngles[2] = 0.000000;
	} else if (StrEqual(cmap, "c9m1_alleys")) {
		DispatchKeyValue(fence, "model", FENCE_MODEL04);

		fnOrigin[0] = -9067.495117;
		fnAngles[0] = -2.968737;
		fnOrigin[1] = -9684.145508;
		fnAngles[1] = -92.191689;
		fnOrigin[2] = -2.509978;
		fnAngles[2] = 0.000000;
	} else if (StrEqual(cmap, "c11m1_greenhouse")) {
		DispatchKeyValue(fence, "model", FENCE_MODEL13);

		fnOrigin[0] = 6290.000000;
		fnAngles[0] = 0.000000;
		fnOrigin[1] = -291.000000;
		fnAngles[1] = 180.000000;
		fnOrigin[2] = 848.000000;
		fnAngles[2] = 0.000000;
	} else if (StrEqual(cmap, "l4d2_orange01_city")) {
		DispatchKeyValue(fence, "model", FENCE_MODEL03);

		fnOrigin[0] = -2539.044189;
		fnAngles[0] = -0.306694;
		fnOrigin[1] = -3554.748047;
		fnAngles[1] = -0.295615;
		fnOrigin[2] = 512.031250;
		fnAngles[2] = 0.000000;
	} else if (StrEqual(cmap, "l4d2_city17_01")) {
		DispatchKeyValue(fence, "model", FENCE_MODEL12);

		fnOrigin[0] = 3776.000000;
		fnAngles[0] = 0.000000;
		fnOrigin[1] = -5044.000000;
		fnAngles[1] = 89.000000;
		fnOrigin[2] = -120.000000;
		fnAngles[2] = 0.000000;
	} else if (StrEqual(cmap, "bwm1_climb")) {
		DispatchKeyValue(fence, "model", FENCE_MODEL06);

		fnOrigin[0] = -522.000000;
		fnAngles[0] = 0.000000;
		fnOrigin[1] = 702.000000;
		fnAngles[1] = 179.000000;
		fnOrigin[2] = 0.000000;
		fnAngles[2] = 0.000000;
	} else if (StrEqual(cmap, "c14m1_junkyard")) {
		DispatchKeyValue(fence, "model", FENCE_MODEL04);

		fnOrigin[0] = -4842.000000;
		fnAngles[0] = 0.000000;
		fnOrigin[1] = -10094.000000;
		fnAngles[1] = 90.000000;
		fnOrigin[2] = -291.000000;
		fnAngles[2] = 0.000000;
	}
	SetEntProp(fence, Prop_Send, "m_nSolidType", 6);
	DispatchKeyValue(fence, "targetname", "anti-rush_system-l4d2_fence");
	DispatchSpawn(fence);
	TeleportEntity(fence, fnOrigin, fnAngles, NULL_VECTOR);

// ============================================ VERDE FENCE 2 ===================================================

	float fn2Origin[3],
	fn2Angles[3];
	int fence2 = CreateEntityByName("prop_dynamic_override");
	SetEntityRenderColor(fence2, 0, 255, 0, 255);
	if (StrEqual(cmap, "c2m1_highway")) {
		DispatchKeyValue(fence2, "model", FENCE_MODEL13);

		fn2Origin[0] = 9973.000000;
		fn2Angles[0] = 720.000000;
		fn2Origin[1] = 7910.000000;
		fn2Angles[1] = 179.000000;
		fn2Origin[2] = -522.000000;
		fn2Angles[2] = 0.000000;
	} else if (StrEqual(cmap, "c8m1_apartment") || StrEqual(cmap, "l4d2_hospital01_apartment")) {
		DispatchKeyValue(fence2, "model", FENCE_MODEL13);

		fn2Origin[0] = 2049.000000;
		fn2Angles[0] = 0.000000;
		fn2Origin[1] = 1423.000000;
		fn2Angles[1] = 90.000000;
		fn2Origin[2] = 484.000000;
		fn2Angles[2] = 0.000000;
	} else if (StrEqual(cmap, "c4m1_milltown_a")) {
		DispatchKeyValue(fence2, "model", FENCE_MODEL04);

		fn2Origin[0] = -6362.469727;
		fn2Angles[0] = 1.476095;
		fn2Origin[1] = 7397.324707;
		fn2Angles[1] = 180.000000;
		fn2Origin[2] = 306.031250;
		fn2Angles[2] = 0.000000;
	} else if (StrEqual(cmap, "c9m1_alleys")) {
		DispatchKeyValue(fence2, "model", FENCE_MODEL04);

		fn2Origin[0] = -9617.561523;
		fn2Angles[0] = -0.119123;
		fn2Origin[1] = -9659.479492;
		fn2Angles[1] = -90.020599;
		fn2Origin[2] = -2.663688;
		fn2Angles[2] = 0.000000;
	} else if (StrEqual(cmap, "c11m1_greenhouse")) {
		DispatchKeyValue(fence2, "model", FENCE_MODEL13);

		fn2Origin[0] = 6290.000000;
		fn2Angles[0] = 0.000000;
		fn2Origin[1] = -803.000000;
		fn2Angles[1] = 180.000000;
		fn2Origin[2] = 848.000000;
		fn2Angles[2] = 0.000000;
	} else if (StrEqual(cmap, "c12m1_hilltop") || StrEqual(cmap, "C12m1_hilltop")) {
		DispatchKeyValue(fence2, "model", FENCE_MODEL13);

		fn2Origin[0] = -8075.000000;
		fn2Angles[0] = 0.000000;
		fn2Origin[1] = -15100.000000;
		fn2Angles[1] = -180.000000;
		fn2Origin[2] = 404.000000;
		fn2Angles[2] = 0.000000;
	} else if (StrEqual(cmap, "l4d2_city17_01")) {
		DispatchKeyValue(fence, "model", FENCE_MODEL12);

		fnOrigin[0] = 4015.000000;
		fnAngles[0] = 0.000000;
		fnOrigin[1] = -5022.000000;
		fnAngles[1] = 93.000000;
		fnOrigin[2] = -124.000000;
		fnAngles[2] = 0.000000;
	} else if (StrEqual(cmap, "c6m1_riverbank")) {
		DispatchKeyValue(fence2, "model", FENCE_MODEL13);

		fn2Origin[0] = 892.000000;
		fn2Angles[0] = 0.000000;
		fn2Origin[1] = 3661.000000;
		fn2Angles[1] = -90.000000;
		fn2Origin[2] = 96.000000;
		fn2Angles[2] = 0.000000;
	} else if (StrEqual(cmap, "c14m1_junkyard")) {
		DispatchKeyValue(fence2, "model", FENCE_MODEL04);

		fn2Origin[0] = -4270.000000;
		fn2Angles[0] = 0.000000;
		fn2Origin[1] = -10094.000000;
		fn2Angles[1] = 90.000000;
		fn2Origin[2] = -291.000000;
		fn2Angles[2] = 0.000000;
	} else if (StrEqual(cmap, "c7m1_docks")) {
		DispatchKeyValue(fence2, "model", FENCE_MODEL04);

		fn2Origin[0] = 13384.000000;
		fn2Angles[0] = 0.000000;
		fn2Origin[1] = 1580.000000;
		fn2Angles[1] = -178.000000;
		fn2Origin[2] = -94.000000;
		fn2Angles[2] = 0.000000;

	}
	SetEntProp(fence2, Prop_Send, "m_nSolidType", 6);
	DispatchKeyValue(fence2, "targetname", "anti-rush_system-l4d2_fence");
	DispatchSpawn(fence2);
	TeleportEntity(fence2, fn2Origin, fn2Angles, NULL_VECTOR);

// ============================================ AZUL FENCE 3 ===================================================

	float fn3Origin[3],
	fn3Angles[3];
	int fence3 = CreateEntityByName("prop_dynamic_override");
	SetEntityRenderColor(fence3, 0, 0, 255, 255);
	if (StrEqual(cmap, "c4m1_milltown_a")) {
		DispatchKeyValue(fence3, "model", FENCE_MODEL03);

		fn3Origin[0] = -6366.153320;
		fn3Angles[0] = 2.018882;
		fn3Origin[1] = 6976.294922;
		fn3Angles[1] = -1.210750;
		fn3Origin[2] = 232.031265;
		fn3Angles[2] = 0.000000;
	} else if (StrEqual(cmap, "c8m1_apartment") || StrEqual(cmap, "l4d2_hospital01_apartment")) {
		DispatchKeyValue(fence3, "model", FENCE_MODEL13);

		fn3Origin[0] = 1550.000000;
		fn3Angles[0] = 0.000000;
		fn3Origin[1] = 1032.000000;
		fn3Angles[1] = 180.000000;
		fn3Origin[2] = 484.000000;
		fn3Angles[2] = 0.000000;
	} else if (StrEqual(cmap, "c9m1_alleys")) {
		DispatchKeyValue(fence3, "model", FENCE_MODEL04);

		fn3Origin[0] = -10102.182617;
		fn3Angles[0] = 1.237835;
		fn3Origin[1] = -9660.498047;
		fn3Angles[1] = -90.156395;
		fn3Origin[2] = -5.845541;
		fn3Angles[2] = 0.000000;
	} else if (StrEqual(cmap, "l4d2_city17_01")) {
		DispatchKeyValue(fence3, "model", FENCE_MODEL12);

		fn3Origin[0] = 4218.000000;
		fn3Angles[0] = 0.000000;
		fn3Origin[1] = -5016.000000;
		fn3Angles[1] = -93.000000;
		fn3Origin[2] = -124.000000;
		fn3Angles[2] = 0.000000;
	} else if (StrEqual(cmap, "c2m1_highway")) {
		DispatchKeyValue(fence3, "model", FENCE_MODEL13);

		fn3Origin[0] = 9964.000000;
		fn3Angles[0] = 720.000000;
		fn3Origin[1] = 7398.000000;
		fn3Angles[1] = 179.000000;
		fn3Origin[2] = -522.000000;
		fn3Angles[2] = 0.000000;
	} else if (StrEqual(cmap, "c5m1_waterfront")) {
		DispatchKeyValue(fence3, "model", FENCE_MODEL13);

		fn3Origin[0] = 616.000000;
		fn3Angles[0] = 360.000000;
		fn3Origin[1] = -36.000000;
		fn3Angles[1] = 180.000000;
		fn3Origin[2] = -377.000000;
		fn3Angles[2] = 0.000000;
	} else if (StrEqual(cmap, "c13m1_alpinecreek") || StrEqual(cmap, "c13m1_alpinecreek_night")) {
		DispatchKeyValue(fence3, "model", FENCE_MODEL13);

		fn3Origin[0] = -3016.000000;
		fn3Angles[0] = 0.000000;
		fn3Origin[1] = -221.000000;
		fn3Angles[1] = 90.000000;
		fn3Origin[2] = 199.000000;
		fn3Angles[2] = 0.000000;
	} else if (StrEqual(cmap, "c14m1_junkyard")) {
		DispatchKeyValue(fence3, "model", FENCE_MODEL04);

		fn3Origin[0] = -3698.000000;
		fn3Angles[0] = 0.000000;
		fn3Origin[1] = -10094.000000;
		fn3Angles[1] = 90.000000;
		fn3Origin[2] = -291.000000;
		fn3Angles[2] = 0.000000;

	}
	SetEntProp(fence3, Prop_Send, "m_nSolidType", 6);
	DispatchKeyValue(fence3, "targetname", "anti-rush_system-l4d2_fence");
	DispatchSpawn(fence3);
	TeleportEntity(fence3, fn3Origin, fn3Angles, NULL_VECTOR);

// ============================================ ROJO FENCE 4 ===================================================

	float fn4Origin[3],
	fn4Angles[3];
	int fence4 = CreateEntityByName("prop_dynamic_override");
	SetEntityRenderColor(fence4, 255, 0, 0, 255);
	if (StrEqual(cmap, "c10m1_caves")) {
		DispatchKeyValue(fence4, "model", FENCE_MODEL13);

		fn4Origin[0] = -11750.000000;
		fn4Angles[0] = 0.000000;
		fn4Origin[1] = -14192.000000;
		fn4Angles[1] = 91.000000;
		fn4Origin[2] = -125.000000;
		fn4Angles[2] = 0.000000;
	} else if (StrEqual(cmap, "c8m1_apartment") || StrEqual(cmap, "l4d2_hospital01_apartment")) {
		DispatchKeyValue(fence4, "model", FENCE_MODEL14);

		fn4Origin[0] = 2300.000000;
		fn4Angles[0] = 0.000000;
		fn4Origin[1] = 1384.000000;
		fn4Angles[1] = -0.000000;
		fn4Origin[2] = 484.000000;
		fn4Angles[2] = 0.000000;
	} else if (StrEqual(cmap, "c12m1_hilltop") || StrEqual(cmap, "C12m1_hilltop")) {
		DispatchKeyValue(fence4, "model", FENCE_MODEL13);

		fn4Origin[0] = -8075.000000;
		fn4Angles[0] = 0.000000;
		fn4Origin[1] = -15100.000000;
		fn4Angles[1] = -180.000000;
		fn4Origin[2] = 276.000000;
		fn4Angles[2] = 0.000000;

	}
	SetEntProp(fence4, Prop_Send, "m_nSolidType", 6);
	DispatchKeyValue(fence4, "targetname", "anti-rush_system-l4d2_fence");
	DispatchSpawn(fence4);
	TeleportEntity(fence4, fn4Origin, fn4Angles, NULL_VECTOR);

// ============================================ VERDE FENCE 5 ===================================================

	float fn5Origin[3],
	fn5Angles[3];
	int fence5 = CreateEntityByName("prop_dynamic_override");
	SetEntityRenderColor(fence5, 0, 255, 0, 255);
	if (StrEqual(cmap, "c10m1_caves")) {
		DispatchKeyValue(fence5, "model", FENCE_MODEL13);

		fn5Origin[0] = -11750.000000;
		fn5Angles[0] = 0.000000;
		fn5Origin[1] = -14192.000000;
		fn5Angles[1] = 91.000000;
		fn5Origin[2] = 3.000000;
		fn5Angles[2] = 0.000000;
	} else if (StrEqual(cmap, "c13m1_alpinecreek") || StrEqual(cmap, "c13m1_alpinecreek_night")) {
		DispatchKeyValue(fence5, "model", FENCE_MODEL13);

		fn5Origin[0] = -3016.000000;
		fn5Angles[0] = 0.000000;
		fn5Origin[1] = -221.000000;
		fn5Angles[1] = 90.000000;
		fn5Origin[2] = 71.000000;
		fn5Angles[2] = 0.000000;

	}
	SetEntProp(fence5, Prop_Send, "m_nSolidType", 6);
	DispatchKeyValue(fence5, "targetname", "anti-rush_system-l4d2_fence");
	DispatchSpawn(fence5);
	TeleportEntity(fence5, fn5Origin, fn5Angles, NULL_VECTOR);

// ============================================ AZUL FENCE 6 ===================================================

	float fn6Origin[3],
	fn6Angles[3];
	int fence6 = CreateEntityByName("prop_dynamic_override");
	SetEntityRenderColor(fence6, 0, 0, 255, 255);
	if (StrEqual(cmap, "c10m1_caves")) {
		DispatchKeyValue(fence6, "model", FENCE_MODEL13);

		fn6Origin[0] = -12262.000000;
		fn6Angles[0] = 0.000000;
		fn6Origin[1] = -14201.000000;
		fn6Angles[1] = 91.000000;
		fn6Origin[2] = -125.000000;
		fn6Angles[2] = 0.000000;
	} else if (StrEqual(cmap, "c8m1_apartment") || StrEqual(cmap, "l4d2_hospital01_apartment")) {
		DispatchKeyValue(fence6, "model", FENCE_MODEL14);

		fn6Origin[0] = 1550.000000;
		fn6Angles[0] = 0.000000;
		fn6Origin[1] = 1320.000000;
		fn6Angles[1] = 180.000000;
		fn6Origin[2] = 484.000000;
		fn6Angles[2] = 0.000000;

	}
	SetEntProp(fence6, Prop_Send, "m_nSolidType", 6);
	DispatchKeyValue(fence6, "targetname", "anti-rush_system-l4d2_fence");
	DispatchSpawn(fence6);
	TeleportEntity(fence6, fn6Origin, fn6Angles, NULL_VECTOR);

// ============================================ AMARILLO FENCE 7 ===================================================

	float fn7Origin[3],
	fn7Angles[3];
	int fence7 = CreateEntityByName("prop_dynamic_override");
	SetEntityRenderColor(fence7, 255, 255, 0, 255);
	if (StrEqual(cmap, "c10m1_caves")) {
		DispatchKeyValue(fence7, "model", FENCE_MODEL13);

		fn7Origin[0] = -12262.000000;
		fn7Angles[0] = 0.000000;
		fn7Origin[1] = -14201.000000;
		fn7Angles[1] = 91.000000;
		fn7Origin[2] = 3.000000;
		fn7Angles[2] = 0.000000;
	} else if (StrEqual(cmap, "c8m1_apartment") || StrEqual(cmap, "l4d2_hospital01_apartment")) {
		DispatchKeyValue(fence7, "model", FENCE_MODEL06);

		fn7Origin[0] = 1782.000000;
		fn7Angles[0] = 360.000000;
		fn7Origin[1] = 1144.000000;
		fn7Angles[1] = 180.000000;
		fn7Origin[2] = 432.000000;
		fn7Angles[2] = 0.000000;

	}
	SetEntProp(fence7, Prop_Send, "m_nSolidType", 6);
	DispatchKeyValue(fence7, "targetname", "anti-rush_system-l4d2_fence");
	DispatchSpawn(fence7);
	TeleportEntity(fence7, fn7Origin, fn7Angles, NULL_VECTOR);

// ============================================ ROJO FENCE 8 ===================================================

	float fn8Origin[3],
	fn8Angles[3];
	int fence8 = CreateEntityByName("prop_dynamic_override");
	SetEntityRenderColor(fence8, 255, 0, 0, 255);
	if (StrEqual(cmap, "c8m1_apartment") || StrEqual(cmap, "l4d2_hospital01_apartment")) {
		DispatchKeyValue(fence8, "model", FENCE_MODEL14);

		fn8Origin[0] = 2300.000000;
		fn8Angles[0] = 0.000000;
		fn8Origin[1] = 1320.000000;
		fn8Angles[1] = -0.000000;
		fn8Origin[2] = 484.000000;
		fn8Angles[2] = 0.000000;

	}
	SetEntProp(fence8, Prop_Send, "m_nSolidType", 6);
	DispatchKeyValue(fence8, "targetname", "anti-rush_system-l4d2_fence");
	DispatchSpawn(fence8);
	TeleportEntity(fence8, fn8Origin, fn8Angles, NULL_VECTOR);

// ============================================ AZUL FENCE 9 ===================================================

	float fn9Origin[3],
	fn9Angles[3];
	int fence9 = CreateEntityByName("prop_dynamic_override");
	SetEntityRenderColor(fence9, 0, 0, 255, 255);
	if (StrEqual(cmap, "c8m1_apartment") || StrEqual(cmap, "l4d2_hospital01_apartment")) {
		DispatchKeyValue(fence9, "model", FENCE_MODEL14);

		fn9Origin[0] = 1550.000000;
		fn9Angles[0] = 0.000000;
		fn9Origin[1] = 1384.000000;
		fn9Angles[1] = 180.000000;
		fn9Origin[2] = 484.000000;
		fn9Angles[2] = 0.000000;

	}
	SetEntProp(fence9, Prop_Send, "m_nSolidType", 6);
	DispatchKeyValue(fence9, "targetname", "anti-rush_system-l4d2_fence");
	DispatchSpawn(fence9);
	TeleportEntity(fence9, fn9Origin, fn9Angles, NULL_VECTOR);

// ============================================ AMARILLO FENCE 10 ===================================================

	float fn10Origin[3],
	fn10Angles[3];
	int fence10 = CreateEntityByName("prop_dynamic_override");
	SetEntityRenderColor(fence10, 255, 255, 0, 255);
	if (StrEqual(cmap, "c8m1_apartment") || StrEqual(cmap, "l4d2_hospital01_apartment")) {
		DispatchKeyValue(fence10, "model", FENCE_MODEL01);

		fn10Origin[0] = 2131.000000;
		fn10Angles[0] = 1170.000000;
		fn10Origin[1] = 911.000000;
		fn10Angles[1] = 180.000000;
		fn10Origin[2] = 462.000000;
		fn10Angles[2] = 0.000000;

	}
	SetEntProp(fence10, Prop_Send, "m_nSolidType", 6);
	DispatchKeyValue(fence10, "targetname", "anti-rush_system-l4d2_fence");
	DispatchSpawn(fence10);
	TeleportEntity(fence10, fn10Origin, fn10Angles, NULL_VECTOR);

	g_bLocked = true;
	//StopBots();
	StartBots();
	return 0;
}

// ============================================ ANTI RUSH ===================================================

stock void unblockPath() {
	CheatCommand(_, "ent_fire", "anti-rush_system-l4d2_fence KillHierarchy");

	g_bLocked = false;
	StartBots();
}

// ============================================ UNLOCK ===================================================

public Action CmdUnLock(int client, int args) {
	char class[128];
	int i = MaxClients + 1;
	while (i <= 2048) {
		if (IsValidEntity(i)) {
			GetEdictClassname(i, class, sizeof(class));
			if (StrEqual(class, "prop_door_rotating_checkpoint", true)) {
				SetVariantString("spawnflags 8192");
				AcceptEntityInput(i, "AddOutput");
				AcceptEntityInput(i, "Unlock");
				AcceptEntityInput(i, "Open");
				if (b_StandartMap()) {
					L4D2_SetEntGlow(i, L4D2Glow_OnLookAt, 1000, GetConVarInt(cvarLockGlowRange), {
						0,
						255,
						127
					},
					false);
					SetEntityRenderColor(i, 255, 255, 255, 255);
				}
			}
		}
		i++;
	}
	//PrintToChat(client, "\x05[\x04DOORLOCK\x05]\x01 Saferoom doors are unlocked!");
	return Plugin_Handled;
}

// ============================================ EVENTO DE PANICO ===================================================

void PanicEvent()
{
    int Director = CreateEntityByName("info_director");
    DispatchSpawn(Director);
    AcceptEntityInput(Director, "ForcePanicEvent");
    AcceptEntityInput(Director, "Kill");
}

// ============================================ CONTEO UNLOCK ===================================================

public Action timerLockSwitch(Handle timer) {
	if (isFinishedLoading()) {

        if (g_iCooldown == 0)
        {
            PanicEvent();
        }
        if (g_iCooldown == 5)
        {
            PanicEvent();
        }

	if (isBugged() || isBugged2()) {

			if (!bFirstMapOfCampaign()) {
				if (g_iCooldown > 0) {
					g_bLocked = true;
				} else {
					if (g_iCooldown) {

						if (g_iCooldown < 0 || g_bLocked) {

							return Plugin_Stop;
						}
					}

					Now_UnlockSaferoomDoor();
					g_bLocked = false;
					CPrintToChatAll("%t", "OPENED");

					if (GetConVarInt(cvarLockHintText) == 1) {
						PrintHintTextToAll("%t", "LEST_GO1");
					}
				}
				if (GetConVarInt(cvarLockHintText) == 1) {
					if (g_iCooldown > 0) {
						PrintHintTextToAll("%t", "TIME_LEST_GO1", g_iCooldown);

						if (g_iCooldown == 70)  
				{
					CPrintToChatAll("%t", "READY1");
        				switch (GetRandomInt(1, 3))
        				{
            					case 1: EmitCountSound("hallowen1", 240);                                   
            					case 2: EmitCountSound("hallowen2", 240);  
            					case 3: EmitCountSound("hallowen3", 240);  
        				}
				}

						else if (g_iCooldown == 20) {
				CPrintToChatAll("%t", "TIME_OPENED1");
				}

						else if (g_iCooldown == 10) {
                        	EmitCountSound("regresiva", 240);  
				CPrintToChatAll("%t", "WAS_IMPOSTER1");
				}
					}
				}

				if (g_iCooldown == 0) {
                         	EmitCountSound("impostor", 120); 
				}

				if (GetConVarInt(cvarLockHintText) != 1 && g_iCooldown <= GetConVarInt(cvarLockNotify) && g_iCooldown > 0) {
					for (int i = 1; i <= MaxClients; i++) {
						if (IsClientInGame(i) && (GetClientTeam(i) == 2)) PrintCenterText(i, "Door will open in: %i seconds! Please wait.", g_iCooldown);
					}
				}

				g_iCooldown -= 1;
			}

		} else {
			if (g_iCooldown > 0) {
				g_bLocked = true;
			} else {
				if (g_iCooldown) {

					if (g_iCooldown < 0 || g_bLocked) {

						return Plugin_Stop;
					}
				}

				unblockPath();
				g_bLocked = false;
				CPrintToChatAll("%t", "LOCK_DOOR");

				if (GetConVarInt(cvarLockHintText) == 1) {
					PrintHintTextToAll("%t", "LEST_GO2");
				}
			}
			if (GetConVarInt(cvarLockHintText) == 1) {
				if (g_iCooldown > 0) {
					PrintHintTextToAll("%t", "TIME_LEST_GO2", g_iCooldown);

					if (g_iCooldown == 70) 
				{
					CPrintToChatAll("%t", "READY2");
        				switch (GetRandomInt(1, 3))
        				{
            					case 1: EmitCountSound("hallowen1", 240);         
            					case 2: EmitCountSound("hallowen2", 240);  
            					case 3: EmitCountSound("hallowen3", 240);  
        				}

				}

					else if (g_iCooldown == 20) {
				CPrintToChatAll("%t", "TIME_OPENED2");
				}
					else if (g_iCooldown == 10) {
                        	EmitCountSound("regresiva", 240); 
				CPrintToChatAll("%t", "WAS_IMPOSTER2");
				}
					}
				}

			if (g_iCooldown == 0) {
                         	EmitCountSound("impostor", 120); 
				}

			if (GetConVarInt(cvarLockHintText) != 1 && g_iCooldown <= GetConVarInt(cvarLockNotify) && g_iCooldown > 0) {
					for (int i = 1; i <= MaxClients; i++) {
						if (IsClientInGame(i) && (GetClientTeam(i) == 2)) PrintCenterText(i, "Path will open in: %i seconds! Please wait.", g_iCooldown);
				}
			}

			g_iCooldown -= 1;
		}

	}
	return Plugin_Continue;
}

// ============================================ PUERTA ABIERTA ===================================================

public Action OnStartDoorFullyOpened(const char[] output, int caller, int activator, float delay) {
	AcceptEntityInput(activator, "Lock");
	SetEntProp(activator, Prop_Data, "m_hasUnlockSequence", 1);
	return Plugin_Continue;
}

stock void ClearVariables() {
	if (g_iRoundCounter == 1) {
		g_iCooldown = GetConVarInt(cvarLockRoundOne);
	} else {
		if (g_iRoundCounter == 2) {
			g_iCooldown = GetConVarInt(cvarLockRoundTwo);
		}
	}
}

// ============================================ MAPAS ===================================================

public bool bFirstMapOfCampaign() {
	char MapName[128];
	GetCurrentMap(MapName, sizeof(MapName));
	if (StrContains(MapName, "c1m1", true) > -1 || StrContains(MapName, "c14m1", true) > -1 || StrContains(MapName, "c2m1", true) > -1 || StrContains(MapName, "c3m1", true) > -1 || StrContains(MapName, "c4m1", true) > -1 || StrContains(MapName, "c5m1", true) > -1 || StrContains(MapName, "c6m1", true) > -1 || StrContains(MapName, "c7m1", true) > -1 || StrContains(MapName, "c8m1", true) > -1 || StrContains(MapName, "c9m1", true) > -1 || StrContains(MapName, "c10m1", true) > -1 || StrContains(MapName, "c11m1", true) > -1 || StrContains(MapName, "c12m1", true) > -1 || StrContains(MapName, "c13m1", true) > -1 || StrContains(MapName, "l4d2_zero01_base", true) > -1 || StrContains(MapName, "l4d2_viennacalling2_1", true) > -1 || StrContains(MapName, "eu01_residential_b16", true) > -1 || StrContains(MapName, "bloodtracks_01", true) > -1 || StrContains(MapName, "l4d2_darkblood01_tanker", true) > -1 || StrContains(MapName, "l4d2_dbd2dc_anna_is_gone", true) > -1 || StrContains(MapName, "cdta_01detour", true) > -1 || StrContains(MapName, "l4d2_ihm01_forest", true) > -1 || StrContains(MapName, "c10m1", true) > -1 || StrContains(MapName, "l4d2_diescraper1_apartment_31", true) > -1 || StrContains(MapName, "l4d2_149_1", true) > -1 || StrContains(MapName, "gr-mapone-7", true) > -1 || StrContains(MapName, "qe_1_cliche", true) > -1 || StrContains(MapName, "l4d2_stadium1_apartment", true) > -1 || StrContains(MapName, "l4d2_stadium5_stadium", true) > -1 || StrContains(MapName, "eu01_residential_b09", true) > -1 || StrContains(MapName, "wth_1", true) > -1 || StrContains(MapName, "2ee_01", true) > -1 || StrContains(MapName, "l4d2_city17_01", true) > -1 || StrContains(MapName, "l4d2_deathaboard01_prison", true) > -1 || StrContains(MapName, "cwm1_intro", true) > -1 || StrContains(MapName, "2ee_01_deadlybeggining", true) > -1 || StrContains(MapName, "l4d2_orange01_first", true) > -1 || StrContains(MapName, "hf01_theforest", true) > -1 || StrContains(MapName, "l4d2_deadcity01_riverside", true) > -1 || StrContains(MapName, "tutorial01", true) > -1 || StrContains(MapName, "tutorial_standards", true) > -1 || StrContains(MapName, "srocchurch", true) > -1 || StrContains(MapName, "l4d2_ravenholmwar_1", true) > -1 || StrContains(MapName, "l4d2_ravenholmwar_4", true) > -1) {
		return true;
	}
	return false;
}

public bool b_StandartMap() {
	char MapName[128];
	GetCurrentMap(MapName, sizeof(MapName));
	if (StrContains(MapName, "c1m1", true) > -1 || StrContains(MapName, "c1m2", true) > -1 || StrContains(MapName, "c1m3", true) > -1 || StrContains(MapName, "c1m4", true) > -1 || StrContains(MapName, "c14m1", true) > -1 || StrContains(MapName, "c2m1", true) > -1 || StrContains(MapName, "c2m2", true) > -1 || StrContains(MapName, "c2m3", true) > -1 || StrContains(MapName, "c2m4", true) > -1 || StrContains(MapName, "c2m5", true) > -1 || StrContains(MapName, "c3m1", true) > -1 || StrContains(MapName, "c3m2", true) > -1 || StrContains(MapName, "c3m3", true) > -1 || StrContains(MapName, "c3m4", true) > -1 || StrContains(MapName, "c4m1", true) > -1 || StrContains(MapName, "c4m2", true) > -1 || StrContains(MapName, "c4m3", true) > -1 || StrContains(MapName, "c4m4", true) > -1 || StrContains(MapName, "c4m5", true) > -1 || StrContains(MapName, "c5m1", true) > -1 || StrContains(MapName, "c5m2", true) > -1 || StrContains(MapName, "c5m3", true) > -1 || StrContains(MapName, "c5m4", true) > -1 || StrContains(MapName, "c5m5", true) > -1 || StrContains(MapName, "c10m1", true) > -1 || StrContains(MapName, "c6m1", true) > -1 || StrContains(MapName, "c6m2", true) > -1 || StrContains(MapName, "c6m3", true) > -1 || StrContains(MapName, "c7m1", true) > -1 || StrContains(MapName, "c7m2", true) > -1 || StrContains(MapName, "c7m3", true) > -1 || StrContains(MapName, "c8m1", true) > -1 || StrContains(MapName, "c8m2", true) > -1 || StrContains(MapName, "c8m3", true) > -1 || StrContains(MapName, "c8m4", true) > -1 || StrContains(MapName, "c8m5", true) > -1 || StrContains(MapName, "c9m1", true) > -1 || StrContains(MapName, "c9m2", true) > -1 || StrContains(MapName, "c10m1", true) > -1 || StrContains(MapName, "c10m2", true) > -1 || StrContains(MapName, "c10m3", true) > -1 || StrContains(MapName, "c10m4", true) > -1 || StrContains(MapName, "c10m5", true) > -1 || StrContains(MapName, "c11m1", true) > -1 || StrContains(MapName, "c11m2", true) > -1 || StrContains(MapName, "c11m3", true) > -1 || StrContains(MapName, "c11m4", true) > -1 || StrContains(MapName, "c11m5", true) > -1 || StrContains(MapName, "c12m1", true) > -1 || StrContains(MapName, "c12m2", true) > -1 || StrContains(MapName, "c12m3", true) > -1 || StrContains(MapName, "c12m4", true) > -1 || StrContains(MapName, "c12m5", true) > -1 || StrContains(MapName, "c13m1", true) > -1 || StrContains(MapName, "c13m2", true) > -1 || StrContains(MapName, "c13m3", true) > -1 || StrContains(MapName, "c13m4", true) > -1) {
		return true;
	}
	return false;
}

public void OnClientDisconnect(int client) {
	isClientLoading[client] = false;
	clientTimeout[client] = 0;
}

void Event_Join_Team(Event event, const char[] name, bool dontBroadcast) {
	int client = GetClientOfUserId(GetEventInt(event, "userid"));
	if (isClientValid(client)) {
		isClientLoading[client] = false;
		clientTimeout[client] = 0;
	}
}


bool isFinishedLoading() {
	for (int i = 1; i <= MaxClients; i++) {

		if (IsClientConnected(i)) {

			if (!IsClientInGame(i) && !IsFakeClient(i)) {
				clientTimeout[i]++;

				if (isClientLoading[i] && clientTimeout[i] == 1) {

					for (int e = 1; e <= MaxClients; e++) {
						if (IsClientInGame(e) && (GetClientTeam(e) == 2) && e != i) PrintCenterText(e, "Waiting for player %N to join the game", i);
					}

					isClientLoading[i] = true;
				} else if (clientTimeout[i] == GetConVarInt(cvarClientTimeOut)) {
					/* Handling clients timing out */
					for (int e = 1; e <= MaxClients; e++) {
						if (IsClientInGame(e) && (GetClientTeam(e) == 2) && e != i) PrintCenterText(e, "Stopping to wait for player %N (assumed timeout)", i);
					}

					isClientLoading[i] = false;
				}

			} else {

				isClientLoading[i] = false;
			}
		} else isClientLoading[i] = false;
	}

	return ! IsAnyClientLoading();
}


bool IsAnyClientLoading() {
	for (int i = 1; i <= MaxClients; i++) {
		if (isClientLoading[i]) {
			return true;
		}
	}

	return false;
}

bool isClientValid(int client) {
	if (client <= 0) {
		return false;
	}
	if (!IsClientConnected(client)) {
		return false;
	}
	if (!IsClientInGame(client)) {
		return false;
	}
	if (IsFakeClient(client)) {
		return false;
	}
	return true;
}

// ============================================ SONIDO CUSTOM ===================================================

public Action EmitCountSound(char[] sample, int volume) {
    char path[128];
    Format(path, 128, "amazing/safelock/%s.mp3", sample);
    int ent = 65;
    while (ent <= 2048) {
        EmitSoundToAll(path, ent, 0, 140, 0, 1.0, 100, -1, NULL_VECTOR, NULL_VECTOR, true, 0.0);
        volume--;
        if (0 >= volume) {
            return view_as<Action>(3);
        }
        ent++;
    }
    return view_as<Action>(3);
}