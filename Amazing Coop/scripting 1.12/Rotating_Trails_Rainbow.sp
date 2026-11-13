#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <sdkhooks>
#include <clientprefs>

#define PLUGIN_VERSION "3.1"
#define SPRITE "materials/sprites/laserbeam.vmt"

// =============================================
// Variables globales
// =============================================
int BazookaEnt[MAXPLAYERS + 1];
int BazookaEnt2[MAXPLAYERS + 1];
int BazookaEnt3[MAXPLAYERS + 1];
int TrailType[MAXPLAYERS + 1];
float RainbowHue[MAXPLAYERS + 1];
int iCurrentPage[MAXPLAYERS + 1];
Handle CookieRotateTrailVip;
// ============================
// 🔧 CONVARS (CONFIGURABLES)
// ============================
ConVar gC_Speed;
ConVar gC_Radius1;
ConVar gC_Radius2;
ConVar gC_Radius3;
ConVar gC_Height1;
ConVar gC_Height2;
ConVar gC_Height3;
ConVar gC_Offset1;
ConVar gC_Offset2;
ConVar gC_Offset3;
ConVar gC_RainbowSpeed;

// =============================================
// Info del plugin
// =============================================
public Plugin myinfo =
{
    name        = "[L4D1 & L4D2] Rotating Trails (Smooth)",
    author      = "Asphyxia",
    description = "Rotating sprite trails that orbit smoothly around survivors (frame-based rotation).",
    version     = PLUGIN_VERSION,
    url         = "amazing_coop.com"
};

// =============================================
// Carga del plugin
// =============================================
public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
    EngineVersion engine = GetEngineVersion();
    if (engine != Engine_Left4Dead && engine != Engine_Left4Dead2)
    {
        strcopy(error, err_max, "This plugin only runs in Left 4 Dead 1/2");
        return APLRes_SilentFailure;
    }
    return APLRes_Success;
}

public void OnPluginStart()
{
    CookieRotateTrailVip = RegClientCookie("l4d2_rotating_trails", "Rotating Trails Style", CookieAccess_Protected);

    // ===== CVARs configurables =====
    gC_Speed   = CreateConVar("l4d2_trails_speed", "3.0", "Velocidad angular de rotación (grados por frame)", FCVAR_NOTIFY, true, 1.0, true, 50.0);
    gC_RainbowSpeed = CreateConVar("l4d2_trails_rainbow_speed", "1.0", "Velocidad del cambio de color Rainbow", FCVAR_NOTIFY, true, 0.1, true, 50.0);

    gC_Radius1 = CreateConVar("l4d2_trails_radius1", "35.0", "Radio del primer anillo (puede ser negativo para rotación opuesta)", FCVAR_NOTIFY);
    gC_Radius2 = CreateConVar("l4d2_trails_radius2", "35.0", "Radio del segundo anillo (puede ser negativo para rotación opuesta)", FCVAR_NOTIFY);
    gC_Radius3 = CreateConVar("l4d2_trails_radius3", "35.0", "Radio del tercer anillo (puede ser negativo para rotación opuesta)", FCVAR_NOTIFY);

    gC_Height1 = CreateConVar("l4d2_trails_height1", "50.0", "Altura del primer anillo (superior)", FCVAR_NOTIFY);
    gC_Height2 = CreateConVar("l4d2_trails_height2", "40.0", "Altura del segundo anillo (medio)", FCVAR_NOTIFY);
    gC_Height3 = CreateConVar("l4d2_trails_height3", "30.0", "Altura del tercer anillo (inferior)", FCVAR_NOTIFY);

    gC_Offset1 = CreateConVar("l4d2_trails_offset1", "0.0",   "Desfase angular inicial del primer anillo (superior)", FCVAR_NOTIFY);
    gC_Offset2 = CreateConVar("l4d2_trails_offset2", "120.0", "Desfase angular inicial del segundo anillo (medio)", FCVAR_NOTIFY);
    gC_Offset3 = CreateConVar("l4d2_trails_offset3", "240.0", "Desfase angular inicial del tercer anillo (inferior)", FCVAR_NOTIFY);

    RegConsoleCmd("sm_rotate", SetRotatingTrails, "Open Rotating Trails menu");
    //AutoExecConfig(true, "l4d2_rotating_trails");

    HookEvent("player_spawn", Event_Player_Spawn);
    HookEvent("player_death", Event_Player_Death);
    HookEvent("player_team", Event_PlayerTeam);
}

public void OnMapStart()
{
    PrecacheModel(SPRITE, true);
}

// =============================================
// Eventos
// =============================================
public Action Event_Player_Spawn(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (IsFakeClient(client)) return Plugin_Continue;
    if (GetClientTeam(client) == 2 && IsPlayerAlive(client))
        ReadCookies(client);
    return Plugin_Continue;
}

