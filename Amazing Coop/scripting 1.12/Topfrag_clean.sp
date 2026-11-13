#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <sdkhooks>
#include <colors>

#define PLUGIN_VERSION "6.1-clean"
#define TEAM_SURVIVOR 2
#define TEAM_INFECTED 3
#define ZC_HUNTER 3
#define ZC_TANK 8

#define DATA_SKEET "hunter_skeet_database.txt"
#define DATA_SMOKE "smoker_pull_database.txt"
#define DATA_CROWN "witch_crown_database.txt"

public Plugin myinfo =
{
    name = "[L4D2] TopHunter, TopWitch - Clean",
    author = "ThrillKill / Striker Black / reconstructed",
    description = "Top skeets, smoker pulls, witch crowns, frags and legacy announcements",
    version = PLUGIN_VERSION,
    url = ""
};

char g_sSkeetPath[PLATFORM_MAX_PATH];
char g_sSmokePath[PLATFORM_MAX_PATH];
char g_sCrownPath[PLATFORM_MAX_PATH];
char g_sLogDir[PLATFORM_MAX_PATH];

char g_sNick[MAXPLAYERS + 1][MAX_NAME_LENGTH];

bool g_bFullSkeet[MAXPLAYERS + 1];
bool g_bRoundOver;
bool g_bRoundEndAnnounce;
bool g_bFragsPrinted;
bool g_bSkeetsPrinted;
bool g_bLeftSafeRoom;
bool g_bIsPouncing[MAXPLAYERS + 1];
bool g_bShotCounted[MAXPLAYERS + 1][MAXPLAYERS + 1];

int g_iTimerDeath[MAXPLAYERS + 1];
int g_iTimerCrowned[MAXPLAYERS + 1];
int g_iSkeets[MAXPLAYERS + 1];
int g_iKills[MAXPLAYERS + 1];

int g_iWitchDamage[MAXPLAYERS + 1];
int g_iWitchTarget[MAXPLAYERS + 1];
int g_iWitchShots[MAXPLAYERS + 1];
int g_iWitchDamageTotal;

int g_iShotsDealt[MAXPLAYERS + 1][MAXPLAYERS + 1];
int g_iDamage[MAXPLAYERS + 1][MAXPLAYERS + 1];
int g_iDamageDealt[MAXPLAYERS + 1][MAXPLAYERS + 1];

int g_iLastSkeetPrint;
int g_iLastFragPrint;

ConVar g_cvNoDeathCheck;
ConVar g_cvAllTalk;

static const char g_sVocalize[][] =
{
    "scenes/Biker/Taunt04.vcd",
    "scenes/Biker/Taunt07.vcd",
    "scenes/Biker/Taunt03.vcd",
    "scenes/Biker/Hurrah04.vcd",
    "scenes/Biker/Hurrah11.vcd",
    "scenes/Biker/Hurrah16.vcd",
    "scenes/Manager/Taunt03.vcd",
    "scenes/Manager/Taunt05.vcd",
    "scenes/Manager/Taunt07.vcd",
    "scenes/Manager/Taunt08.vcd",
    "scenes/Manager/Taunt09.vcd",
    "scenes/Manager/Taunt10.vcd",
    "scenes/Manager/Hurrah15.vcd",
    "scenes/NamVet/Taunt07.vcd",
    "scenes/NamVet/Taunt08.vcd",
    "scenes/NamVet/KillConfirmation08.vcd",
    "scenes/NamVet/KillConfirmation02.vcd",
    "scenes/NamVet/NiceShot09.vcd",
    "scenes/NamVet/ReactionDisgusted01.vcd",
    "scenes/NamVet/ReactionPositive10.vcd",
    "scenes/NamVet/ViolenceAwe06.vcd",
    "scenes/TeenGirl/Taunt39.vcd",
    "scenes/TeenGirl/Taunt31.vcd",
    "scenes/TeenGirl/Hurrah04.vcd",
    "scenes/TeenGirl/Hurrah31.vcd",
    "scenes/TeenGirl/Hurrah34.vcd",
    "scenes/TeenGirl/KillConfirmation01.vcd",
    "scenes/TeenGirl/ReactionPositive27.vcd",
    "scenes/TeenGirl/NiceShot05.vcd"
};

