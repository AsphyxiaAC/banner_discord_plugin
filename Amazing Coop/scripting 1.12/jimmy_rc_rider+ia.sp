#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <sdkhooks>

#define JRC_VERSION "1.0-SM"
#define JRC_MAX_CARS 7
#define JRC_EF_NODRAW 32

#define IN_ATTACK   (1 << 0)
#define IN_JUMP     (1 << 1)
#define IN_DUCK     (1 << 2)
#define IN_FORWARD  (1 << 3)
#define IN_BACK     (1 << 4)
#define IN_USE      (1 << 5)
#define IN_MOVELEFT (1 << 9)
#define IN_MOVERIGHT (1 << 10)
#define IN_ATTACK2  (1 << 11)
#define IN_RELOAD  (1 << 13)
#define IN_SPEED   (1 << 17)

ConVar g_cvEnabled;
ConVar g_cvScale;
ConVar g_cvParentRider;

char g_CarNames[JRC_MAX_CARS][48] =
{
    "Stock Car Jimmy",
    "Camioneta blindada",
    "Obus M119",
    "Tractor",
    "Carroza del desfile",
    "Montacargas",
    "Camioneta"
};

char g_CarModels[JRC_MAX_CARS][2][PLATFORM_MAX_PATH] =
{
    {"models/props_vehicles/racecar.mdl", ""},
    {"models/props_vehicles/deliveryvan_armored.mdl", "models/props_vehicles/deliveryvan_armored_glass.mdl"},
    {"models/props_vehicles/m119howitzer_01.mdl", "models/props_vehicles/m119howitzer.mdl"},
    {"models/props_vehicles/tractor.mdl", "models/props_farm/tractor.mdl"},
    {"models/props_downtown/parade_float.mdl", ""},
    {"models/props/cs_assault/forklift_finale.mdl", ""},
    {"models/props_vehicles/van_interior.mdl", ""}
};

float g_CarYawFix[JRC_MAX_CARS] = {-90.0, 0.0, 0.0, 0.0, -90.0, -90.0, -90.0};

int g_Car[MAXPLAYERS + 1];
bool g_Riding[MAXPLAYERS + 1];
bool g_Hidden[MAXPLAYERS + 1];
bool g_Parented[MAXPLAYERS + 1];
float g_Speed[MAXPLAYERS + 1];
float g_VerticalSpeed[MAXPLAYERS + 1];
float g_Yaw[MAXPLAYERS + 1];
float g_YawFix[MAXPLAYERS + 1];
float g_LastTick[MAXPLAYERS + 1];
float g_LastJump[MAXPLAYERS + 1];
float g_UseStart[MAXPLAYERS + 1];
float g_LastGun[MAXPLAYERS + 1];
float g_LastRocket[MAXPLAYERS + 1];
float g_LastFlame[MAXPLAYERS + 1];
int g_LastButtons[MAXPLAYERS + 1];
int g_CarType[MAXPLAYERS + 1];
int g_OldRenderMode[MAXPLAYERS + 1];
int g_OldRenderColor[MAXPLAYERS + 1][4];
Handle g_Timer;

int g_CarLight[MAXPLAYERS + 1];
int g_OldEffects[MAXPLAYERS + 1];
float g_RgbPhase[MAXPLAYERS + 1];
float g_LastSpark[MAXPLAYERS + 1];
int g_ViewModel[ MAXPLAYERS + 1 ][2];
int g_ViewModelEffects[ MAXPLAYERS + 1 ][2];
bool g_CollisionActive[MAXPLAYERS + 1];
int g_FlameParticle[MAXPLAYERS + 1];

ConVar g_cvFlameRange;
ConVar g_cvFlameDamage;
ConVar g_cvFlameInterval;
ConVar g_cvGunInterval;

public Plugin myinfo =
{
    name = "Jimmy RC Rider",
    author = "OpenAI - conversión basada en el VScript proporcionado",
    description = "Vehículos RC manejables para Left 4 Dead 2",
    version = JRC_VERSION,
    url = ""
};

public void OnPluginStart()
{
    g_cvEnabled = CreateConVar("sm_jrc_enabled", "1", "Activa Jimmy RC Rider.", FCVAR_NOTIFY, true, 0.0, true, 1.0);
    g_cvScale = CreateConVar("sm_jrc_scale", "0.2", "Escala de los vehículos RC.", FCVAR_NOTIFY, true, 0.05, true, 2.0);
    g_cvParentRider = CreateConVar("sm_jrc_parent_rider", "0", "Pegar el jugador al vehículo (experimental).", FCVAR_NOTIFY, true, 0.0, true, 1.0);

    g_cvGunInterval = CreateConVar("sm_jrc_gun_interval", "1.0", "Tiempo entre disparos de la ametralladora .50 Cal.", FCVAR_NOTIFY, true, 0.1, true, 10.0);

    g_cvFlameRange = CreateConVar("sm_jrc_flame_range", "300.0", "Alcance del lanzallamas.", FCVAR_NOTIFY, true, 50.0, true, 3000.0);
    g_cvFlameDamage = CreateConVar("sm_jrc_flame_damage", "10.0", "Daño del lanzallamas por impacto.", FCVAR_NOTIFY, true, 0.0, true, 500.0);
    g_cvFlameInterval = CreateConVar("sm_jrc_flame_interval", "0.10", "Intervalo entre aplicaciones del lanzallamas.", FCVAR_NOTIFY, true, 0.05, true, 2.0);

    RegConsoleCmd("sm_auto", Command_Auto);
    RegConsoleCmd("sm_rc", Command_Auto);
    RegConsoleCmd("sm_bajar", Command_Exit);
    RegConsoleCmd("sm_quitar", Command_Exit);
    RegConsoleCmd("sm_girar", Command_Turn);
    RegConsoleCmd("sm_fluido", Command_Fluido);
    RegConsoleCmd("sm_motor", Command_Motor);
    RegConsoleCmd("sm_fuego", Command_Fuego);

    HookEvent("player_death", Event_PlayerDeath);
    HookEvent("player_disconnect", Event_PlayerDisconnect);
    HookEvent("round_start", Event_RoundStart);

    for (int i = 1; i <= MaxClients; i++)
    {
        ResetClient(i);

        if (IsClientInGame(i))
            SDKHook(i, SDKHook_OnTakeDamage, OnTakeDamage);
    }

    g_Timer = CreateTimer(0.05, Timer_Update, _, TIMER_REPEAT);
    AutoExecConfig(true, "jimmy_rc_rider");
}