public Action Event_PlayerTeam(Handle event, char[] event_name, bool dontBroadcast)
{
    int client = GetClientOfUserId(GetEventInt(event, "userid"));
    int team = GetEventInt(event, "team");
    if (IsFakeClient(client)) return Plugin_Continue;

    switch (team)
    {
        case 1: DeleteTrails(client);
        case 2:
        {
            if (IsPlayerAlive(client))
                ReadCookies(client);
        }
    }
    return Plugin_Continue;
}

public Action Event_Player_Death(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (IsValidClient(client))
        DeleteTrails(client);
    return Plugin_Continue;
}

// =============================================
// Helpers
// =============================================
bool IsValidClient(int client)
{
    return (client > 0 && client <= MaxClients && IsClientInGame(client));
}

// =============================================
// Cookies
// =============================================
public void OnClientPostAdminCheck(int client)
{
    if (AreClientCookiesCached(client))
        ReadCookies(client);
}

public void ReadCookies(int client)
{
    if (!IsValidClient(client)) return;

    char str[4];
    GetClientCookie(client, CookieRotateTrailVip, str, sizeof(str));
    if (strcmp(str, "") != 0)
        RotateAmazing(client, StringToInt(str));
}

public void SetCookie(int client, Handle hCookie, int n)
{
    char strCookie[4];
    IntToString(n, strCookie, sizeof(strCookie));
    SetClientCookie(client, hCookie, strCookie);
}

// =============================================
// Menú
// =============================================
public Action SetRotatingTrails(int client, int args)
{
    if (!client || !IsClientInGame(client)) return Plugin_Handled;
    if (GetClientTeam(client) != 2 || !IsPlayerAlive(client)) return Plugin_Handled;

    Handle hMenu = CreateMenu(RotatingMenuHandler);
    SetMenuTitle(hMenu, "☼ Rotating Trails Menu ☼\n|Amazing Coop|");

    AddMenuItem(hMenu, "0", "• Disable", TrailType[client] == 0 ? ITEMDRAW_DISABLED : ITEMDRAW_DEFAULT);
    AddMenuItem(hMenu, "1", "Red", TrailType[client] == 1 ? ITEMDRAW_DISABLED : ITEMDRAW_DEFAULT);
    AddMenuItem(hMenu, "2", "Green", TrailType[client] == 2 ? ITEMDRAW_DISABLED : ITEMDRAW_DEFAULT);
    AddMenuItem(hMenu, "3", "Blue", TrailType[client] == 3 ? ITEMDRAW_DISABLED : ITEMDRAW_DEFAULT);
    AddMenuItem(hMenu, "4", "Cyan", TrailType[client] == 4 ? ITEMDRAW_DISABLED : ITEMDRAW_DEFAULT);
    AddMenuItem(hMenu, "5", "Orange", TrailType[client] == 5 ? ITEMDRAW_DISABLED : ITEMDRAW_DEFAULT);
    AddMenuItem(hMenu, "6", "Hot Pink", TrailType[client] == 6 ? ITEMDRAW_DISABLED : ITEMDRAW_DEFAULT);
    AddMenuItem(hMenu, "7", "Yellow", TrailType[client] == 7 ? ITEMDRAW_DISABLED : ITEMDRAW_DEFAULT);
    AddMenuItem(hMenu, "8", "White", TrailType[client] == 8 ? ITEMDRAW_DISABLED : ITEMDRAW_DEFAULT);
    AddMenuItem(hMenu, "9", "Rainbow", TrailType[client] == 9 ? ITEMDRAW_DISABLED : ITEMDRAW_DEFAULT);

    SetMenuExitButton(hMenu, true);
    DisplayMenuAtItem(hMenu, client, iCurrentPage[client], 15);
    return Plugin_Continue;
}

public int RotatingMenuHandler(Handle hMenu, MenuAction action, int client, int item)
{
    switch (action)
    {
        case MenuAction_Select:
        {
            RotateAmazing(client, item);
            SetCookie(client, CookieRotateTrailVip, item);
            iCurrentPage[client] = GetMenuSelectionPosition();
            SetRotatingTrails(client, 0);
        }
        case MenuAction_Cancel:
            iCurrentPage[client] = 0;
        case MenuAction_End:
            CloseHandle(hMenu);
    }
    return 0;
}

// =============================================
// Crear trails
// =============================================
void RotateAmazing(int client, int id)
{
    TrailType[client] = id;
    DeleteTrails(client);
    if (id == 0) return;

    char color[32];
    switch (id)
    {
        case 1: strcopy(color, sizeof(color), "255 0 0");
        case 2: strcopy(color, sizeof(color), "0 255 0");
        case 3: strcopy(color, sizeof(color), "0 0 255");
        case 4: strcopy(color, sizeof(color), "0 255 255");
        case 5: strcopy(color, sizeof(color), "255 165 0");
        case 6: strcopy(color, sizeof(color), "255 105 180");
        case 7: strcopy(color, sizeof(color), "255 255 0");
        case 8: strcopy(color, sizeof(color), "255 255 255");

        case 9:
        {
            strcopy(color, sizeof(color), "255 0 0");
            RainbowHue[client] = 0.0;
        }

        default: strcopy(color, sizeof(color), "255 255 255");
    }

    for (int i = 0; i < 3; i++)
    {
        int entTrail = CreateEntityByName("env_spritetrail");
        if (entTrail == -1)
            continue;

        DispatchKeyValue(entTrail, "spritename", SPRITE);
        DispatchKeyValue(entTrail, "lifetime", "0.9");
        DispatchKeyValue(entTrail, "startwidth", "2.0");
        DispatchKeyValue(entTrail, "endwidth", "2.0");
        DispatchKeyValue(entTrail, "rendermode", "5");
        DispatchKeyValue(entTrail, "rendercolor", color);
        DispatchKeyValue(entTrail, "renderamt", "255");
        DispatchSpawn(entTrail);
        ActivateEntity(entTrail);

        if (i == 0) BazookaEnt[client] = entTrail;
        else if (i == 1) BazookaEnt2[client] = entTrail;
        else BazookaEnt3[client] = entTrail;
    }
}