public void OnPluginStart()
{
    g_cvNoDeathCheck = FindConVar("director_no_death_check");
    g_cvAllTalk = FindConVar("sv_alltalk");

    HookEvent("player_hurt", Event_PlayerHurt);
    HookEvent("ability_use", Event_AbilityUse);
    HookEvent("player_death", Event_PlayerDeath);
    HookEvent("witch_killed", Event_WitchKilled);
    HookEvent("round_start", Event_RoundStart);
    HookEvent("round_end", Event_RoundEnd);
    HookEvent("weapon_fire", Event_WeaponFire);
    HookEvent("witch_harasser_set", Event_WitchHarasserSet);
    HookEvent("infected_hurt", Event_InfectedHurt);
    HookEvent("player_bot_replace", Event_Replace);
    HookEvent("bot_player_replace", Event_Replace);
    HookEvent("tongue_grab", Event_TongueGrab);
    HookEvent("lunge_pounce", Event_LungePounce);
    HookEvent("player_left_start_area", Event_LeftStartArea);

    RegConsoleCmd("sm_skeets", Cmd_Skeets);
    RegConsoleCmd("sm_topsk10", Cmd_TopSkeets);
    RegConsoleCmd("sm_top5", Cmd_TopCrowns);
    RegConsoleCmd("sm_top6", Cmd_TopSmokers);

    BuildPath(Path_SM, g_sSkeetPath, sizeof(g_sSkeetPath), "../../cfg/%s", DATA_SKEET);
    BuildPath(Path_SM, g_sSmokePath, sizeof(g_sSmokePath), "../../cfg/%s", DATA_SMOKE);
    BuildPath(Path_SM, g_sCrownPath, sizeof(g_sCrownPath), "../../cfg/%s", DATA_CROWN);
    BuildPath(Path_SM, g_sLogDir, sizeof(g_sLogDir), "logs/actions");

    if (!DirExists(g_sLogDir))
        CreateDirectory(g_sLogDir, 0777);
}

public void OnMapStart()
{
    PrecacheSound("player/orch_hit_Csharp_short.wav", true);
    PrecacheSound("npc/mega_mob/mega_mob_incoming.wav", true);
    PrecacheSound("music/the_end/SkinOnOurTeeth.wav", true);
    PrecacheSound("UI/holdout_medal.wav", true);
    PrecacheSound("UI/pickup_misc42.wav", true);
    PrecacheSound("ambient/alarms/klaxon1.wav", true);
    PrecacheSound("UI/Beep07.wav", true);

    ClearSkeetCounter();

    if (g_cvNoDeathCheck != null)
        g_cvNoDeathCheck.IntValue = 0;

    char map[128];
    GetCurrentMap(map, sizeof(map));
    LogActions(map);
}

public void OnMapEnd()
{
    if (g_cvNoDeathCheck != null)
        g_cvNoDeathCheck.IntValue = 0;
}

public void OnClientPostAdminCheck(int client)
{
    if (!IsValidClient(client))
        return;

    SDKHook(client, SDKHook_OnTakeDamage, OnTakeDamageSurvivor);

    GetClientName(client, g_sNick[client], sizeof(g_sNick[]));
    TrimString(g_sNick[client]);
    ReplaceString(g_sNick[client], sizeof(g_sNick[]), "{", "");
    ReplaceString(g_sNick[client], sizeof(g_sNick[]), "}", "");
    ReplaceString(g_sNick[client], sizeof(g_sNick[]), "\"", "");
}

public void OnClientDisconnect(int client)
{
    ResetClient(client);
}

public void OnEntityCreated(int entity, const char[] classname)
{
    if (StrEqual(classname, "witch", false))
        SDKHook(entity, SDKHook_OnTakeDamage, OnTakeDamageWitch);

    if (StrEqual(classname, "info_director") && IsFirstMapIntro())
    {
        AcceptEntityInput(entity, "Stop");
        AcceptEntityInput(entity, "Kill");
    }
}

public Action OnTakeDamageWitch(int victim, int &attacker, int &inflictor, float &damage, int &damagetype)
{
    if (!IsValidClient(attacker))
        return Plugin_Continue;

    if (GetClientTeam(attacker) == TEAM_INFECTED && !IsTank(attacker))
        return Plugin_Handled;

    return Plugin_Continue;
}

public Action OnTakeDamageSurvivor(int victim, int &attacker, int &inflictor, float &damage, int &damagetype)
{
    if (!g_bLeftSafeRoom && IsValidAliveClient(attacker) && IsValidAliveClient(victim)
        && GetClientTeam(attacker) == GetClientTeam(victim))
    {
        return Plugin_Handled;
    }
    return Plugin_Continue;
}

public Action Event_LeftStartArea(Event event, const char[] name, bool dontBroadcast)
{
    if (!g_bLeftSafeRoom)
    {
        DisableFriendlyFireHook();
        RemoveLegacyParticles();
        g_bLeftSafeRoom = true;
    }
    return Plugin_Continue;
}

public Action Event_LungePounce(Event event, const char[] name, bool dontBroadcast)
{
    CreateTimer(0.1, Timer_Check31);
    return Plugin_Continue;
}

public Action Timer_Check31(Handle timer)
{
    if (CountPouncedSurvivors() == 3 && CountSmokedSurvivors() == 1)
    {
        EmitSoundToAll("music/the_end/SkinOnOurTeeth.wav");
        CPrintToChatAll("{red}[{olive}✖{red}] {olive}Los sobrevivientes fueron atacados {default}({red}3-1{default})");
    }
    return Plugin_Stop;
}