public void OnMapStart()
{
    for (int i = 0; i < JRC_MAX_CARS; i++)
    {
        for (int j = 0; j < 2; j++)
        {
            if (g_CarModels[i][j][0] != '\0' && FileExists(g_CarModels[i][j], true))
                PrecacheModel(g_CarModels[i][j], true);
        }
    }

    PrecacheSound("weapons/50cal/50cal_shoot.wav", true);
    PrecacheSound("weapons/grenade_launcher/grenadefire/grenade_launcher_fire_1.wav", true);
    PrecacheSound("weapons/grenade_launcher/grenadefire/grenade_launcher_explode_1.wav", true);
    PrecacheSound("physics/metal/metal_solid_impact_hard1.wav", true);
    PrecacheSound("ambient/fire/gascan_ignite1.wav", true);
}

public void OnClientPutInServer(int client)
{
    SDKHook(client, SDKHook_OnTakeDamage, OnTakeDamage);
    ResetClient(client);
}

public void OnClientDisconnect(int client)
{
    RemoveCar(client);
}

void ResetClient(int client)
{
    g_FlameParticle[client] = -1;
    g_LastFlame[client] = 0.0;
    g_CollisionActive[client] = false;
    g_Car[client] = -1;
    g_Riding[client] = false;
    g_Hidden[client] = false;
    g_Parented[client] = false;
    g_Speed[client] = 0.0;
    g_VerticalSpeed[client] = 0.0;
    g_YawFix[client] = 0.0;
    g_LastButtons[client] = 0;
    g_CarLight[client] = -1;
    g_OldEffects[client] = 0;
}

public Action Command_Auto(int client, int args)
{
    if (!IsValidSurvivor(client))
        return Plugin_Handled;

    if (!g_cvEnabled.BoolValue)
    {
        PrintToChat(client, "\x04[RC]\x01 El sistema está desactivado.");
        return Plugin_Handled;
    }

    if (args < 1)
    {
        PrintToChat(client, "\x04[RC]\x01 Autos disponibles:");
        for (int i = 0; i < JRC_MAX_CARS; i++)
            PrintToChat(client, "\x05!auto %d\x01 - %s", i + 1, g_CarNames[i]);
        PrintToChat(client, "\x04[RC]\x01 Acércate y pulsa E para subir. Usa !bajar para salir.");
        return Plugin_Handled;
    }

    char arg[PLATFORM_MAX_PATH];
    GetCmdArg(1, arg, sizeof(arg));

    if (StrEqual(arg, "modelo", false) && args >= 2)
    {
        char model[PLATFORM_MAX_PATH];
        GetCmdArg(2, model, sizeof(model));
        SpawnCar(client, -1, model);
        return Plugin_Handled;
    }

    int carIndex = StringToInt(arg) - 1;
    if (carIndex < 0 || carIndex >= JRC_MAX_CARS)
    {
        PrintToChat(client, "\x04[RC]\x01 Uso: !auto 1-%d", JRC_MAX_CARS);
        return Plugin_Handled;
    }

    SpawnCar(client, carIndex, "");
    return Plugin_Handled;
}

public Action Command_Exit(int client, int args)
{
    if (client > 0 && client <= MaxClients)
        ExitCar(client);
    return Plugin_Handled;
}

public Action Command_Turn(int client, int args)
{
    if (client > 0 && client <= MaxClients)
    {
        g_YawFix[client] += 90.0;
        if (g_YawFix[client] >= 360.0)
            g_YawFix[client] -= 360.0;
        PrintToChat(client, "\x04[RC]\x01 Giro del modelo: %.0f grados.", g_YawFix[client]);
    }
    return Plugin_Handled;
}

public Action Command_Fluido(int client, int args)
{
    if (client > 0 && client <= MaxClients)
    {
        bool newValue = !g_cvParentRider.BoolValue;
        g_cvParentRider.SetBool(newValue);
        PrintToChat(client, "\x04[RC]\x01 Modo fluido: %s. Vuelve a subir al vehículo.", newValue ? "SI" : "NO");
    }
    return Plugin_Handled;
}

public Action Command_Motor(int client, int args)
{
    if (client > 0)
        PrintToChat(client, "\x04[RC]\x01 En esta conversión el sonido del motor es básico; la selección dinámica de sonidos aún no está implementada.");
    return Plugin_Handled;
}

public Action Command_Fuego(int client, int args)
{
    if (client > 0)
        PrintToChat(client, "\x04[RC]\x01 El sonido del lanzallamas usa el sonido precargado del juego; cambiar la ruta por chat aún no está implementado.");
    return Plugin_Handled;
}


void RemoveCarLight(int client)
{
    if (g_CarLight[client] > MaxClients && IsValidEntity(g_CarLight[client]))
        AcceptEntityInput(g_CarLight[client], "Kill");

    g_CarLight[client] = -1;
}


