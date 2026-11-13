#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <left4dhooks>

#define PLUGIN_VERSION "1.0"
#define JOCKEY_MODEL "models/infected/jockey.mdl"
#define MAX_STEPS 50

// Pet Main Variables
int g_iPet_Entity[MAXPLAYERS+1];
int g_iPet_MoveType [MAXPLAYERS+1];

// Steps Variables
int g_iSavedStep[MAXPLAYERS+1];
int g_iLoadedStep[MAXPLAYERS+1];
float g_fStepPosArray[MAX_STEPS][MAXPLAYERS+1][3];

// Timers Handles
Handle g_hTimer_WakeUpPet [MAXPLAYERS+1];
Handle g_hTimer_ArrayDelay [MAXPLAYERS+1];
Handle g_hTimer_PetExiting [MAXPLAYERS+1];

/* =============================================================================================================== *
 *												OnPluginStart + OnMapStart										   *
 *================================================================================================================ */

public void OnPluginStart()
{
	RegConsoleCmd("sm_pet", Command_SpawnPet, "Toggle pet in and out");
	
	HookEvent("player_spawn", Event_StatusChanged);
	HookEvent("player_team", Event_StatusChanged);
	HookEvent("player_death", Event_StatusChanged);
	HookEvent("player_disconnect", Event_StatusChanged);
}

public void OnMapStart()
{
	PrecacheModel(JOCKEY_MODEL, true);
}

/* =============================================================================================================== *
 *											Remove Pet When Status Changes										   *
 *================================================================================================================ */

void Event_StatusChanged(Event event, const char[] name, bool dontBroadcast)
{
	int client = GetClientOfUserId(event.GetInt("userid"));
	if (!client || !IsClientInGame(client) || IsFakeClient(client)) return;
	DeletePet(client);
}

/* =============================================================================================================== *
 *												Command To Create Pet Menu										   *
 *================================================================================================================ */

Action Command_SpawnPet(int client, int args)
{
	if(client == 0) PrintToServer("[SM] You can not use this function from console.");
	else if(GetClientTeam(client) != 2 || !IsPlayerAlive(client)) ReplyToCommand(client, "[SM] Only alive survivors can use this command.");
	else if(!IsPetValid(client)) SpawnPet(client, JOCKEY_MODEL);
	else ReturnPet(client);
	return Plugin_Handled;
}

/* =============================================================================================================== *
 *													Spawn The Pet												   *
 *================================================================================================================ */

void SpawnPet(int client, char[] model)
{
	// Create the pet entity
	if(g_hTimer_PetExiting[client] != null)
	{
		PrintToChat(client, "\x04[Pet] \x01Wait a bit, I just left!");
		return;
	}
	
	g_iPet_Entity[client] = CreatePropDynamic(client, model);
	PrintToChat(client, "\x04[Pet] \x01Hey, \x05Jockey {default}is at your service!", client);
	
	// Set pet spawn animation + some settings
	SetPetAnimation(client, "wakeup");
	SetEntProp(g_iPet_Entity[client], Prop_Send, "m_iGlowType", 3);
	SetEntProp(g_iPet_Entity[client], Prop_Send, "m_glowColorOverride", -1 + (-1 * 256) + (-1 * 65536));
	SetEntPropFloat(g_iPet_Entity[client], Prop_Data,"m_flModelScale", 0.6);
	g_hTimer_WakeUpPet[client] = CreateTimer(0.6, Timer_WakeUp, GetClientUserId(client), TIMER_FLAG_NO_MAPCHANGE);
	
	// Set entity index to entity reference
	g_iPet_Entity[client] = EntIndexToEntRef(g_iPet_Entity[client]);
}

Action Timer_WakeUp(Handle timer, int userid)
{
	int client = GetClientOfUserId(userid);
	if (!client || !IsClientInGame(client) || IsFakeClient(client)) return Plugin_Handled;
	
	if (!IsPetValid(client))
	{
		g_hTimer_WakeUpPet[client] = null;
		return Plugin_Handled;
	}
	
	SetPetAnimation(client, "idle");
	g_hTimer_WakeUpPet[client] = null;
	return Plugin_Handled;
}

/* =============================================================================================================== *
 *														OnGameFrame												   *
 *================================================================================================================ */

public void OnGameFrame()
{
	for(int client = 1; client <= MaxClients; client++)
	{
		if (!IsClientInGame(client) || !IsPlayerAlive(client) || IsFakeClient(client) || GetClientTeam(client) != 2) continue;
		if (!g_iPet_Entity[client] || !IsPetValid(client) || g_hTimer_WakeUpPet[client] != null) continue;
		SetTrackingMethod(client);
	}
}

/* =============================================================================================================== *
 *													Make Pet Follows Client										   *
 *================================================================================================================ */