public Action Event_WeaponFire(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (!IsValidClient(client))
        return Plugin_Continue;

    char weapon[64];
    GetClientWeapon(client, weapon, sizeof(weapon));

    if (GetClientTeam(client) == TEAM_SURVIVOR && IsAcceptableWeapon(weapon) && g_iWitchTarget[client] > 0)
        g_iWitchShots[client]++;

    for (int i = 1; i <= MaxClients; i++)
        g_bShotCounted[i][client] = false;

    return Plugin_Continue;
}

public Action Event_WitchHarasserSet(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (IsValidClient(client) && GetClientTeam(client) == TEAM_SURVIVOR)
        g_iWitchTarget[client] = client;

    return Plugin_Continue;
}

public Action Event_Replace(Event event, const char[] name, bool dontBroadcast)
{
    int player = GetClientOfUserId(event.GetInt("player"));
    int bot = GetClientOfUserId(event.GetInt("bot"));

    if (player > 0 && player <= MaxClients) ResetRoundStats(player);
    if (bot > 0 && bot <= MaxClients) ResetRoundStats(bot);

    return Plugin_Continue;
}

public Action Event_InfectedHurt(Event event, const char[] name, bool dontBroadcast)
{
    int entity = event.GetInt("entityid");
    if (!IsWitch(entity))
        return Plugin_Continue;

    int attacker = GetClientOfUserId(event.GetInt("attacker"));
    if (!IsValidAliveClient(attacker) || GetClientTeam(attacker) != TEAM_SURVIVOR)
        return Plugin_Continue;

    int damage = event.GetInt("amount");
    int healthBefore = GetEntProp(entity, Prop_Data, "m_iHealth");

    int actual = damage;
    if (healthBefore > 0 && actual > healthBefore)
        actual = healthBefore;

    g_iWitchDamage[attacker] += actual;
    g_iWitchDamageTotal += actual;

    return Plugin_Continue;
}

public Action Event_WitchKilled(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (!IsValidClient(client))
    {
        ResetWitchStats();
        return Plugin_Continue;
    }

    int starter = FindWitchStarter();
    if (starter > 0 && starter != client && g_iWitchTarget[client] > 0)
        CPrintToChatAll("{red}%N {default}ayudó a {olive}%N", client, starter);

    if (event.GetBool("oneshot"))
        Crowned(client);

    if (g_iWitchTarget[client] > 0 && g_iWitchShots[client] < 2 && g_iWitchDamage[client] >= 1000)
    {
        Vocalize(client);
        EmitSoundToAll("player/orch_hit_Csharp_short.wav", client);
        PrintHintTextToAll("Estadísticas de Witch muertas - %N", client);
    }

    if (GetClientTeam(client) == TEAM_SURVIVOR)
    {
        int crowns = IncrementDatabaseStat(g_sCrownPath, client, "crowns");
        if (crowns >= 0)
        {
            PrintTopDatabase(client, 2, g_sCrownPath, "crowns",
                "      ٠•●☣ The best | Top 5 | Witch ☣●•٠",
                "Witch's", "Witchs killed on the server", 5);
            CPrintToChat(client, "{blue}Has matado {default}un total de {green}%d Witch's", crowns);
        }
    }

    ResetWitchStats();
    return Plugin_Continue;
}

public Action Event_PlayerHurt(Event event, const char[] name, bool dontBroadcast)
{
    int victim = GetClientOfUserId(event.GetInt("userid"));
    int attacker = GetClientOfUserId(event.GetInt("attacker"));

    if (!IsValidClient(victim) || !IsValidClient(attacker) || GetClientTeam(attacker) != TEAM_SURVIVOR)
        return Plugin_Continue;

    if (!IsPlayerHunter(victim))
        return Plugin_Continue;

    int damage = event.GetInt("dmg_health");

    if (!g_bShotCounted[victim][attacker])
    {
        g_iShotsDealt[victim][attacker]++;
        g_bShotCounted[victim][attacker] = true;
    }

    g_iDamageDealt[victim][attacker] += damage;

    if (g_bIsPouncing[victim])
    {
        char weapon[64];
        GetClientWeapon(attacker, weapon, sizeof(weapon));

        if (IsAcceptableWeapon(weapon))
        {
            g_iDamage[victim][attacker] += damage;

            if (g_iDamage[victim][attacker] >= 250 && !g_bFullSkeet[attacker])
            {
                g_bFullSkeet[attacker] = true;
                Skeeted(attacker);
                Vocalize(attacker);
            }
        }
    }

    return Plugin_Continue;
}

public Action Event_AbilityUse(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (IsValidClient(client) && IsPlayerHunter(client))
    {
        g_bIsPouncing[client] = true;
        CreateTimer(0.1, Timer_GroundedCheck, GetClientUserId(client), TIMER_REPEAT);
    }
    return Plugin_Continue;
}