void SpawnCar(int client, int carIndex, const char[] customModel)
{
    float origin[3], angles[3], forwardVec[3];
    GetClientAbsOrigin(client, origin);
    GetClientEyeAngles(client, angles);

    g_Yaw[client] = angles[1];

    if (g_Riding[client] && g_Car[client] > MaxClients && IsValidEntity(g_Car[client]))
    {
        GetEntPropVector(g_Car[client], Prop_Send, "m_vecOrigin", origin);
    }
    else
    {
        GetAngleVectors(angles, forwardVec, NULL_VECTOR, NULL_VECTOR);
        ScaleVector(forwardVec, 120.0);
        AddVectors(origin, forwardVec, origin);
    }

    float ground[3];

    if (!GetGroundPosition(origin, client, ground))
    {
        PrintToChat(client, "\x04[RC]\x01 No se pudo detectar el suelo.");
        return;
    }

    origin[2] = ground[2] + 20.0;

    char model[PLATFORM_MAX_PATH];
    bool created = false;
    int ent = -1;
    float modelYawFix = 0.0;

    if (customModel[0] != '\0')
    {
        strcopy(model, sizeof(model), customModel);
        created = TryCreateCar(model, origin, g_Yaw[client], g_cvScale.FloatValue, ent);
        carIndex = -1;
    }
    else
    {
        modelYawFix = g_CarYawFix[carIndex];

        for (int i = 0; i < 2 && !created; i++)
        {
            if (g_CarModels[carIndex][i][0] == '\0')
                continue;

            strcopy(model, sizeof(model), g_CarModels[carIndex][i]);
            created = TryCreateCar(model, origin, g_Yaw[client] + modelYawFix, g_cvScale.FloatValue, ent);
        }
    }

    if (!created)
    {
        PrintToChat(client, "\x04[RC]\x01 No pude crear el vehículo. Comprueba que el modelo exista.");
        return;
    }

    if (g_Riding[client])
        RestorePlayer(client);

    // Eliminar la luz anterior.
    RemoveCarLight(client);

    // Eliminar el vehículo anterior.
    if (g_Car[client] > MaxClients && IsValidEntity(g_Car[client]))
        AcceptEntityInput(g_Car[client], "Kill");

    g_Car[client] = ent;
    g_CarType[client] = carIndex;
    g_Speed[client] = 0.0;
    g_VerticalSpeed[client] = 0.0;
    g_LastJump[client] = 0.0;
    g_LastTick[client] = GetGameTime();
    g_Riding[client] = false;
    g_YawFix[client] = modelYawFix;
    g_Parented[client] = false;

    // Inicializar el ciclo RGB.
    g_RgbPhase[client] = 0.0;

    // Glow RGB del vehículo.
    SetEntProp(ent, Prop_Send, "m_iGlowType", 3);
    SetEntProp(ent, Prop_Send, "m_glowColorOverride", 255);
    SetEntProp(ent, Prop_Send, "m_nGlowRange", 1000);
    SetEntProp(ent, Prop_Send, "m_nGlowRangeMin", 0);

    // Inicializar la referencia de la luz.
    g_CarLight[client] = -1;

    // Crear luz dinámica.
    int light = CreateEntityByName("light_dynamic");

    if (light != -1)
    {
        DispatchKeyValue(light, "_light", "255 0 0 255");
        DispatchKeyValue(light, "brightness", "2");
        DispatchKeyValue(light, "distance", "180");
        DispatchKeyValue(light, "style", "0");

        DispatchSpawn(light);

        float lightPos[3];
        GetEntPropVector(ent, Prop_Send, "m_vecOrigin", lightPos);
        lightPos[2] += 25.0;

        TeleportEntity(light, lightPos, NULL_VECTOR, NULL_VECTOR);

        SetVariantString("!activator");
        AcceptEntityInput(light, "SetParent", ent);
        AcceptEntityInput(light, "TurnOn");

        g_CarLight[client] = light;
    }

    PrintToChat(client, "\x04[RC]\x01 Vehículo creado: %s. Acércate y pulsa E para subir.", customModel[0] != '\0' ? customModel : (carIndex >= 0 ? g_CarNames[carIndex] : model));
}

bool TryCreateCar(const char[] model, const float origin[3], float yaw, float scale, int &ent)
{
    if (!FileExists(model, true))
        return false;

    PrecacheModel(model, true);

    ent = CreateEntityByName("prop_dynamic_override");

    if (ent == -1)
        return false;

    DispatchKeyValue(ent, "model", model);
    DispatchKeyValue(ent, "solid", "0");
    DispatchKeyValue(ent, "disableshadows", "1");
    DispatchSpawn(ent);

    float pos[3], ang[3];

    pos[0] = origin[0];
    pos[1] = origin[1];
    pos[2] = origin[2];

    ang[0] = 0.0;
    ang[1] = yaw;
    ang[2] = 0.0;

    TeleportEntity(ent, pos, ang, NULL_VECTOR);
    SetEntPropFloat(ent, Prop_Send, "m_flModelScale", scale);
    SetEntityMoveType(ent, MOVETYPE_NOCLIP);

    return true;
}


public bool TraceFilterWorld(int entity, int contentsMask, any data)
{
    if (entity == data)
        return false;

    if (data > 0 && data <= MaxClients && entity == g_Car[data])
        return false;

    return true;
}

bool GetGroundPosition(const float origin[3], int client, float ground[3])
{
    float start[3], end[3];

    start[0] = origin[0];
    start[1] = origin[1];
    start[2] = origin[2] + 40.0;

    end[0] = origin[0];
    end[1] = origin[1];
    end[2] = origin[2] - 250.0;

    TR_TraceRayFilter(start, end, MASK_SOLID, RayType_EndPoint, TraceFilterWorld, client);

    if (!TR_DidHit())
        return false;

    TR_GetEndPosition(ground);
    return true;
}

bool IsCarPathBlocked(int client, const float start[3], const float finish[3], float safePos[3])
{
    float mins[3] = {-16.0, -16.0, 5.0};
    float maxs[3] = {16.0, 16.0, 28.0};

    TR_TraceHullFilter(start, finish, mins, maxs, MASK_SOLID, TraceFilterWorld, client);

    if (TR_DidHit())
    {
        TR_GetEndPosition(safePos);
        return true;
    }

    safePos[0] = finish[0];
    safePos[1] = finish[1];
    safePos[2] = finish[2];

    return false;
}

void CreateCarSpark(int client, const float pos[3])
{
    float direction[3] = {0.0, 0.0, 1.0};

    TE_SetupSparks(pos, direction, 8, 4);
    TE_SendToAll();

    EmitAmbientSound(
        "physics/metal/metal_solid_impact_hard1.wav",
        pos,
        SOUND_FROM_WORLD,
        SNDLEVEL_NORMAL,
        SND_NOFLAGS,
        1.0,
        100
    );
}

public Action Timer_RemoveSpark(Handle timer, any entRef)
{
    int entity = EntRefToEntIndex(entRef);

    if (entity != INVALID_ENT_REFERENCE && IsValidEntity(entity))
        AcceptEntityInput(entity, "Kill");

    return Plugin_Stop;
}

