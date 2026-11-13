#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <colors>

#define JOIN_PLAYER "amazing/amongus.mp3"
#define JOIN_ADMIN "amazing/safelock/impostor.mp3"

int ClientRank[MAXPLAYERS + 1] = {0, ...};
int ClientPoints[MAXPLAYERS + 1] = {0, ...};

native int TYSTATS_GetRank(int iClient);
native int TYSTATS_GetPoints(int iClient);
native bool BaseComm_IsClientGagged(int client);

public Plugin myinfo = {
  name = "[L4D1 & L4D2] Join Announce",
  description = "Join Announce + Country + Tags",
  author = "vℓα∂ιмιr",
  version = "1.0",
  url = "https://steamcommunity.com/profiles/76561199223049092/"
};

public void OnMapStart()
{
	PrecacheSound(JOIN_PLAYER, true);
	AddFileToDownloadsTable("sound/amazing/amongus.mp3");	
	PrecacheSound(JOIN_ADMIN, true);
	AddFileToDownloadsTable("sound/amazing/safelock/impostor.mp3");
}

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max) {
  MarkNativeAsOptional("TYSTATS_GetRank");
  MarkNativeAsOptional("TYSTATS_GetPoints");
  MarkNativeAsOptional("BaseComm_IsClientGagged");
  return APLRes_Success;
}

public void OnPluginStart() {
  LoadTranslations("common.phrases");
  LoadTranslations("l4d_cannounce.phrases");
}

public void OnClientPostAdminCheck(int client) {
  if (!IsValidEntity(client)) return;
  if (IsFakeClient(client)) return;

  CreateTimer(6.0, TimedJoin, client);
}

public Action TimedJoin(Handle timer, any client) {
  if (!client) return Plugin_Stop;
  if (!IsClientInGame(client)) return Plugin_Stop;
  if (IsFakeClient(client)) return Plugin_Stop;

  CreateTimer(GetRandomFloat(5.5, 8.5) * 1.0,JoinAnnounce, client);
  return Plugin_Stop;
}

public Action JoinAnnounce(Handle iTimer, any client) {
	if (!client) return Plugin_Stop;
	if (!IsClientInGame(client)) return Plugin_Stop;
	if (IsFakeClient(client)) return Plugin_Stop;

	if( client != 0 )
	{
		if( !IsFakeClient( client ) )
		{
  			ClientRank[client] = TYSTATS_GetRank(client);
  			ClientPoints[client] = TYSTATS_GetPoints(client);
			AdminId AId = GetUserAdmin(client);
			int iFlags = GetAdminFlags(AId, Access_Effective);
/*
			if (iFlags & ADMFLAG_ROOT) CPrintToChatAll("{green}+ Admin {blue}%N {olive}from {default}✞{green}%s{default}✞ {default}has joined", client) || EmitSoundToAll(JOIN_ADMIN);
			else if (iFlags & ADMFLAG_GENERIC) CPrintToChatAll("{green}+ Mod {blue}%N {olive}from {default}✞{green}%s{default}✞ {default}has joined", client) || EmitSoundToAll(JOIN_PLAYER);
			else if (iFlags & ADMFLAG_RESERVATION) CPrintToChatAll("{green}+ VIP {blue}%N {olive}from {default}✞{green}%s{default}✞ {default}has joined", client) || EmitSoundToAll(JOIN_PLAYER);
			else CPrintToChatAll("{green}+ {olive}Player {blue}%N {green}|{olive}RANK{green}-{olive}%i{green}| {blue}-> {olive}Score:{green} %i", client, ClientRank[client], ClientPoints[client]) || EmitSoundToAll(JOIN_PLAYER);
*/
			if (iFlags & ADMFLAG_ROOT) CPrintToChatAll("{green}+ Admin {blue}%N {default}has joined", client) || EmitSoundToAll(JOIN_ADMIN);
			else if (iFlags & ADMFLAG_GENERIC) CPrintToChatAll("{green}+ Mod {blue}%N {default}has joined", client) || EmitSoundToAll(JOIN_PLAYER);
			else if (iFlags & ADMFLAG_RESERVATION) CPrintToChatAll("{green}+ VIP {blue}%N {default}has joined", client) || EmitSoundToAll(JOIN_PLAYER);
			else CPrintToChatAll("{green}+ {olive}Player {blue}%N {default}has joined {green}|{olive}RANK{green}-{olive}%i{green}| {blue}-> {olive}Score:{green} %i", client, ClientRank[client], ClientPoints[client]) || EmitSoundToAll(JOIN_PLAYER);
		}
	}
	return Plugin_Stop;
}