public Action Timer_GroundedCheck(Handle timer, any userid)
{
    int client = GetClientOfUserId(userid);
    if (!IsValidAliveClient(client) || IsGrounded(client))
    {
        if (client > 0 && client <= MaxClients)
        {
            g_bIsPouncing[client] = false;
            ClearSkeetDamage(client);
        }
        return Plugin_Stop;
    }
    return Plugin_Continue;
}

public Action Event_PlayerDeath(Event event, const char[] name, bool dontBroadcast)
{
    int victim = GetClientOfUserId(event.GetInt("userid"));
    int attacker = GetClientOfUserId(event.GetInt("attacker"));
    int attackerEnt = event.GetInt("attackerentid");

    if (!IsValidClient(victim))
        return Plugin_Continue;

    if (IsPlayerHunter(victim))
    {
        if (IsValidClient(attacker) && GetClientTeam(attacker) == TEAM_SURVIVOR && g_bIsPouncing[victim])
            AnnounceSkeet(victim, attacker);

        int best = FindBestSkeetDamager(victim);
        if (best > 0)
        {
            IncrementDatabaseStat(g_sSkeetPath, best, "skeet");
            g_iSkeets[best]++;
        }

        ClearHunterDamage(victim);
        ClearSkeetDamage(victim);
        g_bIsPouncing[victim] = false;
    }

    if (IsTank(victim))
        LogActions("TANK DEATH on player death event");

    if (IsValidClient(attacker) && GetClientTeam(attacker) == TEAM_SURVIVOR && victim != attacker)
    {
        g_iKills[attacker]++;
        PrintHintText(attacker, "Frags: %d", g_iKills[attacker]);
    }

    if (GetClientTeam(victim) == TEAM_SURVIVOR && IsWitch(attackerEnt))
        CPrintToChatAll("{red}[{olive}✖{red}] {olive}La Witch mató a {red}%N", victim);

    return Plugin_Continue;
}

void AnnounceSkeet(int victim, int attacker)
{
    int skeetDamage = g_iDamage[victim][attacker];
    int totalDamage = g_iDamageDealt[victim][attacker];
    int shots = g_iShotsDealt[victim][attacker];

    char assistants[192];
    bool first = true;

    for (int i = 1; i <= MaxClients; i++)
    {
        if (i == attacker || !IsClientInGame(i) || g_iDamageDealt[victim][i] <= 0)
            continue;

        char part[64];
        Format(part, sizeof(part), "%s%N (%d dmg | %d)", first ? "" : ", ",
            i, g_iDamageDealt[victim][i], g_iShotsDealt[victim][i]);
        StrCat(assistants, sizeof(assistants), part);
        first = false;
    }

    CPrintToChat(victim,
        "{red}[{olive}✖{red}] {olive}You was skeeted by {red}%N{default}, damage {red}%d{default} (total: {olive}%d dmg{default}) by {olive}%d shots",
        attacker, skeetDamage, totalDamage, shots);

    CPrintToChat(attacker,
        "{red}[{olive}✖{red}] {olive}You skeeted {red}%N{default}, damage {red}%d{default} (total: {olive}%d dmg{default}) by {olive}%d shots",
        victim, skeetDamage, totalDamage, shots);

    if (assistants[0] != '\0')
    {
        CPrintToChat(victim, "{olive}Asistentes: {red}%s", assistants);
        CPrintToChat(attacker, "{olive}Asistentes: {red}%s", assistants);
    }

    if (g_bFullSkeet[attacker])
        CreateTimer(1.0, Timer_ShowTopSkeets, GetClientUserId(attacker));

    g_bFullSkeet[attacker] = false;
}

public Action Timer_ShowTopSkeets(Handle timer, any userid)
{
    int client = GetClientOfUserId(userid);
    if (IsValidClient(client))
        PrintTopDatabase(client, 2, g_sSkeetPath, "skeet",
            "      ٠•●☣ The best | Top 10 | Skeet ☣●•٠",
            "Skeets", "Skeets on the server", 10);

    return Plugin_Stop;
}

public Action Event_TongueGrab(Event event, const char[] name, bool dontBroadcast)
{
    int victim = GetClientOfUserId(event.GetInt("victim"));
    int smoker = GetClientOfUserId(event.GetInt("userid"));

    if (!IsValidClient(victim) || !IsValidClient(smoker))
        return Plugin_Continue;

    int survivors = GetTotalSurvivors();
    if (survivors <= 0)
        return Plugin_Continue;

    if (DoestCount(victim))
    {
        int pulls = IncrementDatabaseStat(g_sSmokePath, smoker, "pulls");
        if (pulls >= 0)
            CPrintToChat(smoker, "{blue}Usted {default}ha hecho {green}%d pull's", pulls);
    }

    return Plugin_Continue;
}