void SetTrackingMethod(int client)
{
	// client views
	float client_pos[3], client_ang[3];
	GetClientAbsOrigin(client, client_pos);
	GetClientAbsAngles(client, client_ang);
	
	// pet views
	float pet_ang[3], pet_pos[3];
	GetEntPropVector(g_iPet_Entity[client], Prop_Data, "m_vecOrigin", pet_pos);
	GetEntPropVector(g_iPet_Entity[client], Prop_Data, "m_angRotation", pet_ang);
	
	// if pet is too close, dont move it then set aniamtion to idle and reset arrays, store pet pos and keep teleporting him to same spot for elevators when it moves up/down
	if (GetVectorDistance(client_pos, pet_pos) <= 80.0)
	{
		float idle_pos[3];
		idle_pos[0] = pet_pos[0];
		idle_pos[1] = pet_pos[1];
		idle_pos[2] = client_pos[2];
		SetPetAnimation(client, "idle");
		if(IsGrounded(client)) SetAbsOrigin(g_iPet_Entity[client], idle_pos);
		ResetSteps(client, client_pos, pet_pos);
		return;
	}
	
	// bring it to owner if its too far
	if (GetVectorDistance(client_pos, pet_pos) > 1024.0)
	{
		float spot[3];
		GetClientAbsOrigin(client, spot);
		spot[0] += GetRandomFloat(-128.0, 128.0);
		spot[1] += GetRandomFloat(-128.0, 128.0);
		SetAbsOrigin(g_iPet_Entity[client], spot);
		return;
	}
	
	// save next step
	SaveNextStep(client, client_pos);
	
	// adjust pet direction to the next step`
	float distX = g_fStepPosArray[g_iLoadedStep[client]][client][0] - pet_pos[0];
	float distY = g_fStepPosArray[g_iLoadedStep[client]][client][1] - pet_pos[1];
	pet_ang[1] = (ArcTangent2(distY, distX) * 180) / 3.14;
	
	// push the pet to the direction of the next step
	float out[3], direction[3];
	GetAngleVectors(pet_ang, direction, NULL_VECTOR, NULL_VECTOR);
	ScaleVector(direction, SetPetSpeed(client, client_pos, pet_pos)); // we adjust pet speed and walking/running animation
	AddVectors(pet_pos, direction, out);
	
	// adjust Z position
	out[2] = g_fStepPosArray[g_iLoadedStep[client]][client][2];
	
	// start pushing to our direction
	SetAbsOrigin(g_iPet_Entity[client], out); // otherwise, we push it
	SetAbsAngles(g_iPet_Entity[client], pet_ang); // angle always facing forward
	
	// load the next step
	LoadNextStep(client, pet_pos);
}

/* =============================================================================================================== *
 *													Save/Load Steps Arrays										   *
 *================================================================================================================ */

void SaveNextStep(int client, float pos[3])
{
	// If delay is not active, and client is grounded we start recording steps
	if(g_hTimer_ArrayDelay[client] == null && IsGrounded(client))
	{
		// Add some delays for next array to allow pet to go to the desired direction
		g_hTimer_ArrayDelay[client] = CreateTimer(0.1, Timer_StepsArrayDelay, GetClientUserId(client), TIMER_FLAG_NO_MAPCHANGE);
		
		// Record client step point
		g_fStepPosArray[g_iSavedStep[client]][client][0] = pos[0];
		g_fStepPosArray[g_iSavedStep[client]][client][1] = pos[1];
		g_fStepPosArray[g_iSavedStep[client]][client][2] = pos[2];
		
		// Register the step array
		if(g_iSavedStep[client] > 0) g_iSavedStep[client]--;
		else g_iSavedStep[client] = MAX_STEPS - 1;
	}
}

void LoadNextStep(int client, float pet_pos[3])
{
	if (GetVectorDistance(pet_pos, g_fStepPosArray[g_iLoadedStep[client]][client]) < 10.0)
	{
		if(g_iLoadedStep[client] > 0) g_iLoadedStep[client]--;
		else g_iLoadedStep[client] = MAX_STEPS - 1;
	}
}

void ResetSteps(int client, float client_pos[3], float pet_pos[3])
{
	g_iSavedStep[client] = MAX_STEPS - 1;
	g_iLoadedStep[client] = MAX_STEPS - 1;
	
	SaveNextStep(client, client_pos);
	LoadNextStep(client, pet_pos);
}

Action Timer_StepsArrayDelay(Handle timer, int userid)
{
	int client = GetClientOfUserId(userid);
	if (!client || !IsClientInGame(client) || IsFakeClient(client)) return Plugin_Handled;
	
	if (!IsPetValid(client))
	{
		g_hTimer_ArrayDelay[client] = null;
		return Plugin_Handled;
	}
	g_hTimer_ArrayDelay[client] = null;
	return Plugin_Handled;
}

/* =============================================================================================================== *
 *														Pets Actions	   										   *
 *================================================================================================================ */