bool IsValidSurvivor(int client)
{
    return client > 0 && client <= MaxClients && IsClientInGame(client)
        && IsPlayerAlive(client) && GetClientTeam(client) == 2;
}


public Action Timer_Update(Handle timer)
{
    if (!g_cvEnabled.BoolValue)
        return Plugin_Continue;

    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsClientInGame(client))
            continue;

        if (g_Riding[client])
            HideCarViewModels(client);

        if (g_Car[client] > MaxClients && !IsValidEntity(g_Car[client]))
        {
            RemoveCarLight(client);

            if (g_Riding[client])
                RestorePlayer(client);

            g_Car[client] = -1;
            g_Riding[client] = false;
            continue;
        }

        // Ciclo RGB del vehículo y de su luz.
        if (g_Car[client] > MaxClients && IsValidEntity(g_Car[client]))
        {
            g_RgbPhase[client] += 0.04;

            if (g_RgbPhase[client] >= 6.0)
                g_RgbPhase[client] -= 6.0;

            float phase = g_RgbPhase[client];
            int r = 0;
            int g = 0;
            int b = 0;

            if (phase < 1.0)
            {
                r = 255;
                g = RoundToNearest(phase * 255.0);
            }
            else if (phase < 2.0)
            {
                r = RoundToNearest((2.0 - phase) * 255.0);
                g = 255;
            }
            else if (phase < 3.0)
            {
                g = 255;
                b = RoundToNearest((phase - 2.0) * 255.0);
            }
            else if (phase < 4.0)
            {
                g = RoundToNearest((4.0 - phase) * 255.0);
                b = 255;
            }
            else if (phase < 5.0)
            {
                r = RoundToNearest((phase - 4.0) * 255.0);
                b = 255;
            }
            else
            {
                r = 255;
                b = RoundToNearest((6.0 - phase) * 255.0);
            }

            int rgb = r + (g << 8) + (b << 16);

            SetEntProp(g_Car[client], Prop_Send, "m_glowColorOverride", rgb);

            if (g_CarLight[client] > MaxClients && IsValidEntity(g_CarLight[client]))
            {
                char color[32];
                Format(color, sizeof(color), "%d %d %d 255", r, g, b);

                SetVariantString(color);
                AcceptEntityInput(g_CarLight[client], "Color");
            }
        }

        // Permitir subir pulsando E cerca del vehículo.
        if (!g_Riding[client] && g_Car[client] > MaxClients
            && IsValidEntity(g_Car[client]) && IsPlayerAlive(client)
            && GetClientTeam(client) == 2
            && (GetClientButtons(client) & IN_USE))
        {
            float playerPos[3];
            float carPos[3];

            GetClientAbsOrigin(client, playerPos);
            GetEntPropVector(g_Car[client], Prop_Send, "m_vecOrigin", carPos);

            if (GetVectorDistance(playerPos, carPos) <= 170.0)
                MountCar(client);
        }
    }

    return Plugin_Continue;
}

void MountCar(int client)
{
    if (g_Riding[client] || g_Car[client] <= MaxClients || !IsValidEntity(g_Car[client]))
        return;

    g_Riding[client] = true;
    g_Speed[client] = 0.0;
    g_VerticalSpeed[client] = 0.0;
    g_UseStart[client] = 0.0;
    g_LastButtons[client] = 0;

    // Guardar apariencia y efectos originales.
    g_OldRenderMode[client] = view_as<int>(GetEntityRenderMode(client));

    GetEntityRenderColor(client,
        g_OldRenderColor[client][0],
        g_OldRenderColor[client][1],
        g_OldRenderColor[client][2],
        g_OldRenderColor[client][3]);

    g_OldEffects[client] = GetEntProp(client, Prop_Send, "m_fEffects");

    // Ocultar completamente al superviviente.
    SetEntityRenderMode(client, RENDER_TRANSCOLOR);
    SetEntityRenderColor(client, 255, 255, 255, 0);
    SetEntProp(client, Prop_Send, "m_fEffects", g_OldEffects[client] | JRC_EF_NODRAW);

    // Evitar que el jugador se mueva independientemente del vehículo.
    SetEntProp(client, Prop_Send, "m_CollisionGroup", 2);
    SetEntityMoveType(client, MOVETYPE_NONE);
    SetEntPropFloat(client, Prop_Send, "m_TimeForceExternalView", GetGameTime() + 99999.0);
    HideCarViewModels(client);

    if (g_cvParentRider.BoolValue)
    {
        SetVariantString("!activator");
        AcceptEntityInput(client, "SetParent", g_Car[client]);
        g_Parented[client] = true;
    }
    else
    {
        g_Parented[client] = false;
    }

    PrintCenterText(client, "W/S conducir | Shift turbo | Espacio salto\nClick izq .50 | Click der explosivo | R lanzallamas\nMantén E o usa !bajar para salir");
}


void ExitCar(int client)
{
    if (client <= 0 || client > MaxClients)
        return;

    // Guardar la entidad antes de modificar el estado.
    int car = g_Car[client];

    // Restaurar al jugador antes de limpiar sus datos.
    if (g_Riding[client] && IsClientInGame(client))
        RestorePlayer(client);

    // Eliminar la luz dinámica.
    RemoveCarLight(client);

    // Eliminar el vehículo una sola vez.
    if (car > MaxClients && IsValidEntity(car))
        AcceptEntityInput(car, "Kill");

    g_Car[client] = -1;
    g_LastButtons[client] = 0;
    g_LastGun[client] = GetGameTime();
    g_LastRocket[client] = GetGameTime();
    g_LastFlame[client] = GetGameTime();

    g_CollisionActive[client] = false;
    g_Riding[client] = false;
    g_Hidden[client] = false;
    g_Parented[client] = false;
    g_Speed[client] = 0.0;
    g_VerticalSpeed[client] = 0.0;
    g_LastButtons[client] = 0;
    g_UseStart[client] = 0.0;
    g_CarLight[client] = -1;
}


