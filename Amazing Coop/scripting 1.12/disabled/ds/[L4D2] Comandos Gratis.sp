#include <sourcemod>
#include <sdkhooks>
#include <sdktools>

#pragma semicolon 1
#pragma newdecls required
#pragma tabsize 0

public Plugin myinfo =
{
	name = "[L42] Free Comands",
	author = "Asphyia",
	description = "Menu De Comando Gratis",
	version = "1.0",
	url = "NONE"
};

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
	EngineVersion test = GetEngineVersion();
	if( test != Engine_Left4Dead2 )
	{
		strcopy(error, err_max, "Plugin only supports Left 4 Dead 2.");
		return APLRes_SilentFailure;
	}
	return APLRes_Success;
}

public void OnPluginStart()
{
  	LoadTranslations("amazing_free.phrases");
	RegConsoleCmd("sm_achelp", CMD_CommandFree);
}

Action CMD_CommandFree(int client, int args)
{
	AmazingFreeCommands(client);
	return Plugin_Handled;
}

void AmazingFreeCommands(int client)
{
	Panel panel = new Panel();

	char sFreeTitle[64];
	char sFreeCommand[32];
	char sReglasTitle[64];

	FormatEx(sFreeTitle, sizeof(sFreeTitle), "%t", "FREE_TITLE", client);
	panel.DrawItem(sFreeTitle);
	FormatEx(sFreeCommand, sizeof(sFreeCommand), "%t", "FREE");
	panel.DrawItem(sFreeCommand, ITEMDRAW_RAWLINE);
	panel.DrawItem("===========================", ITEMDRAW_RAWLINE);
	FormatEx(sFreeCommand, sizeof(sFreeCommand), "%t", "FREE_1");
	panel.DrawItem(sFreeCommand, ITEMDRAW_RAWLINE);
	FormatEx(sFreeCommand, sizeof(sFreeCommand), "%t", "FREE_2");
	panel.DrawItem(sFreeCommand, ITEMDRAW_RAWLINE);
	FormatEx(sFreeCommand, sizeof(sFreeCommand), "%t", "FREE_3");
	panel.DrawItem(sFreeCommand, ITEMDRAW_RAWLINE);
	FormatEx(sFreeCommand, sizeof(sFreeCommand), "%t", "FREE_4");
	panel.DrawItem(sFreeCommand, ITEMDRAW_RAWLINE);
	FormatEx(sFreeCommand, sizeof(sFreeCommand), "%t", "FREE_5");
	panel.DrawItem(sFreeCommand, ITEMDRAW_RAWLINE);
	FormatEx(sFreeCommand, sizeof(sFreeCommand), "%t", "FREE_6");
	panel.DrawItem(sFreeCommand, ITEMDRAW_RAWLINE);
	FormatEx(sFreeCommand, sizeof(sFreeCommand), "%t", "FREE_7");
	panel.DrawItem(sFreeCommand, ITEMDRAW_RAWLINE);
	panel.DrawItem("===========================", ITEMDRAW_RAWLINE);
	FormatEx(sReglasTitle, sizeof(sReglasTitle), "%t", "FREE_RULES", client);
	panel.DrawItem(sReglasTitle);
	FormatEx(sFreeCommand, sizeof(sFreeCommand), "%t", "RULES_1");
	panel.DrawItem(sFreeCommand, ITEMDRAW_RAWLINE);
	FormatEx(sReglasTitle, sizeof(sReglasTitle), "%t", "CLOSE", client);
	panel.DrawItem(sReglasTitle);
	panel.Send(client, HandleShowTeamsPanelFirst, 15);
}

int HandleShowTeamsPanelFirst(Menu menu, MenuAction action, int client, int param2)
{
	if (action == MenuAction_Select)
	{
		if(param2 == 1)
		{
		}
	}
	return 0;
}