int CreatePropDynamic(int client, char[] model)
{
	int entity = CreateEntityByName("prop_dynamic_override");
	DispatchKeyValue(entity, "model", model);
	
	// Adjust pet spawn position
	float vecView[3], vecFwd[3], vecPos[3];
	GetClientEyePosition(client, vecView);
	GetClientAbsOrigin(client, vecPos);
	GetClientEyeAngles(client, vecView);
	GetAngleVectors(vecView, vecFwd, NULL_VECTOR, NULL_VECTOR);
	vecPos[0] += vecFwd[0] * 50.0;
	vecPos[1] += vecFwd[1] * 50.0;
	
	// Spawn the entity
	DispatchKeyValueVector(entity, "origin", vecPos);
	DispatchSpawn(entity);
	SetEntPropFloat(entity, Prop_Data, "m_flPoseParameter", 1.0, 4);
	
	// Empty the steps data
	g_iSavedStep[client] = MAX_STEPS - 1;
	g_iLoadedStep[client] = MAX_STEPS - 1;
	
	// Save/Load pos
	float client_pos[3], pet_pos[3];
	GetClientAbsOrigin(client, client_pos);
	GetEntPropVector(g_iPet_Entity[client], Prop_Data, "m_vecOrigin", pet_pos);
	SaveNextStep(client, client_pos);
	LoadNextStep(client, pet_pos);
	return entity;
}

void ReturnPet(int client)
{
	if(IsPetValid(client))
	{
		PrintToChat(client, "\x04[Pet] \x03Farewell!");
		SetPetAnimation(client, "sleep");
		g_hTimer_PetExiting[client] = CreateTimer(0.6, Timer_ReturnMyPet, GetClientUserId(client), TIMER_FLAG_NO_MAPCHANGE);
	}
}

Action Timer_ReturnMyPet(Handle timer, int userid)
{
	int client = GetClientOfUserId(userid);
	if (!client || !IsClientInGame(client) || IsFakeClient(client)) return Plugin_Handled;
	
	DeletePet(client);
	g_hTimer_PetExiting[client] = null;
	return Plugin_Handled;
}

void DeletePet(int client)
{
	if(g_iPet_Entity[client] && EntRefToEntIndex(g_iPet_Entity[client]) != INVALID_ENT_REFERENCE)
		AcceptEntityInput(g_iPet_Entity[client], "Kill");
		
	delete g_hTimer_WakeUpPet[client];
	g_iPet_Entity[client] = 0;
}

bool IsPetValid(int client)
{
	return g_iPet_Entity[client] && EntRefToEntIndex(g_iPet_Entity[client]) != INVALID_ENT_REFERENCE && g_hTimer_PetExiting[client] == null;
}

void SetPetAnimation(int client, char [] anim)
{
	if(StrEqual(anim, "idle") && g_iPet_MoveType[client] != 1)
	{
		SetEntityAnimation(g_iPet_Entity[client], "Standing_Idle");
		g_iPet_MoveType[client] = 1;
	}
	else if(StrEqual(anim, "walk") && g_iPet_MoveType[client] != 2)
	{
		SetEntityAnimation(g_iPet_Entity[client], "Walk");
		g_iPet_MoveType[client] = 2;
	}
	else if(StrEqual(anim, "run") && g_iPet_MoveType[client] != 3)
	{
		SetEntityAnimation(g_iPet_Entity[client], "Run");
		g_iPet_MoveType[client] = 3;
	}
	else if(StrEqual(anim, "wakeup") && g_iPet_MoveType[client] != 4)
	{
		SetEntityAnimation(g_iPet_Entity[client], "Jump");
		g_iPet_MoveType[client] = 4;
	}
	else if(StrEqual(anim, "sleep") && g_iPet_MoveType[client] != 5)
	{
		SetEntityAnimation(g_iPet_Entity[client], "Jump");
		g_iPet_MoveType[client] = 5;
	}
}

void SetEntityAnimation(int entity, char [] anim)
{
    SetVariantString(anim);
    AcceptEntityInput(entity, "SetAnimation");
}

float SetPetSpeed(int client, float client_pos[3], float pet_pos[3])
{
	float fSpeed;
	if(GetVectorDistance(client_pos, pet_pos) < 300.0)
	{
		if(GetVectorDistance(client_pos, pet_pos) < 200.0) fSpeed = 0.7; // set slowest speed
		else fSpeed = 1.0; // set normal speed
		SetPetAnimation(client, "walk");
	}
	else
	{
		if(GetVectorDistance(client_pos, pet_pos) < 400.0) fSpeed = 2.0; // set middle speed
		else if(GetVectorDistance(client_pos, pet_pos) >= 400.0) fSpeed = 3.5; // set highest speed
		SetPetAnimation(client, "run");
	}
	return fSpeed;
}

bool IsGrounded(int client)
{
	return (GetEntProp(client, Prop_Data, "m_fFlags") & FL_ONGROUND) > 0;
}