void RestorePlayer(int client)
{
    if (!IsClientInGame(client))
        return;

    if (g_Parented[client])
    {
        AcceptEntityInput(client, "ClearParent");
        g_Parented[client] = false;
    }

    SetEntPropFloat(client, Prop_Send, "m_TimeForceExternalView", 0.0);
    SetEntProp(client, Prop_Send, "m_fEffects", g_OldEffects[client]);
    SetEntityMoveType(client, MOVETYPE_WALK);
    SetEntProp(client, Prop_Send, "m_CollisionGroup", 5);

    SetEntityRenderMode(client, view_as<RenderMode>(g_OldRenderMode[client]));
    SetEntityRenderColor(client,
        g_OldRenderColor[client][0],
        g_OldRenderColor[client][1],
        g_OldRenderColor[client][2],
        g_OldRenderColor[client][3]);

    if (g_Car[client] > MaxClients && IsValidEntity(g_Car[client]))
    {
        float carPos[3], angles[3], forwardVec[3], right[3];
        float candidate[3], start[3], end[3];
        float mins[3] = {-16.0, -16.0, 0.0};
        float maxs[3] = {16.0, 16.0, 72.0};
        bool found = false;

        GetEntPropVector(g_Car[client], Prop_Send, "m_vecOrigin", carPos);

        angles[0] = 0.0;
        angles[1] = g_Yaw[client];
        angles[2] = 0.0;

        GetAngleVectors(angles, forwardVec, right, NULL_VECTOR);

        // Probar ambos lados y la parte delantera y trasera.
        for (int i = 0; i < 4 && !found; i++)
        {
            float direction[3];

            if (i == 0)
            {
                direction[0] = right[0];
                direction[1] = right[1];
            }
            else if (i == 1)
            {
                direction[0] = -right[0];
                direction[1] = -right[1];
            }
            else if (i == 2)
            {
                direction[0] = forwardVec[0];
                direction[1] = forwardVec[1];
            }
            else
            {
                direction[0] = -forwardVec[0];
                direction[1] = -forwardVec[1];
            }

            for (int distance = 50; distance <= 120 && !found; distance += 35)
            {
                candidate[0] = carPos[0] + direction[0] * float(distance);
                candidate[1] = carPos[1] + direction[1] * float(distance);
                candidate[2] = carPos[2] + 10.0;

                start[0] = candidate[0];
                start[1] = candidate[1];
                start[2] = candidate[2] + 36.0;

                end[0] = candidate[0];
                end[1] = candidate[1];
                end[2] = candidate[2] - 100.0;

                TR_TraceRayFilter(start, end, MASK_SOLID, RayType_EndPoint,
                    TraceFilterWorld, client);

                if (!TR_DidHit())
                    continue;

                float ground[3];
                TR_GetEndPosition(ground);

                candidate[2] = ground[2] + 2.0;

                float checkEnd[3];
                checkEnd[0] = candidate[0];
                checkEnd[1] = candidate[1];
                checkEnd[2] = candidate[2] + 1.0;

                TR_TraceHullFilter(candidate, checkEnd, mins, maxs,
                    MASK_PLAYERSOLID, TraceFilterWorld, client);

                if (!TR_DidHit())
                {
                    found = true;
                    TeleportEntity(client, candidate, NULL_VECTOR, NULL_VECTOR);
                }
            }
        }

        // Último recurso si todos los puntos laterales están bloqueados.
        if (!found)
        {
            candidate[0] = carPos[0];
            candidate[1] = carPos[1];
            candidate[2] = carPos[2] + 50.0;

            TeleportEntity(client, candidate, NULL_VECTOR, NULL_VECTOR);
        }
    }
    RestoreCarViewModels(client);
    g_Riding[client] = false;
}

