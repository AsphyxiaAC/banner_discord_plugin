#include <sourcemod>
#include <sdktools>

#define PLUGIN_VERSION "1.4.1"
#define CVAR_FLAGS 				FCVAR_NOTIFY
new Handle:CommandSpectate 		= INVALID_HANDLE;
#define SONIDO_AFK	"amazing/afk.mp3"

public Plugin:myinfo = 
{
	name = "[L4D 1&2] NeedToHave",
	author = "Danny",
	description = "Chat Commands, Spectate, Join and Kill",
	version = PLUGIN_VERSION,
	url = "http://forums.alliedmods.net/showthread.php?t=128588"
}

public OnPluginStart()
{
	decl String:game[12];
	GetGameFolderName(game, sizeof(game));
	if (StrContains(game, "left4dead") == -1) SetFailState("NeedToHave will only work with Left 4 Dead 1 or 2!");
	
	CreateConVar("l4d_nth_version", PLUGIN_VERSION, "Plugin Version", CVAR_FLAGS|FCVAR_DONTRECORD);

	CommandSpectate 	=	CreateConVar("l4d_nth_spectate",		"1", 		"Enables or disables spectate", 								CVAR_FLAGS, true, 0.0, true, 1.0);

	RegConsoleCmd("sm_afk", Spectate);
	
	AutoExecConfig(true, "anuncios_chat");
}

public void OnMapStart()
{
	PrecacheSound(SOINIDO_AFK, true);
	AddFileToDownloadsTable("sound/amazing/afk.mp3");	
}

/*======================== PLAYER COMMANDS =========================*/
public Action:Spectate(client, args)
{
	if(GetConVarInt(CommandSpectate))
	EmitSoundToClient(client, SONIDO_AFK);
	{
		ChangeClientTeam(client, 1);
	}
	return Plugin_Handled;
}