public Action Event_RoundStart(Event event, const char[] name, bool dontBroadcast)
{
    ClearSkeetCounter();
    ClearKillsCounter();
    ResetWitchStats();

    g_bRoundOver = false;
    g_bRoundEndAnnounce = false;
    g_bLeftSafeRoom = false;

    if (g_cvNoDeathCheck != null)
        g_cvNoDeathCheck.IntValue = 0;
    if (g_cvAllTalk != null)
        g_cvAllTalk.BoolValue = false;

    EnableFriendlyFireHook();
    return Plugin_Continue;
}

public Action Event_RoundEnd(Event event, const char[] name, bool dontBroadcast)
{
    for (int i = 1; i <= MaxClients; i++)
        ClearHunterDamage(i);

    g_bRoundOver = true;
    g_bLeftSafeRoom = false;

    DisableFriendlyFireHook();

    if (g_cvAllTalk != null)
        g_cvAllTalk.BoolValue = true;

    if (!g_bRoundEndAnnounce)
    {
        CreateTimer(0.5, Timer_TotalSkeets);
        CreateTimer(2.0, Timer_TotalFrags);
        g_bRoundEndAnnounce = true;
    }

    return Plugin_Continue;
}

public Action Timer_TotalSkeets(Handle timer)
{
    g_bSkeetsPrinted = false;
    PrintTotalStats(g_iSkeets, "Skeets");
    return Plugin_Stop;
}

public Action Timer_TotalFrags(Handle timer)
{
    g_bFragsPrinted = false;
    PrintTotalStats(g_iKills, "Frags");
    return Plugin_Stop;
}

void PrintTotalStats(int stats[MAXPLAYERS + 1], const char[] label)
{
    int now = GetTime();

    if (StrEqual(label, "Skeets"))
    {
        if (g_iLastSkeetPrint + 15 > now || g_bSkeetsPrinted)
            return;
        g_bSkeetsPrinted = true;
        g_iLastSkeetPrint = now;
    }
    else
    {
        if (g_iLastFragPrint + 15 > now || g_bFragsPrinted)
            return;
        g_bFragsPrinted = true;
        g_iLastFragPrint = now;
    }

    int clients[MAXPLAYERS];
    int count;

    for (int i = 1; i <= MaxClients; i++)
    {
        if (IsClientInGame(i) && stats[i] > 0)
            clients[count++] = i;
    }

    for (int a = 0; a < count - 1; a++)
    {
        for (int b = a + 1; b < count; b++)
        {
            if (stats[clients[b]] > stats[clients[a]])
            {
                int temp = clients[a];
                clients[a] = clients[b];
                clients[b] = temp;
            }
        }
    }

    if (count > 6)
        count = 6;

    if (count == 0)
        return;

    char msg[256];
    Format(msg, sizeof(msg), "{green}[{olive}S★T{green}]{default} %s:", label);

    for (int i = 0; i < count; i++)
    {
        char part[64];
        Format(part, sizeof(part), " {green}| {blue}%N {olive}%d", clients[i], stats[clients[i]]);
        StrCat(msg, sizeof(msg), part);
    }

    CPrintToChatAll("%s", msg);
}

public Action Cmd_Skeets(int client, int args)
{
    if (client > 0)
        PrintPersonalStat(client, g_sSkeetPath, "skeet", "skeet");
    return Plugin_Handled;
}

public Action Cmd_TopSkeets(int client, int args)
{
    if (client > 0)
        PrintTopDatabase(client, 1, g_sSkeetPath, "skeet",
            "      ٠•●☣ The best | Top 10 | Skeet ☣●•٠",
            "Skeets", "Skeets on the server", 10);
    return Plugin_Handled;
}

public Action Cmd_TopCrowns(int client, int args)
{
    if (client > 0)
        PrintTopDatabase(client, 1, g_sCrownPath, "crowns",
            "      ٠•●☣ The best | Top 5 | Witch ☣●•٠",
            "Witch's", "Witchs killed on the server", 5);
    return Plugin_Handled;
}

public Action Cmd_TopSmokers(int client, int args)
{
    if (client > 0)
        PrintTopDatabase(client, 1, g_sSmokePath, "pulls",
            "      ٠•●☣ The best | Top 6 | Smoker ☣●•٠",
            "Pulls", "Pulls on the server", 6);
    return Plugin_Handled;
}

void PrintPersonalStat(int client, const char[] path, const char[] key, const char[] label)
{
    KeyValues kv = new KeyValues("data");
    if (!kv.ImportFromFile(path))
    {
        CPrintToChat(client, "{default}No hay datos");
        delete kv;
        return;
    }

    char auth[64];
    if (!GetClientAuthId(client, AuthId_Steam2, auth, sizeof(auth)))
    {
        delete kv;
        return;
    }

    int value;
    if (kv.JumpToKey("data", false) && kv.JumpToKey(auth, false))
        value = kv.GetNum(key, 0);

    delete kv;

    if (value <= 0)
        CPrintToChat(client, "{default}No {blue}tienes {default}ningún {green}%s", label);
    else
        CPrintToChat(client, "{blue}Usted {default}ha hecho {green}%d %s", value, label);
}