public Action OnPlayerRunCmd(int client, int &buttons, int &impulse, float vel[3], float angles[3], int &weapon)
{
    if (client <= 0 || client > MaxClients || !IsClientInGame(client) || !g_Riding[client])
        return Plugin_Continue;

    if (!IsPlayerAlive(client) || GetClientTeam(client) != 2 || g_Car[client] <= MaxClients || !IsValidEntity(g_Car[client]))
    {
        ExitCar(client);
        return Plugin_Continue;
    }

    if (GetEntProp(client, Prop_Send, "m_isIncapacitated") != 0)
    {
        ExitCar(client);
        return Plugin_Continue;
    }

    int vehicleButtons = buttons;
    int pressed = buttons & ~g_LastButtons[client];
    int released = g_LastButtons[client] & ~buttons;

    g_LastButtons[client] = buttons;

    buttons &= ~(IN_ATTACK | IN_ATTACK2 | IN_RELOAD);

    float now = GetGameTime();

    if ((pressed & IN_USE) != 0)
        g_UseStart[client] = now;

    if ((buttons & IN_USE) != 0 && now - g_UseStart[client] >= 1.0)
    {
        ExitCar(client);
        buttons = 0;
        vel[0] = 0.0;
        vel[1] = 0.0;
        vel[2] = 0.0;
        return Plugin_Changed;
    }

    if ((released & IN_USE) != 0)
        g_UseStart[client] = 0.0;

    float dt = now - g_LastTick[client];
    g_LastTick[client] = now;

    if (dt <= 0.0 || dt > 0.1)
        dt = 0.05;

    float speed = g_Speed[client];
    bool turbo = (buttons & IN_SPEED) != 0;

    // Aceleración y reversa.
    if ((buttons & IN_FORWARD) != 0)
    {
        if (speed < 0.0)
            speed += 650.0 * dt;
        else
            speed += (turbo ? 520.0 : 320.0) * dt;
    }
    else if ((buttons & IN_BACK) != 0)
    {
        if (speed > 0.0)
            speed -= 650.0 * dt;
        else
            speed -= 224.0 * dt;
    }
    else
    {
        speed -= speed * 1.8 * dt;

        if (FloatAbs(speed) < 5.0)
            speed = 0.0;
    }

    float maxSpeed = turbo ? 620.0 : 270.0;

    if (speed > maxSpeed)
        speed = maxSpeed;

    if (speed < -200.0)
        speed = -200.0;

    // Girar el vehículo.
    if ((buttons & IN_MOVELEFT) != 0)
        g_Yaw[client] += 110.0 * (speed / 220.0) * dt;
    else if ((buttons & IN_MOVERIGHT) != 0)
        g_Yaw[client] -= 110.0 * (speed / 220.0) * dt;

    float pos[3], driveAng[3], modelAng[3];
    float forwardVec[3], rightVec[3], move[3];

    GetEntPropVector(g_Car[client], Prop_Send, "m_vecOrigin", pos);

    driveAng[0] = 0.0;
    driveAng[1] = g_Yaw[client];
    driveAng[2] = 0.0;

    modelAng[0] = 0.0;
    modelAng[1] = g_Yaw[client] + g_YawFix[client];
    modelAng[2] = 0.0;

    GetAngleVectors(driveAng, forwardVec, rightVec, NULL_VECTOR);

    move[0] = forwardVec[0] * speed * dt;
    move[1] = forwardVec[1] * speed * dt;
    move[2] = 0.0;

    float newPos[3];
    AddVectors(pos, move, newPos);

    // Colisiones: una chispa por contacto con el obstáculo.
    float hitPos[3];
    bool collision = false;

    if (FloatAbs(speed) > 1.0)
    {
        float collisionEnd[3];
        float direction = speed >= 0.0 ? 1.0 : -1.0;

        collisionEnd[0] = newPos[0] + forwardVec[0] * 45.0 * direction;
        collisionEnd[1] = newPos[1] + forwardVec[1] * 45.0 * direction;
        collisionEnd[2] = newPos[2];

        collision = IsCarPathBlocked(client, pos, collisionEnd, hitPos);
    }

    if (collision)
    {
        newPos[0] = pos[0];
        newPos[1] = pos[1];

        speed = 0.0;
        g_VerticalSpeed[client] = 0.0;

        if (!g_CollisionActive[client])
        {
            g_CollisionActive[client] = true;

            float sparkPos[3];
            sparkPos[0] = hitPos[0];
            sparkPos[1] = hitPos[1];
            sparkPos[2] = hitPos[2] + 5.0;

            CreateCarSpark(client, sparkPos);
        }
    }
    else
    {
        // Permitir otra chispa cuando deje de tocar el obstáculo.
        g_CollisionActive[client] = false;
    }

    // Detectar el suelo.
    float ground[3];
    bool grounded = false;

    if (GetGroundPosition(pos, client, ground))
    {
        if (pos[2] <= ground[2] + 8.0 && g_VerticalSpeed[client] <= 0.0)
        {
            grounded = true;
            newPos[2] = ground[2] + 5.0;
            g_VerticalSpeed[client] = 0.0;
        }
    }

    // Salto.
    if ((pressed & IN_JUMP) != 0 && grounded && now - g_LastJump[client] >= 0.8)
    {
        g_VerticalSpeed[client] = turbo ? 430.0 : 320.0;
        g_LastJump[client] = now;
        grounded = false;
    }

    // Gravedad.
    if (!grounded)
    {
        newPos[2] += g_VerticalSpeed[client] * dt;
        g_VerticalSpeed[client] -= 800.0 * dt;

        if (g_VerticalSpeed[client] <= 0.0 && GetGroundPosition(newPos, client, ground))
        {
            if (newPos[2] <= ground[2] + 5.0)
            {
                newPos[2] = ground[2] + 5.0;
                g_VerticalSpeed[client] = 0.0;
            }
        }
    }

    // Actualizar vehículo.
    float newAngles[3];
    newAngles[0] = 0.0;
    newAngles[1] = modelAng[1];
    newAngles[2] = 0.0;

    TeleportEntity(g_Car[client], newPos, newAngles, NULL_VECTOR);

    // Mantener al jugador montado.
    if (!g_Parented[client])
    {
        float riderPos[3];

        riderPos[0] = newPos[0] - forwardVec[0] * 8.0;
        riderPos[1] = newPos[1] - forwardVec[1] * 8.0;
        riderPos[2] = newPos[2] + 35.0;

        TeleportEntity(client, riderPos, NULL_VECTOR, NULL_VECTOR);
    }

    g_Speed[client] = speed;

    // Clic izquierdo: ametralladora.
    if ((vehicleButtons & IN_ATTACK) != 0 && now - g_LastGun[client] >= g_cvGunInterval.FloatValue)
    {
        g_LastGun[client] = now;
        FireGun(client);
    }

    // Clic derecho: cohete.
    if ((vehicleButtons & IN_ATTACK2) != 0 && now - g_LastRocket[client] >= 1.8)
    {
        g_LastRocket[client] = now;
        FireRocket(client);
    }

    // R: lanzallamas mientras se mantiene pulsada.
    if ((vehicleButtons & IN_RELOAD) != 0)
    {
        if (now - g_LastFlame[client] >= g_cvFlameInterval.FloatValue)
        {
            g_LastFlame[client] = now;
            FireFlame(client);
        }
    }
    else
    {
        g_LastFlame[client] = 0.0;
        StopFlame(client);
    }

    vel[0] = 0.0;
    vel[1] = 0.0;
    vel[2] = 0.0;

    return Plugin_Changed;
}

void GetAimEnd(int client, float distance, float end[3])
{
    float eye[3], ang[3], dir[3];
    GetClientEyePosition(client, eye);
    GetClientEyeAngles(client, ang);
    GetAngleVectors(ang, dir, NULL_VECTOR, NULL_VECTOR);
    NormalizeVector(dir, dir);
    ScaleVector(dir, distance);
    AddVectors(eye, dir, end);
}

public bool TraceFilterAim(int entity, int contentsMask, any data)
{
    if (entity == data)
        return false;

    if (data > 0 && data <= MaxClients && entity == g_Car[data])
        return false;

    return true;
}