// =============================================
// Eliminar trails
// =============================================
void DeleteTrails(int client)
{
    int ents[3];
    ents[0] = BazookaEnt[client];
    ents[1] = BazookaEnt2[client];
    ents[2] = BazookaEnt3[client];

    for (int i = 0; i < 3; i++)
    {
        int ent = ents[i];
        if (ent > 0 && IsValidEntity(ent))
        {
            AcceptEntityInput(ent, "ClearParent");
            AcceptEntityInput(ent, "Kill");
        }
    }

    BazookaEnt[client] = 0;
    BazookaEnt2[client] = 0;
    BazookaEnt3[client] = 0;
}

// =============================================
// Movimiento ultra fluido (por frame)
// =============================================
public void OnGameFrame()
{
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsClientInGame(client) || !IsPlayerAlive(client))
            continue;
        if (TrailType[client] <= 0)
            continue;

        RotateFrame(client);
    }
}

void RotateFrame(int client)
{
    static float angle[MAXPLAYERS + 1];
    angle[client] += gC_Speed.FloatValue; // velocidad angular

    if (angle[client] >= 360.0)
        angle[client] = 0.0;

    float origin[3];
    GetClientAbsOrigin(client, origin);

    // 🔧 Declarar primero y luego asignar
    float offset[3];
    offset[0] = gC_Offset1.FloatValue;
    offset[1] = gC_Offset2.FloatValue;
    offset[2] = gC_Offset3.FloatValue;

    float radius[3];
    radius[0] = gC_Radius1.FloatValue;
    radius[1] = gC_Radius2.FloatValue;
    radius[2] = gC_Radius3.FloatValue;

    float height[3];
    height[0] = gC_Height1.FloatValue;
    height[1] = gC_Height2.FloatValue;
    height[2] = gC_Height3.FloatValue;

    int trails[3];
    trails[0] = BazookaEnt[client];
    trails[1] = BazookaEnt2[client];
    trails[2] = BazookaEnt3[client];

    // Rainbow: velocidad configurable mediante CVAR
    if (TrailType[client] == 9)
    {
        RainbowHue[client] += gC_RainbowSpeed.FloatValue;

        if (RainbowHue[client] >= 360.0)
            RainbowHue[client] = 0.0;
    }

    for (int i = 0; i < 3; i++)
    {
        int ent = trails[i];

        if (!IsValidEntity(ent))
            continue;

        float radians = DegToRad(angle[client] + offset[i]);

        float pos[3];
        pos[0] = origin[0] + radius[i] * Cosine(radians);
        pos[1] = origin[1] + radius[i] * Sine(radians);
        pos[2] = origin[2] + height[i];

        TeleportEntity(ent, pos, NULL_VECTOR, NULL_VECTOR);

        // Rainbow: cada anillo tiene un patrón de color diferente
        if (TrailType[client] == 9)
        {
            int r, g, b;

            float ringHue = RainbowHue[client] + (i * 120.0);

            if (ringHue >= 360.0)
                ringHue -= 360.0;

            GetRainbowRGB(ringHue, r, g, b);

            SetEntityRenderColor(ent, r, g, b, 255);
        }
    }
}

void GetRainbowRGB(float hue, int &r, int &g, int &b)
{
    if (hue < 60.0)
    {
        r = 255;
        g = RoundToNearest(hue * 4.25);
        b = 0;
    }
    else if (hue < 120.0)
    {
        r = RoundToNearest(255.0 - ((hue - 60.0) * 4.25));
        g = 255;
        b = 0;
    }
    else if (hue < 180.0)
    {
        r = 0;
        g = 255;
        b = RoundToNearest((hue - 120.0) * 4.25);
    }
    else if (hue < 240.0)
    {
        r = 0;
        g = RoundToNearest(255.0 - ((hue - 180.0) * 4.25));
        b = 255;
    }
    else if (hue < 300.0)
    {
        r = RoundToNearest((hue - 240.0) * 4.25);
        g = 0;
        b = 255;
    }
    else
    {
        r = 255;
        g = 0;
        b = RoundToNearest(255.0 - ((hue - 300.0) * 4.25));
    }
}