int IncrementDatabaseStat(const char[] path, int client, const char[] statKey)
{
    if (!IsValidClient(client))
        return -1;

    char auth[64];
    if (!GetClientAuthId(client, AuthId_Steam2, auth, sizeof(auth)))
        return -1;

    KeyValues kv = new KeyValues("stats");
    kv.ImportFromFile(path);

    kv.JumpToKey("data", true);

    bool existed = kv.JumpToKey(auth, false);
    if (!existed)
    {
        kv.GoBack();
        kv.JumpToKey("info", true);
        kv.SetNum("count", kv.GetNum("count", 0) + 1);
        kv.GoBack();
        kv.JumpToKey("data", true);
        kv.JumpToKey(auth, true);
    }

    int value = kv.GetNum(statKey, 0) + 1;
    kv.SetNum(statKey, value);
    kv.SetString("name", g_sNick[client][0] ? g_sNick[client] : "Unnamed");

    kv.Rewind();
    kv.ExportToFile(path);
    delete kv;

    return value;
}

void PrintTopDatabase(int client, int method, const char[] path, const char[] statKey,
    const char[] title, const char[] rowLabel, const char[] totalLabel, int limit)
{
    KeyValues kv = new KeyValues("stats");
    if (!kv.ImportFromFile(path))
    {
        delete kv;
        return;
    }

    if (!kv.JumpToKey("data", false) || !kv.GotoFirstSubKey(false))
    {
        delete kv;
        return;
    }

    char names[128][MAX_NAME_LENGTH];
    int values[128];
    int count;
    int total;

    do
    {
        if (count >= sizeof(values))
            break;

        kv.GetString("name", names[count], sizeof(names[]), "Unnamed");
        values[count] = kv.GetNum(statKey, 0);
        total += values[count];
        count++;
    }
    while (kv.GotoNextKey(false));

    delete kv;

    for (int a = 0; a < count - 1; a++)
    {
        for (int b = a + 1; b < count; b++)
        {
            if (values[b] > values[a])
            {
                int iv = values[a];
                values[a] = values[b];
                values[b] = iv;

                char temp[MAX_NAME_LENGTH];
                strcopy(temp, sizeof(temp), names[a]);
                strcopy(names[a], sizeof(names[]), names[b]);
                strcopy(names[b], sizeof(names[]), temp);
            }
        }
    }

    if (count > limit)
        count = limit;

    Panel panel = new Panel();
    panel.SetTitle(title);
    panel.DrawText(" ");

    char line[128];
    for (int i = 0; i < count; i++)
    {
        Format(line, sizeof(line), "%s %d - Player %s", rowLabel, values[i], names[i]);
        panel.DrawText(line);
    }

    panel.DrawText(" ");
    Format(line, sizeof(line), "Total %d %s", total, totalLabel);
    panel.DrawText(line);
    panel.DrawText(" ");
    panel.DrawItem("Close");

    if (method == 1)
    {
        if (IsValidClient(client))
            panel.Send(client, PanelHandler, 60);
    }
    else
    {
        for (int i = 1; i <= MaxClients; i++)
            if (IsClientInGame(i) && !IsFakeClient(i))
                panel.Send(i, PanelHandler, 60);
    }

    delete panel;
}

public int PanelHandler(Menu menu, MenuAction action, int param1, int param2)
{
    return 0;
}

void Skeeted(int client)
{
    g_iTimerDeath[client] = 200;
    CreateTimer(0.1, Timer_AwardSkeet, GetClientUserId(client));
}

public Action Timer_AwardSkeet(Handle timer, any userid)
{
    int client = GetClientOfUserId(userid);
    if (!IsValidClient(client))
        return Plugin_Stop;

    g_iTimerDeath[client] -= 20;

    if (g_iTimerDeath[client] > 101)
    {
        EmitSoundToAll("player/orch_hit_Csharp_short.wav", client, SNDCHAN_AUTO, SNDLEVEL_NORMAL,
            SND_NOFLAGS, 1.0, g_iTimerDeath[client]);

        float delay = 1.3;
        switch (g_iTimerDeath[client])
        {
            case 120: delay = 1.1;
            case 140: delay = 0.8;
            case 160: delay = 0.5;
            case 180: delay = 0.3;
        }

        CreateTimer(delay, Timer_AwardSkeet, userid);
    }

    return Plugin_Stop;
}

void Crowned(int client)
{
    g_iTimerCrowned[client] = 60;
    CreateTimer(0.01, Timer_AwardCrown, GetClientUserId(client));
}

