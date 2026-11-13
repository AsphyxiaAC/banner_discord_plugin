#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <colors>

int ClientRank[MAXPLAYERS + 1] = {0, ...};

native int TYSTATS_GetRank(int iClient);
native bool BaseComm_IsClientGagged(int client);

public Plugin myinfo = {
  name = "[L4D1 & L4D2] Chat ( Rank / Admins )",
  author = "vℓα∂ιмιr",
  description = "Chat con tag de rank owner / admins / vips",
  version = "1.0",
  url = "https://steamcommunity.com/profiles/76561199223049092/"
};

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max) {
  MarkNativeAsOptional("TYSTATS_GetRank");
  MarkNativeAsOptional("BaseComm_IsClientGagged");
  return APLRes_Success;
}

public void OnPluginStart() {
  AddCommandListener(OnPlayerChatCheck, "say"); // Chat libre
  AddCommandListener(OnPlayerChatCheck, "say_team"); // Chat de Equipo
}

public void OnPluginEnd() {
  RemoveCommandListener(OnPlayerChatCheck, "say");
  RemoveCommandListener(OnPlayerChatCheck, "say_team");
}

public Action OnPlayerChatCheck(int client, const char[] command, int args) {
  if (client == 0 || args == 0) return Plugin_Continue;
  if (!IsClientInGame(client)) return Plugin_Handled;

  char sChatText[384];
  GetCmdArgString(sChatText, sizeof(sChatText));
  StripQuotes(sChatText);

  if (sChatText[0] == '/') return Plugin_Handled;
  if (BaseComm_IsClientGagged(client)) return Plugin_Handled;

  AdminId ClientAdminId = GetUserAdmin(client);
  int flags = GetAdminFlags(ClientAdminId, Access_Effective);

  ClientRank[client] = TYSTATS_GetRank(client);

  if (client && IsClientInGame(client)) {
    if (ClientRank[client] > 10 && ClientRank[client] < 51) { // Tag para ranks mayores de 10 y menores de 51

      if (flags & ADMFLAG_CUSTOM2) { // Tag para CHUEIP
        CPrintToChatAll("{green}[{olive}RANK-%i{green}] {blue}%N: {default}%s", ClientRank[client], client, sChatText);
        return Plugin_Handled;
      }
      else if (flags & ADMFLAG_ROOT) { // Tag para dueños
        CPrintToChatAll("{red}[El ☠ Jefe] {olive}%N: {green}%s", client, sChatText);
        return Plugin_Handled;
      }
      else if (flags & ADMFLAG_GENERIC) { // Tag para mods
      //else if ((flags & ADMFLAG_GENERIC) || (flags & ADMFLAG_RESERVATION) || (flags & ADMFLAG_SLAY) || (flags & ADMFLAG_CHANGEMAP) || (flags & ADMFLAG_BAN) || (flags & ADMFLAG_CHAT)) { // Tag para mods
        CPrintToChatAll("{green}|{olive}Aᴅᴍɪɴ㋡{green}| {blue}%N: {olive}%s", client, sChatText);
        return Plugin_Handled;
      }
      else if (flags & ADMFLAG_RESERVATION) { // Tag para vips
        CPrintToChatAll("{olive}[ツᴠɪᴘ​​​​​] {blue}%N: {default}%s", client, sChatText);
        return Plugin_Handled;
      }
      else { // Tag para jugadores comunes
        CPrintToChatAll("{green}[{olive}RANK-%i{green}] {blue}%N: {default}%s", ClientRank[client], client, sChatText);
        return Plugin_Handled;
      }
    }
    else if (ClientRank[client] > 0 && ClientRank[client] < 11) { // Tag para ranks mayores de 0 y menores de 11
      if (flags & ADMFLAG_CUSTOM2) { // Tag para chueip
        CPrintToChatAll("{green}[{lightgreen}TOP-%i{green}] {olive}%N{default}: %s", ClientRank[client], client, sChatText);
        return Plugin_Handled;
      }
      else if (flags & ADMFLAG_ROOT) { // Tag para dueños
        CPrintToChatAll("{red}[El ☠ Jefe] {olive}%N: {green}%s", client, sChatText);
        return Plugin_Handled;
      }
      else if (flags & ADMFLAG_GENERIC) { // Tag para mods
      //else if ((flags & ADMFLAG_GENERIC) || (flags & ADMFLAG_RESERVATION) || (flags & ADMFLAG_SLAY) || (flags & ADMFLAG_CHANGEMAP) || (flags & ADMFLAG_BAN) || (flags & ADMFLAG_CHAT)) { // Tag para mods
        CPrintToChatAll("{green}|{olive}Aᴅᴍɪɴ㋡{green}| {blue}%N: {olive}%s", client, sChatText);
        return Plugin_Handled;
      }
      else if (flags & ADMFLAG_RESERVATION) { // Tag para vips
        CPrintToChatAll("{olive}[ツᴠɪᴘ​​​​​] {blue}%N: {default}%s", client, sChatText);
        return Plugin_Handled;
      }
      else { // Tag para jugadores comunes
        CPrintToChatAll("{green}[{lightgreen}TOP-%i{green}] {olive}%N{default}: %s", ClientRank[client], client, sChatText);
        return Plugin_Handled;
      }
    }
    else if (ClientRank[client] > 50) { // Tag para ranks mayores de 50
      if (flags & ADMFLAG_CUSTOM2) { // Tag para chueip
        CPrintToChatAll("{green}#{olive}%i {blue}%N{default}: %s", ClientRank[client], client, sChatText);
        return Plugin_Handled;
      }
      else if (flags & ADMFLAG_ROOT) { // Tag para dueños
        CPrintToChatAll("{red}[El ☠ Jefe] {olive}%N: {green}%s", client, sChatText);
        return Plugin_Handled;
      }
      else if (flags & ADMFLAG_GENERIC) { // Tag para mods
      //else if ((flags & ADMFLAG_GENERIC) || (flags & ADMFLAG_RESERVATION) || (flags & ADMFLAG_SLAY) || (flags & ADMFLAG_CHANGEMAP) || (flags & ADMFLAG_BAN) || (flags & ADMFLAG_CHAT)) { // Tag para mods
        CPrintToChatAll("{green}|{olive}Aᴅᴍɪɴ㋡{green}| {blue}%N: {olive}%s", client, sChatText);
        return Plugin_Handled;
      }
      else if (flags & ADMFLAG_RESERVATION) { // Tag para vips
        CPrintToChatAll("{olive}[ツᴠɪᴘ​​​​​] {blue}%N: {default}%s", client, sChatText);
        return Plugin_Handled;
      }
      else if (flags & ADMFLAG_CUSTOM2) { // Tag para chueip
        CPrintToChatAll("{green}#{olive}%i {blue}%N{default}: %s", ClientRank[client], client, sChatText);
        return Plugin_Handled;
      }
      else { // Tag para jugadores comunes
        if (GetClientTeam(client) == 1) CPrintToChatAll("{green}#{olive}%i {blue}%N{default}: %s", ClientRank[client], client, sChatText); // Chat Spectator
        else if (GetClientTeam(client) == 2) CPrintToChatAll("{green}#{olive}%i {blue}%N{default}: %s", ClientRank[client], client, sChatText); // Chat Survivor
        else if (GetClientTeam(client) == 3) CPrintToChatAll("{green}#{olive}%i {red}%N{default}: %s", ClientRank[client], client, sChatText); // Chat Infected
        return Plugin_Handled;
      }
    }
  }
  return Plugin_Continue;
}