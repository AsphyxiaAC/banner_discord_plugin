#include <sdkhooks>
#include <sourcemod>
#include <sdktools>

ConVar cTimeout;	int iTimeout;
ConVar cName;		bool bName;
ConVar cIcon;		char sIcon[32];
ConVar cColor;		char sColor[32];
ConVar cFlags;		int iFlags;

public void OnPluginStart() {

	cTimeout =	CreateConVar("instructor_timeout", "4",			"time(seconds) to disappear instructor hint, int valuve", FCVAR_NOTIFY);
	cName =		CreateConVar("instructor_name", "1",				"hint name prefix", FCVAR_NOTIFY);
	cIcon =		CreateConVar("instructor_icon", "icon_skull",		"instructor hint icon, more see ./pak01_dir.vpk/scripts/mod_textures.txt", FCVAR_NOTIFY);
	cColor =	CreateConVar("instructor_color", "255,0,255",	"instructor hint color, RBG format", FCVAR_NOTIFY);
	cFlags =	CreateConVar("instructor_flags", "256",				"instructor flags, 1,2,4=pulse 8,16,32=alpha animating 64,128=shake 256=static.\nadd numbers together you want", FCVAR_NOTIFY);

	ApplyCvars();

    	HookEvent("player_death", Player_Death, EventHookMode_Post);

//	RegConsoleCmd("say", CommandSay);
//	RegConsoleCmd("say_team", CommandSay);
}

void ApplyCvars() {

	iTimeout = cTimeout.IntValue;
	bName = cName.BoolValue;
	cIcon.GetString(sIcon, sizeof(sIcon));

	if (!sIcon[0])
		sIcon = "icon_skull";

	cColor.GetString(sColor, sizeof(sColor));

	iFlags = cFlags.IntValue;
}


public void Player_Death(Event event, const char[] name, bool dontBroadcast)
{
   int client = GetClientOfUserId(event.GetInt("userid")); 
 
   if (IsValidClient(client))
 
   CommandDeath(client);  
}

Action CommandDeath(int client)
{
	static char text[256];

	if (GetClientTeam(client) != 3)

	GetCmdArgString(text, sizeof(text));
	StripQuotes(text);
	TrimString(text);

	if (text[0] == '/' || text[0] == '!')
		return Plugin_Continue;

	if (bName)
		//Format(text, sizeof(text), "%N: %s", client, text);
		Format(text, sizeof(text), "Killed %N", client);

    char clienttargetname[64];
    GetEntPropString(client, Prop_Data, "m_iName", clienttargetname, sizeof(clienttargetname));

    char hintTarget[18];
    Format(hintTarget, sizeof(hintTarget), "l4d2g", client);


    // Creates a new entity every call because when we use the same entity
    // if another instructor hint appears, the entity stops to display.
    int entity = CreateEntityByName("env_instructor_hint");
    DispatchKeyValue(client, "targetname", "l4d2");
    DispatchKeyValue(entity, "hint_target", hintTarget);
    DispatchKeyValue(entity, "targetname", "l4d2_sdas");
    DispatchKeyValue(entity, "hint_caption", text);
    DispatchKeyValue(entity, "hint_icon_onscreen", "icon_skull");
    DispatchKeyValue(entity, "hint_color", "200 100 200");
    DispatchKeyValue(entity, "hint_static", "1");
    DispatchKeyValue(entity, "hint_timeout", "4");

    DispatchSpawn(entity);
    AcceptEntityInput(entity, "ShowHint", client);

    SetVariantString("OnUser1 !self:Kill::1:-1");
    AcceptEntityInput(entity, "AddOutput");
    AcceptEntityInput(entity, "FireUser1");

    DispatchKeyValue(client, "targetname", clienttargetname); // Rollback the client targetname

    return Plugin_Continue;
}

/*
Action CommandDeath(int client) {

	static char text[256];

	if (GetClientTeam(client) != 3)

	GetCmdArgString(text, sizeof(text));
	StripQuotes(text);
	TrimString(text);

	if (text[0] == '/' || text[0] == '!')
		return Plugin_Continue;

	if (bName)
		//Format(text, sizeof(text), "%N: %s", client, text);
		Format(text, sizeof(text), "Killed %N", client);
	Event event = CreateEvent("instructor_server_hint_create", true);

	if (event) {

		event.SetString("hint_name", "lol");

		event.SetInt("hint_target", client);
		event.SetString("hint_caption", text);

		if (sColor[0])
			event.SetString("hint_color", sColor);

		event.SetString("hint_icon_onscreen", sIcon);
		event.SetString("hint_icon_offscreen", sIcon);

		event.SetInt("hint_timeout", iTimeout);
		event.SetBool("hint_allow_nodraw_target", true);
		//event.SetBool("hint_nooffscreen", false);
		//event.SetBool("hint_forcecaption", true);
		event.SetBool("hint_local_player_only", true);
		event.SetInt("hint_flags", iFlags);

		event.Fire();
	}
	return Plugin_Continue;
}
*/
bool IsValidClient(int client) {
  if (client > 0 && client <= MaxClients && IsClientInGame(client)) return true;
  return false;
}