void FireGun(int client)
{
    if (!IsClientInGame(client) || !g_Riding[client])
        return;

    int car = g_Car[client];

    if (car <= MaxClients || !IsValidEntity(car))
        return;

    float carPos[3], carAng[3], eyeAng[3];
    float start[3], end[3], direction[3];

    GetEntPropVector(car, Prop_Send, "m_vecOrigin", carPos);
    GetEntPropVector(car, Prop_Send, "m_angRotation", carAng);
    GetClientEyeAngles(client, eyeAng);

    // Punto de salida del disparo: delante y encima del vehículo.
    GetAngleVectors(carAng, direction, NULL_VECTOR, NULL_VECTOR);

    start[0] = carPos[0] + direction[0] * 35.0;
    start[1] = carPos[1] + direction[1] * 35.0;
    start[2] = carPos[2] + 30.0;

    // Dirección de la mira del jugador.
    GetAngleVectors(eyeAng, direction, NULL_VECTOR, NULL_VECTOR);
    NormalizeVector(direction, direction);

    ScaleVector(direction, 3000.0);
    AddVectors(start, direction, end);

    // Trazado real del disparo.
    TR_TraceRayFilter(start, end, MASK_SHOT, RayType_EndPoint,
        TraceFilterAim, client);

    bool hitTarget = TR_DidHit();

    if (hitTarget)
    {
        int hit = TR_GetEntityIndex();
        TR_GetEndPosition(end);

        if (hit > 0 && hit <= MaxClients
            && IsClientInGame(hit)
            && IsPlayerAlive(hit)
            && GetClientTeam(hit) == 3)
        {
            SDKHooks_TakeDamage(hit, car, client, 25.0, DMG_BULLET);
        }
        else if (hit > MaxClients && IsValidEntity(hit))
        {
            char classname[64];
            GetEntityClassname(hit, classname, sizeof(classname));

            if (StrEqual(classname, "infected")
                || StrEqual(classname, "witch"))
            {
                SDKHooks_TakeDamage(hit, car, client, 25.0, DMG_BULLET);
            }
        }
    }

    // Destello visual de disparo en el vehículo.
    TE_SetupMuzzleFlash(start, carAng, 1.5, 1);
    TE_SendToAll();

    // Sonido emitido desde el vehículo, no desde el jugador.
    EmitSoundToAll("weapons/50cal/50cal_shoot.wav",
        car, SNDCHAN_WEAPON, SNDLEVEL_GUNFIRE);
}

public Action OnGrenadeTouch(int entity, int other)
{
    if (!IsValidEntity(entity))
        return Plugin_Continue;

    float pos[3];
    GetEntPropVector(entity, Prop_Send, "m_vecOrigin", pos);

    int attacker = 0;

    if (HasEntProp(entity, Prop_Send, "m_hThrower"))
        attacker = GetEntPropEnt(entity, Prop_Send, "m_hThrower");

    if (attacker < 1 || attacker > MaxClients || !IsClientInGame(attacker))
        attacker = 0;

    SDKUnhook(entity, SDKHook_Touch, OnGrenadeTouch);

    ExplodeGrenadeAt(pos, attacker);

    AcceptEntityInput(entity, "Kill");

    return Plugin_Handled;
}

void ExplodeGrenadeAt(const float pos[3], int attacker)
{
    int explosion = CreateEntityByName("env_explosion");

    if (explosion == -1)
        return;

    DispatchKeyValue(explosion, "iMagnitude", "220");
    DispatchKeyValue(explosion, "iRadiusOverride", "280");
    DispatchKeyValue(explosion, "spawnflags", "2");

    DispatchSpawn(explosion);
    TeleportEntity(explosion, pos, NULL_VECTOR, NULL_VECTOR);

    AcceptEntityInput(explosion, "Explode", attacker, attacker);
    CreateTimer(0.1, Timer_RemoveSpark, EntIndexToEntRef(explosion));

    EmitSoundToAll(
        "weapons/grenade_launcher/grenadefire/grenade_launcher_explode_1.wav",
        SOUND_FROM_WORLD,
        SNDCHAN_AUTO,
        SNDLEVEL_GUNFIRE,
        SND_NOFLAGS,
        1.0,
        100,
        attacker,
        pos
    );
}

void FireRocket(int client)
{
    if (!IsClientInGame(client) || !IsPlayerAlive(client) || !g_Riding[client])
        return;

    int car = g_Car[client];

    if (car <= MaxClients || !IsValidEntity(car))
        return;

    float carPos[3], carAng[3], eyeAng[3];
    float start[3], direction[3], velocity[3];

    GetEntPropVector(car, Prop_Send, "m_vecOrigin", carPos);
    GetEntPropVector(car, Prop_Send, "m_angRotation", carAng);
    GetClientEyeAngles(client, eyeAng);

    GetAngleVectors(carAng, direction, NULL_VECTOR, NULL_VECTOR);

    start[0] = carPos[0] + direction[0] * 35.0;
    start[1] = carPos[1] + direction[1] * 35.0;
    start[2] = carPos[2] + 30.0;

    GetAngleVectors(eyeAng, direction, NULL_VECTOR, NULL_VECTOR);
    NormalizeVector(direction, direction);

    int grenade = CreateEntityByName("grenade_launcher_projectile");

    if (grenade == -1)
    {
        PrintToChat(client, "\x04[RC]\x01 No se pudo crear el proyectil.");
        return;
    }

    DispatchSpawn(grenade);

    if (HasEntProp(grenade, Prop_Send, "m_hThrower"))
        SetEntPropEnt(grenade, Prop_Send, "m_hThrower", client);

    TeleportEntity(grenade, start, eyeAng, NULL_VECTOR);

    ScaleVector(direction, 1000.0);

    velocity[0] = direction[0];
    velocity[1] = direction[1];
    velocity[2] = direction[2];

    TeleportEntity(grenade, start, eyeAng, velocity);

    SDKHook(grenade, SDKHook_Touch, OnGrenadeTouch);

    EmitSoundToAll(
        "weapons/grenade_launcher/grenadefire/grenade_launcher_fire_1.wav",
        car,
        SNDCHAN_WEAPON,
        SNDLEVEL_GUNFIRE
    );
}