public Action Timer_AwardCrown(Handle timer, any userid)
{
    int client = GetClientOfUserId(userid);
    if (!IsValidClient(client))
        return Plugin_Stop;

    g_iTimerCrowned[client] += 20;

    if (g_iTimerCrowned[client] < 144)
    {
        EmitSoundToAll("player/orch_hit_Csharp_short.wav", client, SNDCHAN_AUTO, SNDLEVEL_NORMAL,
            SND_NOFLAGS, 1.0, g_iTimerCrowned[client]);
        CreateTimer(0.5, Timer_AwardCrown, userid);
    }

    return Plugin_Stop;
}

void Vocalize(int client)
{
    if (!IsValidAliveClient(client))
        return;

    char model[PLATFORM_MAX_PATH];
    GetEntPropString(client, Prop_Data, "m_ModelName", model, sizeof(model));

    int min, max;

    if (StrContains(model, "biker", false) != -1)       { min = 0;  max = 5;  }
    else if (StrContains(model, "manager", false) != -1){ min = 6;  max = 12; }
    else if (StrContains(model, "namvet", false) != -1) { min = 13; max = 20; }
    else if (StrContains(model, "teenangst", false) != -1 || StrContains(model, "teengirl", false) != -1)
                                                         { min = 21; max = 28; }
    else return;

    int scene = CreateEntityByName("instanced_scripted_scene");
    if (scene == -1)
        return;

    DispatchKeyValue(scene, "SceneFile", g_sVocalize[GetRandomInt(min, max)]);
    DispatchSpawn(scene);
    SetEntPropEnt(scene, Prop_Data, "m_hOwner", client);
    ActivateEntity(scene);
    AcceptEntityInput(scene, "Start", client, client);
}

int FindBestSkeetDamager(int victim)
{
    int best;
    int bestDamage;

    for (int i = 1; i <= MaxClients; i++)
    {
        if (IsClientInGame(i) && GetClientTeam(i) == TEAM_SURVIVOR && g_iDamage[victim][i] > bestDamage)
        {
            best = i;
            bestDamage = g_iDamage[victim][i];
        }
    }

    return best;
}

int FindWitchStarter()
{
    for (int i = 1; i <= MaxClients; i++)
    {
        if (IsValidClient(i) && GetClientTeam(i) == TEAM_SURVIVOR && g_iWitchTarget[i] > 0)
            return i;
    }
    return 0;
}

int CountPouncedSurvivors()
{
    int count;
    for (int i = 1; i <= MaxClients; i++)
        if (IsValidAliveClient(i) && GetClientTeam(i) == TEAM_SURVIVOR && HasValidEnt(i, "m_pounceAttacker"))
            count++;
    return count;
}

int CountSmokedSurvivors()
{
    int count;
    for (int i = 1; i <= MaxClients; i++)
        if (IsValidAliveClient(i) && GetClientTeam(i) == TEAM_SURVIVOR && HasValidEnt(i, "m_tongueOwner"))
            count++;
    return count;
}

int GetTotalSurvivors()
{
    int count;
    for (int i = 1; i <= MaxClients; i++)
        if (IsClientInGame(i) && GetClientTeam(i) == TEAM_SURVIVOR)
            count++;
    return count;
}

bool DoestCount(int client)
{
    return IsValidClient(client) && GetClientTeam(client) == TEAM_SURVIVOR;
}

bool HasValidEnt(int client, const char[] prop)
{
    return GetEntPropEnt(client, Prop_Send, prop) > 0;
}

bool IsGrounded(int client)
{
    return (GetEntityFlags(client) & FL_ONGROUND) != 0;
}

bool IsPlayerHunter(int client)
{
    return IsValidClient(client)
        && GetClientTeam(client) == TEAM_INFECTED
        && GetEntProp(client, Prop_Send, "m_zombieClass") == ZC_HUNTER;
}

bool IsTank(int client)
{
    return IsValidClient(client)
        && GetClientTeam(client) == TEAM_INFECTED
        && GetEntProp(client, Prop_Send, "m_zombieClass") == ZC_TANK;
}

bool IsWitch(int entity)
{
    if (entity <= MaxClients || !IsValidEntity(entity))
        return false;

    char classname[32];
    GetEntityClassname(entity, classname, sizeof(classname));
    return StrEqual(classname, "witch");
}

bool IsValidClient(int client)
{
    return client > 0 && client <= MaxClients && IsClientInGame(client);
}

bool IsValidAliveClient(int client)
{
    return IsValidClient(client) && IsPlayerAlive(client);
}