void FireFlame(int client)
{
    if (!IsClientInGame(client) || !IsPlayerAlive(client) || !g_Riding[client])
        return;

    int car = g_Car[client];

    if (car <= MaxClients || !IsValidEntity(car))
        return;

    float carPos[3], carAng[3], eyeAng[3];
    float start[3], end[3], dir[3];

    GetEntPropVector(car, Prop_Send, "m_vecOrigin", carPos);
    GetEntPropVector(car, Prop_Send, "m_angRotation", carAng);
    GetClientEyeAngles(client, eyeAng);

    // Salida del fuego desde la parte delantera del RC.
    GetAngleVectors(carAng, dir, NULL_VECTOR, NULL_VECTOR);

    start[0] = carPos[0] + dir[0] * 35.0;
    start[1] = carPos[1] + dir[1] * 35.0;
    start[2] = carPos[2] + 25.0;

    // Dirección libre según la cámara.
    GetAngleVectors(eyeAng, dir, NULL_VECTOR, NULL_VECTOR);
    NormalizeVector(dir, dir);

    float flameRange = g_cvFlameRange.FloatValue;
    end[0] = start[0] + dir[0] * flameRange;
    end[1] = start[1] + dir[1] * flameRange;
    end[2] = start[2] + dir[2] * flameRange;

    // Daño al objetivo alcanzado por el chorro.
    TR_TraceRayFilter(start, end, MASK_SHOT, RayType_EndPoint,
        TraceFilterAim, client);

    if (TR_DidHit())
    {
        int hit = TR_GetEntityIndex();

        if (hit > 0 && hit <= MaxClients
            && IsClientInGame(hit)
            && IsPlayerAlive(hit)
            && GetClientTeam(hit) == 3)
        {
            SDKHooks_TakeDamage(hit, car, client, g_cvFlameDamage.FloatValue, DMG_BURN);
        }
        else if (hit > MaxClients && IsValidEntity(hit))
        {
            char classname[64];
            GetEntityClassname(hit, classname, sizeof(classname));

            if (StrEqual(classname, "infected")
                || StrEqual(classname, "witch"))
            {
                SDKHooks_TakeDamage(hit, car, client, g_cvFlameDamage.FloatValue, DMG_BURN);
            }
        }
    }

    // Crear la partícula si todavía no existe.
    int flame = g_FlameParticle[client];

    if (flame <= MaxClients || !IsValidEntity(flame))
    {
        flame = CreateEntityByName("info_particle_system");

        if (flame == -1)
        {
            g_FlameParticle[client] = -1;
            return;
        }

        DispatchKeyValue(flame, "effect_name", "fire_jet_01_flame");
        DispatchSpawn(flame);
        ActivateEntity(flame);

        g_FlameParticle[client] = flame;

        TeleportEntity(flame, start, eyeAng, NULL_VECTOR);
        AcceptEntityInput(flame, "Start");

        EmitSoundToAll(
            "ambient/fire/gascan_ignite1.wav",
            car,
            SNDCHAN_WEAPON,
            SNDLEVEL_GUNFIRE
        );
    }
    else
    {
        // Actualizar continuamente la posición y los ángulos.
        TeleportEntity(flame, start, eyeAng, NULL_VECTOR);
    }
}

void StopFlame(int client)
{
    int flame = g_FlameParticle[client];

    if (flame > MaxClients && IsValidEntity(flame))
    {
        AcceptEntityInput(flame, "Stop");
        AcceptEntityInput(flame, "Kill");
    }

    g_FlameParticle[client] = -1;
}

public Action OnTakeDamage(int victim, int &attacker, int &inflictor, float &damage, int &damagetype)
{
    if (victim > 0 && victim <= MaxClients && g_Riding[victim])
    {
        damage *= 0.15;
        return Plugin_Changed;
    }
    return Plugin_Continue;
}

public void Event_PlayerDeath(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (client > 0)
        ExitCar(client);
}

public void Event_PlayerDisconnect(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (client > 0)
        RemoveCar(client);
}

public void Event_RoundStart(Event event, const char[] name, bool dontBroadcast)
{
    for (int client = 1; client <= MaxClients; client++)
    {
        if (g_Riding[client] || g_Car[client] > MaxClients)
            RemoveCar(client);
    }
}


void RemoveCar(int client)
{
    if (client <= 0 || client > MaxClients)
        return;

    // Detener y eliminar el lanzallamas.
    StopFlame(client);

    // Restaurar al jugador antes de reiniciar las variables.
    if (g_Riding[client] && IsClientInGame(client))
        RestorePlayer(client);

    // Eliminar la luz asociada.
    RemoveCarLight(client);

    // Eliminar el vehículo.
    int car = g_Car[client];

    if (car > MaxClients && IsValidEntity(car))
        AcceptEntityInput(car, "Kill");

    // Reiniciar el estado del jugador.
    ResetClient(client);
}

void HideCarViewModels(int client)
{
    if (!IsClientInGame(client))
        return;

    for (int i = 0; i < 2; i++)
    {
        int viewModel = GetEntPropEnt(client, Prop_Send, "m_hViewModel", i);

        if (viewModel <= MaxClients || !IsValidEntity(viewModel))
            continue;

        char model[PLATFORM_MAX_PATH];
        GetEntPropString(viewModel, Prop_Data, "m_ModelName", model, sizeof(model));

        // Mantener visible únicamente la pistola.
        if (StrContains(model, "pistol", false) != -1)
        {
            if (g_ViewModel[client][i] == viewModel)
            {
                SetEntProp(viewModel, Prop_Send, "m_fEffects", g_ViewModelEffects[client][i]);
                g_ViewModel[client][i] = -1;
                g_ViewModelEffects[client][i] = 0;
            }

            continue;
        }

        if (g_ViewModel[client][i] != viewModel)
        {
            g_ViewModel[client][i] = viewModel;
            g_ViewModelEffects[client][i] = GetEntProp(viewModel, Prop_Send, "m_fEffects");
        }

        int effects = GetEntProp(viewModel, Prop_Send, "m_fEffects");
        SetEntProp(viewModel, Prop_Send, "m_fEffects", effects | JRC_EF_NODRAW);
    }
}

void RestoreCarViewModels(int client)
{
    for (int i = 0; i < 2; i++)
    {
        int viewModel = g_ViewModel[client][i];

        if (viewModel > MaxClients && IsValidEntity(viewModel))
        {
            SetEntProp(viewModel, Prop_Send, "m_fEffects",
                g_ViewModelEffects[client][i]);
        }

        g_ViewModel[client][i] = -1;
        g_ViewModelEffects[client][i] = 0;
    }
}

public void OnPluginEnd()
{
    if (g_Timer != null)
        delete g_Timer;

    for (int client = 1; client <= MaxClients; client++)
        RemoveCar(client);
}