bool IsAcceptableWeapon(const char[] weapon)
{
    static const char weapons[][] =
    {
        "weapon_autoshotgun", "weapon_pumpshotgun", "weapon_smg",
        "weapon_sniper_military", "weapon_sniper_awp", "weapon_rifle_m60",
        "weapon_rifle_desert", "weapon_rifle_ak47", "weapon_rifle_sg552",
        "weapon_shotgun_chrome", "weapon_shotgun_spas", "weapon_smg_silenced",
        "weapon_smg_mp5", "weapon_pistol_magnum", "weapon_grenade_launcher",
        "weapon_rifle", "weapon_hunting_rifle", "weapon_pistol"
    };

    for (int i = 0; i < sizeof(weapons); i++)
        if (StrEqual(weapon, weapons[i]))
            return true;

    return false;
}

void EnableFriendlyFireHook()
{
    for (int i = 1; i <= MaxClients; i++)
    {
        if (IsValidClient(i))
        {
            SDKUnhook(i, SDKHook_OnTakeDamage, OnTakeDamageSurvivor);
            SDKHook(i, SDKHook_OnTakeDamage, OnTakeDamageSurvivor);
        }
    }
}

void DisableFriendlyFireHook()
{
    for (int i = 1; i <= MaxClients; i++)
        if (IsValidClient(i))
            SDKUnhook(i, SDKHook_OnTakeDamage, OnTakeDamageSurvivor);
}

void ClearHunterDamage(int client)
{
    if (client <= 0 || client > MaxClients)
        return;

    for (int i = 1; i <= MaxClients; i++)
    {
        g_iDamageDealt[client][i] = 0;
        g_iShotsDealt[client][i] = 0;
        g_bShotCounted[client][i] = false;
    }
}

void ClearSkeetDamage(int client)
{
    if (client <= 0 || client > MaxClients)
        return;

    for (int i = 1; i <= MaxClients; i++)
        g_iDamage[client][i] = 0;
}

void ClearSkeetCounter()
{
    g_bSkeetsPrinted = false;
    for (int i = 1; i <= MaxClients; i++)
        g_iSkeets[i] = 0;
}

void ClearKillsCounter()
{
    g_bFragsPrinted = false;
    for (int i = 1; i <= MaxClients; i++)
        g_iKills[i] = 0;
}

void ResetWitchStats()
{
    g_iWitchDamageTotal = 0;
    for (int i = 1; i <= MaxClients; i++)
    {
        g_iWitchDamage[i] = 0;
        g_iWitchTarget[i] = 0;
        g_iWitchShots[i] = 0;
    }
}

void ResetRoundStats(int client)
{
    g_iSkeets[client] = 0;
    g_iKills[client] = 0;
    g_iWitchDamage[client] = 0;
    g_iWitchTarget[client] = 0;
    g_iWitchShots[client] = 0;
}

void ResetClient(int client)
{
    if (client <= 0 || client > MaxClients)
        return;

    ResetRoundStats(client);
    ClearHunterDamage(client);
    ClearSkeetDamage(client);
    g_bFullSkeet[client] = false;
    g_bIsPouncing[client] = false;
    g_sNick[client][0] = '\0';
}

bool IsFirstMapIntro()
{
    char map[128];
    GetCurrentMap(map, sizeof(map));

    return StrEqual(map, "l4d_vs_airport01_greenhouse")
        || StrEqual(map, "l4d_vs_farm0101_hilltop")
        || StrEqual(map, "l4d_vs_smalltown01_caves");
}

void RemoveLegacyParticles()
{
    static const char blocked[][] =
    {
        "env_fire_large", "smoke_window", "env_fire_medium", "runway_lights",
        "fire_window", "burning_city_effect", "Moths", "fog_volume_1024_512",
        "steam_manhole", "roaches_few", "roaches_many", "fire_barrel_big",
        "paper_streets", "env_fire_large_smoke", "roaches_lot", "smoke_campfire",
        "fog_lowpatch", "Fireflies", "leaves", "Fireflies_Cornfield",
        "leaves_blow_horizontal_1", "drainagepipe_short", "cistern_drips",
        "rain_stream_04", "smokestack", "burning_wood_02", "rain_puddle_ripples",
        "fx_puddles", "crows_flyaway", "sunrise", "skyscraper_drips_h",
        "rain_stream_01", "rain_stream_02", "fog_volume_1024_128", "steam_long",
        "greenhouse_dust", "Flies", "fire_tanker"
    };

    int entity = -1;
    while ((entity = FindEntityByClassname(entity, "info_particle_system")) != -1)
    {
        char effect[64];
        GetEntPropString(entity, Prop_Data, "m_iszEffectName", effect, sizeof(effect));

        for (int i = 0; i < sizeof(blocked); i++)
        {
            if (StrEqual(effect, blocked[i]))
            {
                AcceptEntityInput(entity, "Stop");
                AcceptEntityInput(entity, "Kill");
                break;
            }
        }
    }
}

void LogActions(const char[] text)
{
    char date[32], path[PLATFORM_MAX_PATH];
    FormatTime(date, sizeof(date), "%Y-%m-%d");
    Format(path, sizeof(path), "%s/%s.log", g_sLogDir, date);
    LogToFileEx(path, "%s", text);
}

