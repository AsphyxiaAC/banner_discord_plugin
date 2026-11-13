#pragma semicolon 1
#pragma newdecls required
#include <sourcemod>
#include <sdktools>
#include <sdkhooks>
#include <sdktools_tempents_stocks>
#include <left4dhooks>
native void Comunidad_RefugioHUD(const char[] text,float duration);
#define FUSE_FRAME_POINTS 21
#define FUSE_PATH_POINTS 25
#define FUSE_SEGMENTS (FUSE_PATH_POINTS - 1)
public APLRes AskPluginLoad2(Handle myself,bool late,char[] error,int maxlen)
{
    MarkNativeAsOptional("Comunidad_RefugioHUD");
    MarkNativeAsOptional("L4D_GetCheckpointFirst");
    MarkNativeAsOptional("L4D_GetCheckpointLast");
    MarkNativeAsOptional("L4D_IsMissionFinalMap");
    MarkNativeAsOptional("L4D_IsPositionInLastCheckpoint");
    return APLRes_Success;
}
public Plugin myinfo={name="bomba de refugio",author="Alex Alcalá",description="La puerta B del refugio final requiere una pipe bomb y cuenta regresiva.",version="3.9"};
int g_Preview[2]={INVALID_ENT_REFERENCE,...};
int g_DoorGlow[5];
int g_Door=INVALID_ENT_REFERENCE,g_Bomb=INVALID_ENT_REFERENCE,g_Hint=INVALID_ENT_REFERENCE,g_Supply[3]={INVALID_ENT_REFERENCE,...};
int g_Light=INVALID_ENT_REFERENCE;
int g_FuseGlowSprite,g_FuseCable[FUSE_PATH_POINTS]={INVALID_ENT_REFERENCE,...};
int g_FuseCableSerial;
bool g_Armed,g_Open,g_MapActive,g_Held[MAXPLAYERS+1];
bool g_AwaitingRoundRestart;
bool g_SupplyReady;
float g_NextSupplyAttempt;
int g_SupplyAttempts;
int g_LastCountdown=-1;
float g_EntryDeadline;
bool g_Sealed;
float g_Detonation,g_FuseStart,g_FuseDuration;
ConVar g_Seconds,g_EntrySeconds,g_Scale,g_Damage;
public void OnPluginStart()
{
    g_Seconds=CreateConVar("comunidad_bomba_refugio_segundos","20","Segundos de la carga del refugio en todos los mapas con refugio final.",FCVAR_NOTIFY,true,3.0,true,30.0);
    g_EntrySeconds=CreateConVar("comunidad_bomba_refugio_entrada_segundos","20","Segundos para que los supervivientes vuelvan al refugio tras abrirse la salida.",FCVAR_NOTIFY,true,5.0,true,120.0);
    g_Scale=CreateConVar("comunidad_bomba_refugio_tamano","1.0","Escala visual; 1 es el tamano original.",FCVAR_NOTIFY,true,1.0,true,5.0);
    g_Damage=CreateConVar("comunidad_bomba_refugio_dano","50","Dano fijo a jugadores vivos a 300 unidades o menos de la carga, sin sumar dano visual.",FCVAR_NOTIFY,true,0.0,true,500.0);
    HookEvent("round_start",RoundStart,EventHookMode_PostNoCopy);
    HookEvent("mission_lost",MissionLost,EventHookMode_PostNoCopy);
    AutoExecConfig(true,"comunidad_bomba_refugio");
    HookEntityOutput("prop_door_rotating_checkpoint","OnFullyOpen",EntryDoorOpened);
    RegAdminCmd("sm_bomba_estado",BombStatus,ADMFLAG_GENERIC,"Comprueba la version, escala y suministros del refugio.");
    RegAdminCmd("sm_bomba_menu",BombMenuCommand,ADMFLAG_GENERIC,"Abre el menú de configuración de tiempos de la puerta del refugio.");
    RegAdminCmd("sm_brefugio",BombMenuCommand,ADMFLAG_GENERIC,"Abre el menú de configuración de tiempos de la puerta del refugio.");
    CreateTimer(0.25,Watch,_,TIMER_REPEAT);
}
public void OnMapStart()
{
    g_MapActive=true;
    g_NextSupplyAttempt=0.0;g_SupplyAttempts=0;
    g_EntryDeadline=0.0;g_Sealed=false;g_FuseStart=0.0;g_FuseDuration=0.0;
    g_Preview[0]=g_Preview[1]=INVALID_ENT_REFERENCE;
    g_Door=g_Bomb=g_Hint=g_Light=INVALID_ENT_REFERENCE;for(int i=0;i<3;i++)g_Supply[i]=INVALID_ENT_REFERENCE;g_Armed=false;g_Open=false;g_SupplyReady=false;g_LastCountdown=-1;
    for(int i=0;i<FUSE_PATH_POINTS;i++)g_FuseCable[i]=INVALID_ENT_REFERENCE;
    g_AwaitingRoundRestart=false;
    PrecacheModel("models/w_models/weapons/w_eq_pipebomb.mdl",true);
    PrecacheModel("cable/cable.vmt",true);
    g_FuseGlowSprite=PrecacheModel("materials/sprites/glow01.vmt",true);
    PrecacheSound("weapons/hegrenade/explode5.wav",true);
    for(int c=1;c<=MaxClients;c++)g_Held[c]=false;
}
public void OnMapEnd(){g_MapActive=false;}
public void OnPluginEnd()
{
    int door=EntRefToEntIndex(g_Door);
    if(door!=INVALID_ENT_REFERENCE && IsValidEntity(door)){SDKUnhook(door,SDKHook_Use,BlockUse);AcceptEntityInput(door,"Unlock");RestoreDoorGlow(door);}
    // No llamar al HUD compartido al descargar este plugin: su proveedor puede
    // estar pausado durante una recarga. El hint activo se extingue solo.
    Cleanup(g_Preview[0]);Cleanup(g_Preview[1]);
    Cleanup(g_Bomb);Cleanup(g_Hint);Cleanup(g_Light);CleanupFuseCable();for(int i=0;i<3;i++)Cleanup(g_Supply[i]);
}
public void RoundStart(Event event,const char[] name,bool noBroadcast)
{
    g_AwaitingRoundRestart=false;
    ResetBombState();
}
public void MissionLost(Event event,const char[] name,bool noBroadcast)
{
    ResetBombState();
    g_AwaitingRoundRestart=true;
}
void ResetBombState()
{
    g_NextSupplyAttempt=0.0;g_SupplyAttempts=0;
    g_EntryDeadline=0.0;g_Sealed=false;g_FuseStart=0.0;g_FuseDuration=0.0;
    int door=EntRefToEntIndex(g_Door);
    if(door!=INVALID_ENT_REFERENCE && IsValidEntity(door)){SDKUnhook(door,SDKHook_Use,BlockUse);RestoreDoorGlow(door);}
    Cleanup(g_Preview[0]);Cleanup(g_Preview[1]);ShowRefugeHUD("",0.0);
    Cleanup(g_Bomb);Cleanup(g_Hint);Cleanup(g_Light);CleanupFuseCable();for(int i=0;i<3;i++)Cleanup(g_Supply[i]);g_Door=INVALID_ENT_REFERENCE;g_Armed=false;g_Open=false;g_SupplyReady=false;g_LastCountdown=-1;
    for(int c=1;c<=MaxClients;c++)g_Held[c]=false;
}
void Cleanup(int &ref)
{
    int entity=EntRefToEntIndex(ref);if(entity!=INVALID_ENT_REFERENCE && IsValidEntity(entity))RemoveEntity(entity);ref=INVALID_ENT_REFERENCE;
}
public Action BlockUse(int entity,int activator,int caller,UseType type,float value)
{
    if((!g_Open || g_Sealed) && EntIndexToEntRef(entity)==g_Door)return Plugin_Handled;return Plugin_Continue;
}
public Action Watch(Handle timer)
{
    if(!g_MapActive || g_AwaitingRoundRestart)return Plugin_Continue;
    int door=EntRefToEntIndex(g_Door);
    if(g_Open)
    {
        if(door!=INVALID_ENT_REFERENCE && IsValidEntity(door))WatchEntry(door);
        return Plugin_Continue;
    }
    if(door==INVALID_ENT_REFERENCE || !IsValidEntity(door))
    {
        // La puerta B es la salida del refugio al final del capítulo. No usar
        // el primer checkpoint: ése pertenece a la preparación independiente A.
        door=FindFinalRefugeDoor();
        if(door<=MaxClients || !IsValidEntity(door))return Plugin_Continue;
        g_Door=EntIndexToEntRef(door);SDKHook(door,SDKHook_Use,BlockUse);
        CaptureDoorGlow(door);
        AcceptEntityInput(door,"Close");AcceptEntityInput(door,"Lock");
        CreateHint(door);CreateSilhouette(door);
        char doorName[64];GetEntPropString(door,Prop_Data,"m_iName",doorName,sizeof(doorName));
        LogMessage("Bomba v3.8: puerta B del refugio final bloqueada, entidad %d (%s), HammerID %d, flags %d, escala %.1f, dano %.0f.",door,doorName,GetEntProp(door,Prop_Data,"m_iHammerID"),DoorFlags(door),g_Scale.FloatValue,g_Damage.FloatValue);
    }
    // Ni los bots ni otros scripts deben abrirla antes de la detonación.
    {
        if(HasEntProp(door,Prop_Data,"m_bLocked"))SetEntProp(door,Prop_Data,"m_bLocked",1);
        if(HasEntProp(door,Prop_Data,"m_eDoorState") && GetEntProp(door,Prop_Data,"m_eDoorState")!=0)AcceptEntityInput(door,"Close");
    }
    // Los suministros nacen al inicio, sin esperar a que llegue un jugador.
    // Esperar al cierre real para no trazar desde una puerta aún abierta.
    if(!g_SupplyReady && GetGameTime()>=g_NextSupplyAttempt
        && (!HasEntProp(door,Prop_Data,"m_eDoorState") || GetEntProp(door,Prop_Data,"m_eDoorState")==0))
    {g_NextSupplyAttempt=GetGameTime()+5.0;CreateSupply(door);}
    RainbowGlow(door,false);
    if(g_Armed)
    {
        float remaining=g_Detonation-GetGameTime();
        int bomb=EntRefToEntIndex(g_Bomb);
        if(bomb!=INVALID_ENT_REFERENCE && IsValidEntity(bomb))
        {
            ApplyBombVisuals(bomb);
            DrawFuse(door,bomb);
        }
        if(remaining<=0.0){Detonate(door);return Plugin_Continue;}
        int seconds=RoundToCeil(remaining);
        char text[128];Format(text,sizeof(text),"BOMBA COLOCADA\nEXPLOTA EN %d SEGUNDOS\n¡ALÉJENSE DE LA PUERTA!",seconds);
        ShowRefugeHUD(text,0.75);
        if(seconds!=g_LastCountdown)
        {
            g_LastCountdown=seconds;
            if(seconds==g_Seconds.IntValue || seconds==5 || seconds<=3)PrintToChatAll("\x04[Refugio]\x01 La bomba explota en \x03%d\x01 segundos.",seconds);
        }
    }
    else
    {
        // Una puerta puede empezar abierta: seguir su centro mientras termina
        // de cerrarse, en vez de dejar la silueta en su posición inicial.
        UpdateSilhouette(door);
        for(int i=0;i<2;i++)
        {
            int preview=EntRefToEntIndex(g_Preview[i]);
            if(preview>MaxClients && IsValidEntity(preview))ApplyBombVisuals(preview);
        }
        float pos[3],player[3];DoorCenter(door,pos);
        bool nearby=false;
        for(int c=1;c<=MaxClients;c++)if(IsClientInGame(c) && !IsFakeClient(c) && GetClientTeam(c)==2 && IsPlayerAlive(c))
        {GetClientAbsOrigin(c,player);if(GetVectorDistance(pos,player)<700.0)nearby=true;}
        if(nearby)ShowRefugeHUD("REFUGIO BLOQUEADO\nEquipa una PIPE BOMB\ny pulsa E en la silueta de la puerta",0.75);
    }
    return Plugin_Continue;
}
int FindFinalRefugeDoor()
{
    // En los mapas de rescate no hay una puerta B de transición: no permitir
    // que una puerta de inicio se confunda con la salida del refugio.
    if(GetFeatureStatus(FeatureType_Native,"L4D_IsMissionFinalMap")==FeatureStatus_Available
        && L4D_IsMissionFinalMap())return -1;

    int first=-1,last=-1;
    if(GetFeatureStatus(FeatureType_Native,"L4D_GetCheckpointFirst")==FeatureStatus_Available)first=L4D_GetCheckpointFirst();
    if(GetFeatureStatus(FeatureType_Native,"L4D_GetCheckpointLast")==FeatureStatus_Available)last=L4D_GetCheckpointLast();
    bool hasLastPosition=GetFeatureStatus(FeatureType_Native,"L4D_IsPositionInLastCheckpoint")==FeatureStatus_Available;

    char map[64];GetCurrentMap(map,sizeof(map));
    int area=-1,bestDoor=-1;float bestDistance=400.0*400.0;
    while((area=FindEntityByClassname(area,"info_changelevel"))!=-1)
    {
        // Ignorar triggers de retorno/cambio de unidad y los que apuntan al
        // mismo mapa: no describen la salida B del capítulo actual.
        if(HasEntProp(area,Prop_Data,"m_spawnflags") && (GetEntProp(area,Prop_Data,"m_spawnflags")&2))continue;
        char nextMap[64];
        if(HasEntProp(area,Prop_Data,"m_mapName"))
        {GetEntPropString(area,Prop_Data,"m_mapName",nextMap,sizeof(nextMap));if(StrEqual(nextMap,map,false))continue;}
        if(!HasEntProp(area,Prop_Send,"m_vecMins") || !HasEntProp(area,Prop_Send,"m_vecMaxs"))continue;
        float origin[3],mins[3],maxs[3];GetEntPropVector(area,Prop_Data,"m_vecAbsOrigin",origin);
        GetEntPropVector(area,Prop_Send,"m_vecMins",mins);GetEntPropVector(area,Prop_Send,"m_vecMaxs",maxs);
        int candidate=-1;
        while((candidate=FindEntityByClassname(candidate,"prop_door_rotating_checkpoint"))!=-1)
        {
            if(!UsableCheckpointDoor(candidate))continue;
            // A (la puerta de inicio) nunca puede ser B. Aceptar sólo la
            // puerta que Left4DHooks identifica como último checkpoint; como
            // respaldo, exigir que esté físicamente en ese checkpoint.
            if(candidate==first)continue;
            float center[3];DoorCenter(candidate,center);
            if(last>MaxClients && IsValidEntity(last) && candidate!=last)continue;
            if((last<=MaxClients || !IsValidEntity(last))
                && (!hasLastPosition || !L4D_IsPositionInLastCheckpoint(center)))continue;
            float distance=0.0;
            for(int axis=0;axis<3;axis++)
            {
                float low=origin[axis]+mins[axis],high=origin[axis]+maxs[axis],delta=0.0;
                if(center[axis]<low)delta=low-center[axis];else if(center[axis]>high)delta=center[axis]-high;
                distance+=delta*delta;
            }
            if(distance<bestDistance){bestDistance=distance;bestDoor=candidate;}
        }
    }
    if(bestDoor!=-1)return bestDoor;

    // Respaldo sólo para campañas que disparan la transición desde scripts:
    // última puerta válida, siempre que sea distinta de la puerta inicial A.
    return last>MaxClients && IsValidEntity(last) && UsableCheckpointDoor(last) && last!=first ? last : -1;
}
int DoorFlags(int door)
{
    if(HasEntProp(door,Prop_Send,"m_spawnflags"))return GetEntProp(door,Prop_Send,"m_spawnflags");
    return HasEntProp(door,Prop_Data,"m_spawnflags")?GetEntProp(door,Prop_Data,"m_spawnflags"):0;
}
bool UsableCheckpointDoor(int door)
{
    return door>MaxClients && IsValidEntity(door) && !(DoorFlags(door)&32768);
}
bool IsInLastCheckpoint(float position[3])
{
    return GetFeatureStatus(FeatureType_Native,"L4D_IsPositionInLastCheckpoint")==FeatureStatus_Available
        && L4D_IsPositionInLastCheckpoint(position);
}
void DoorCenter(int door,float pos[3])
{
    // El motor conoce la transformación y el tipo de bounds de cada modelo.
    // No rotar manualmente una caja que ya puede estar alineada al mundo.
    L4D_GetEntityWorldSpaceCenter(door,pos);
}
void ChargePose(int door,int side,float pos[3],float rot[3])
{
    float hinge[3],width[3],normal[3];DoorCenter(door,pos);
    GetEntPropVector(door,Prop_Data,"m_vecAbsOrigin",hinge);
    GetEntPropVector(door,Prop_Data,"m_angAbsRotation",rot);
    SubtractVectors(pos,hinge,width);width[2]=0.0;
    if(GetVectorLength(width)>1.0)
    {
        NormalizeVector(width,width);
        // Perpendicular al plano de la puerta, no a un eje supuesto del modelo.
        normal[0]=-width[1];normal[1]=width[0];normal[2]=0.0;
    }
    else GetAngleVectors(rot,normal,NULL_VECTOR,NULL_VECTOR);
    // Buscar la superficie real de cada cara. El origen está en la bisagra
    // y un desplazamiento fijo grande dejaba la carga flotando junto al marco.
    float direction=side==0?-1.0:1.0;
    float start[3],end[3];
    for(int a=0;a<3;a++)
    {start[a]=pos[a]+normal[a]*direction*96.0;end[a]=pos[a]-normal[a]*direction*96.0;}
    Handle trace=TR_TraceRayFilterEx(start,end,MASK_SOLID,RayType_EndPoint,ChargeDoorTraceFilter,door);
    if(TR_DidHit(trace) && !TR_StartSolid(trace) && TR_GetEntityIndex(trace)==door)
    {
        TR_GetEndPosition(pos,trace);
        TR_GetPlaneNormal(trace,normal);
        // Separación mínima para evitar que la silueta atraviese el metal.
        for(int a=0;a<3;a++)pos[a]+=normal[a]*2.0;
    }
    else for(int a=0;a<3;a++)pos[a]+=normal[a]*direction*4.0;
    delete trace;
}
public bool ChargeDoorTraceFilter(int entity,int mask,any door){return entity==door;}
void CreateHint(int door)
{
    int hint=CreateEntityByName("env_instructor_hint");if(hint==-1)return;
    char name[64];GetEntPropString(door,Prop_Data,"m_iName",name,sizeof(name));
    if(!name[0]){strcopy(name,sizeof(name),"comunidad_refugio_final");DispatchKeyValue(door,"targetname",name);}
    char caption[256];Format(caption,sizeof(caption),"REFUGIO BLOQUEADO: toma una pipe bomb, equípala y pulsa E en la puerta. Aléjate: explota en %d segundos.",g_Seconds.IntValue);
    DispatchKeyValue(hint,"hint_target",name);DispatchKeyValue(hint,"hint_caption",caption);
    DispatchKeyValue(hint,"hint_icon_onscreen","icon_use");DispatchKeyValue(hint,"hint_icon_offscreen","icon_alert");
    DispatchKeyValue(hint,"hint_range","900");DispatchKeyValue(hint,"hint_timeout","0");DispatchKeyValue(hint,"hint_forcecaption","1");
    DispatchSpawn(hint);AcceptEntityInput(hint,"ShowHint");g_Hint=hint<0?hint:EntIndexToEntRef(hint);
}
void CreateSupply(int door)
{
    float pos[3],player[3],approach[3];DoorCenter(door,pos);
    int closest=0;float best=900.0;
    // La direccion de llegada identifica el exterior; evita suministros tras la puerta.
    for(int pass=0;pass<2 && !closest;pass++)
    for(int c=1;c<=MaxClients;c++)if(IsClientInGame(c) && GetClientTeam(c)==2 && IsPlayerAlive(c) && !L4D_IsInLastCheckpoint(c) && (pass==1 || !IsFakeClient(c)))
    {
        GetClientAbsOrigin(c,player);float dist=GetVectorDistance(pos,player);
        if(dist<best){best=dist;closest=c;approach=player;}
    }
    if(closest){SubtractVectors(approach,pos,approach);approach[2]=0.0;}
    else
    {
        // Ambas caras de la puerta se evalúan contra la zona NAV final.
        // No depender de la ubicación de los jugadores al iniciar el mapa.
        float hinge[3],width[3],rot[3];GetEntPropVector(door,Prop_Data,"m_vecAbsOrigin",hinge);
        SubtractVectors(pos,hinge,width);width[2]=0.0;
        if(GetVectorLength(width)>1.0){approach[0]=-width[1];approach[1]=width[0];approach[2]=0.0;}
        else{GetEntPropVector(door,Prop_Data,"m_angAbsRotation",rot);GetAngleVectors(rot,approach,NULL_VECTOR,NULL_VECTOR);approach[2]=0.0;}
    }
    if(GetVectorLength(approach)<1.0)return;
    NormalizeVector(approach,approach);
    float base=ArcTangent2(approach[1],approach[0]);
    static const float offsets[9]={0.0,-0.40,0.40,-0.75,0.75,-1.0,1.0,-1.25,1.25};
    float placed[3][3];int count=0;int retained[3]={INVALID_ENT_REFERENCE,...};
    for(int i=0;i<3;i++)if(EntRefToEntIndex(g_Supply[i])!=INVALID_ENT_REFERENCE)
    {int item=EntRefToEntIndex(g_Supply[i]);GetEntPropVector(item,Prop_Data,"m_vecAbsOrigin",placed[count]);retained[count++]=g_Supply[i];}
    for(int i=0;i<3;i++)g_Supply[i]=retained[i];
    for(int trial=0;trial<54 && count<3;trial++)
    {
        float spawn[3],end[3];float angle=base+offsets[trial%9]+(trial>=27?FLOAT_PI:0.0);float radius=197.0+float((trial%27)/9)*20.0;
        spawn[0]=pos[0]+Cosine(angle)*radius;spawn[1]=pos[1]+Sine(angle)*radius;spawn[2]=pos[2];
        Handle path=TR_TraceRayFilterEx(pos,spawn,MASK_SOLID_BRUSHONLY,RayType_EndPoint,SupplyTraceFilter,door);
        bool blocked=TR_DidHit(path) || TR_StartSolid(path);delete path;if(blocked)continue;
        end=spawn;end[2]-=256.0;
        Handle trace=TR_TraceRayFilterEx(spawn,end,MASK_SOLID_BRUSHONLY,RayType_EndPoint,SupplyTraceFilter,door);
        if(!TR_DidHit(trace) || TR_StartSolid(trace)){delete trace;continue;}
        float normal[3];TR_GetEndPosition(spawn,trace);TR_GetPlaneNormal(trace,normal);delete trace;spawn[2]+=6.0;
        if(normal[2]<0.7 || IsInLastCheckpoint(spawn))continue;
        // Nunca colocar en el vacío, tras una pared ni dentro de otro objeto.
        if(L4D_GetNearestNavArea(spawn,80.0,false,true,true)==0)continue;
        float mins[3]={-8.0,-8.0,0.0},maxs[3]={8.0,8.0,20.0};
        trace=TR_TraceHullFilterEx(spawn,spawn,mins,maxs,MASK_SOLID,SupplyTraceFilter,door);
        blocked=TR_DidHit(trace) || TR_StartSolid(trace);delete trace;if(blocked)continue;
        bool overlap=false;for(int j=0;j<count;j++)if(GetVectorDistance(spawn,placed[j])<48.0)overlap=true;
        if(overlap || FloatAbs(spawn[2]-pos[2])>150.0)continue;
        int supply=CreateEntityByName("weapon_pipe_bomb_spawn");if(supply==-1)continue;
        DispatchKeyValueVector(supply,"origin",spawn);DispatchKeyValue(supply,"count","1");DispatchKeyValue(supply,"spawnflags","2");
        DispatchKeyValue(supply,"targetname","refugio_b_pipebomb_suministro");
        if(!DispatchSpawn(supply)){RemoveEntity(supply);continue;}
        g_Supply[count]=EntIndexToEntRef(supply);placed[count]=spawn;count++;
        LogMessage("Pipe bomb %d/3 cerca del refugio: %.1f %.1f %.1f.",count,spawn[0],spawn[1],spawn[2]);
    }
    g_SupplyReady=count==3;
    g_SupplyAttempts++;
    if(!g_SupplyReady && g_SupplyAttempts==6)LogError("Refugio B: sólo %d/3 pipe bombs; falta suelo/NAV libre a unos 5 metros. Usa sm_bomba_estado para revisar el mapa.",count);
}
public bool SupplyTraceFilter(int entity,int mask,any door){return entity!=door && (entity==0 || entity>MaxClients);}
void ApplyBombVisuals(int bomb)
{
    if(HasEntProp(bomb,Prop_Send,"m_flModelScale"))SetEntPropFloat(bomb,Prop_Send,"m_flModelScale",g_Scale.FloatValue);
    RainbowGlow(bomb,true);
}
void RainbowGlow(int bomb,bool tint)
{
    float phase=GetGameTime()*2.0;
    int red=RainbowChannel(phase),green=RainbowChannel(phase+2.0943951),blue=RainbowChannel(phase+4.1887902);
    if(tint)SetEntityRenderColor(bomb,red,green,blue,255);
    if(HasEntProp(bomb,Prop_Send,"m_iGlowType"))
    {
        AcceptEntityInput(bomb,"StartGlowing");
        SetEntProp(bomb,Prop_Send,"m_iGlowType",3);
        SetEntProp(bomb,Prop_Send,"m_glowColorOverride",red+(green<<8)+(blue<<16));
        SetEntProp(bomb,Prop_Send,"m_nGlowRange",1500);
        if(HasEntProp(bomb,Prop_Send,"m_nGlowRangeMin"))SetEntProp(bomb,Prop_Send,"m_nGlowRangeMin",0);
        if(HasEntProp(bomb,Prop_Send,"m_bGlowEnabled"))SetEntProp(bomb,Prop_Send,"m_bGlowEnabled",1);
    }
}
int RainbowChannel(float phase)
{
    return RoundToNearest(127.5+127.5*Sine(phase));
}
void DrawFuse(int door,int bomb)
{
    float points[FUSE_PATH_POINTS][3];BuildFusePath(door,bomb,points);
    // La cuerda real se crea con move_rope/keyframe_rope al colocar la carga.
    // Este timer sólo desplaza una chispa por el recorrido; aquí no hay beam.
    float lengths[FUSE_SEGMENTS],totalLength=0.0;
    for(int segment=0;segment<FUSE_SEGMENTS;segment++)
    {
        float delta[3];SubtractVectors(points[segment+1],points[segment],delta);
        lengths[segment]=GetVectorLength(delta);totalLength+=lengths[segment];
    }
    if(totalLength<=0.0)return;
    float progress=(GetGameTime()-g_FuseStart)/g_FuseDuration;
    if(progress<0.0)progress=0.0;else if(progress>1.0)progress=1.0;
    float distance=totalLength*progress,head[3],direction[3];
    PositionAlongFuse(points,lengths,totalLength,distance,head,direction);
    // Destellos cortos y pegados al recorrido: una chispa viaja por el cable,
    // sin esos chorros largos que antes salían disparados fuera del marco.
    TE_SetupSparks(head,direction,2,1);TE_SendToAll();
    float sparkPos[3],sparkDirection[3];
    for(int trail=1;trail<=4;trail++)
    {
        float backDistance=distance-float(trail)*15.0;
        if(backDistance<0.0)break;
        PositionAlongFuse(points,lengths,totalLength,backDistance,sparkPos,sparkDirection);
        TE_SetupSparks(sparkPos,sparkDirection,1,1);TE_SendToAll();
        if(g_FuseGlowSprite>0){TE_SetupGlowSprite(sparkPos,g_FuseGlowSprite,0.08,0.7,70);TE_SendToAll();}
    }
    if(g_FuseGlowSprite>0){TE_SetupGlowSprite(head,g_FuseGlowSprite,0.1,1.8,110);TE_SendToAll();}
}
void PositionAlongFuse(float points[FUSE_PATH_POINTS][3],float lengths[FUSE_SEGMENTS],float totalLength,float distance,float position[3],float direction[3])
{
    if(distance<0.0)distance=0.0;else if(distance>totalLength)distance=totalLength;
    float walked=0.0;int segment=FUSE_SEGMENTS-1;float fraction=1.0;
    for(int i=0;i<FUSE_SEGMENTS;i++)
    {
        if(distance<=walked+lengths[i] || i==FUSE_SEGMENTS-1)
        {segment=i;fraction=lengths[i]>0.001?(distance-walked)/lengths[i]:1.0;break;}
        walked+=lengths[i];
    }
    if(fraction<0.0)fraction=0.0;else if(fraction>1.0)fraction=1.0;
    for(int axis=0;axis<3;axis++)
    {
        direction[axis]=points[segment+1][axis]-points[segment][axis];
        position[axis]=points[segment][axis]+direction[axis]*fraction;
    }
    NormalizeVector(direction,direction);
}
void CreateFuseCable(int door,int bomb)
{
    CleanupFuseCable();
    float points[FUSE_PATH_POINTS][3];BuildFusePath(door,bomb,points);
    int cable[FUSE_PATH_POINTS];char names[FUSE_PATH_POINTS][64];int serial=++g_FuseCableSerial;
    for(int i=0;i<FUSE_PATH_POINTS;i++)
    {
        cable[i]=CreateEntityByName(i==0?"move_rope":"keyframe_rope");
        if(cable[i]==-1)
        {
            for(int j=0;j<i;j++)if(IsValidEntity(cable[j]))RemoveEntity(cable[j]);
            LogError("Refugio: no se pudo crear el cable de mecha (punto %d/%d).",i+1,FUSE_PATH_POINTS);
            return;
        }
        Format(names[i],sizeof(names[]),"comunidad_bomba_cable_%d_%d",serial,i);
        DispatchKeyValue(cable[i],"targetname",names[i]);
        if(i<FUSE_PATH_POINTS-1)
        {
            char next[64];Format(next,sizeof(next),"comunidad_bomba_cable_%d_%d",serial,i+1);
            DispatchKeyValue(cable[i],"NextKey",next);
        }
        DispatchKeyValueVector(cable[i],"origin",points[i]);
        DispatchKeyValue(cable[i],"RopeMaterial","cable/cable.vmt");
        // Los 21 primeros nodos siguen el marco; los tres últimos forman una
        // curva suave hasta la pipebomb, con una mínima caída de cable real.
        DispatchKeyValue(cable[i],"Slack",i>=FUSE_FRAME_POINTS-1?"3":"0");
        DispatchKeyValue(cable[i],"TextureScale","1");
        DispatchKeyValue(cable[i],"Subdiv","2");
        DispatchKeyValueFloat(cable[i],"Width",1.0);
        DispatchKeyValue(cable[i],"Type","0");
        DispatchKeyValue(cable[i],"spawnflags","1");
        DispatchKeyValue(cable[i],"NoWind","1");
        DispatchKeyValue(cable[i],"UseWind","0");
        DispatchKeyValue(cable[i],"Collide","0");
        DispatchKeyValue(cable[i],"Breakable","0");
        DispatchKeyValue(cable[i],"Dangling","0");
    }
    // El material nativo no es un beam/laser: activar las move_rope y
    // keyframe_rope como el editor de cables del servidor para resolver NextKey.
    for(int i=0;i<FUSE_PATH_POINTS;i++)
    {
        if(!DispatchSpawn(cable[i]))
        {
            for(int j=0;j<FUSE_PATH_POINTS;j++)if(IsValidEntity(cable[j]))RemoveEntity(cable[j]);
            LogError("Refugio: falló DispatchSpawn del cable de mecha (punto %d/%d).",i+1,FUSE_PATH_POINTS);
            return;
        }
    }
    for(int i=0;i<FUSE_PATH_POINTS;i++)ActivateEntity(cable[i]);
    for(int i=0;i<FUSE_PATH_POINTS-1;i++)
    {
        if(!HasEntProp(cable[i],Prop_Send,"m_hEndPoint")
            || GetEntPropEnt(cable[i],Prop_Send,"m_hEndPoint")!=cable[i+1])
        {
            for(int j=0;j<FUSE_PATH_POINTS;j++)if(IsValidEntity(cable[j]))RemoveEntity(cable[j]);
            LogError("Refugio: cable incompleto; NextKey no resolvió el tramo %d/%d.",i+1,FUSE_SEGMENTS);
            return;
        }
    }
    for(int i=0;i<FUSE_PATH_POINTS;i++)g_FuseCable[i]=EntIndexToEntRef(cable[i]);
    LogMessage("Refugio: cable delgado creado y verificado: contorno con esquinas suavizadas + conexión curva a la pipebomb (%d tramos).",FUSE_SEGMENTS);
}
void CleanupFuseCable()
{
    for(int i=0;i<FUSE_PATH_POINTS;i++)Cleanup(g_FuseCable[i]);
}
void BuildFusePath(int door,int bomb,float points[FUSE_PATH_POINTS][3])
{
    float center[3],hinge[3],width[3],normal[3],angles[3],fwd[3],right[3],up[3],bombPos[3];
    DoorCenter(door,center);GetEntPropVector(door,Prop_Data,"m_vecAbsOrigin",hinge);
    SubtractVectors(center,hinge,width);width[2]=0.0;
    float halfWidth=GetVectorLength(width);
    if(halfWidth>1.0)NormalizeVector(width,width);
    else
    {
        GetEntPropVector(door,Prop_Data,"m_angAbsRotation",angles);
        GetAngleVectors(angles,fwd,width,up);width[2]=0.0;NormalizeVector(width,width);halfWidth=54.0;
    }
    if(halfWidth<10.0)halfWidth=54.0;
    normal[0]=-width[1];normal[1]=width[0];normal[2]=0.0;NormalizeVector(normal,normal);
    GetEntPropVector(bomb,Prop_Data,"m_vecAbsOrigin",bombPos);
    float toBomb[3];SubtractVectors(bombPos,center,toBomb);
    if(toBomb[0]*normal[0]+toBomb[1]*normal[1]<0.0){normal[0]*=-1.0;normal[1]*=-1.0;}
    float frameHeight=164.0,mins[3],maxs[3];
    if(HasEntProp(door,Prop_Data,"m_vecMins") && HasEntProp(door,Prop_Data,"m_vecMaxs"))
    {
        GetEntPropVector(door,Prop_Data,"m_vecMins",mins);
        GetEntPropVector(door,Prop_Data,"m_vecMaxs",maxs);
        float measured=maxs[2]-mins[2];
        if(measured>=80.0 && measured<=240.0)frameHeight=measured;
    }
    // Los límites del entity y la posición de la bisagra definen el tamaño
    // real de la hoja; un margen mínimo mantiene la cuerda sobre su borde.
    float boundsHalfWidth=0.0;
    if(HasEntProp(door,Prop_Data,"m_vecMins") && HasEntProp(door,Prop_Data,"m_vecMaxs"))
    {
        GetEntPropVector(door,Prop_Data,"m_vecMins",mins);
        GetEntPropVector(door,Prop_Data,"m_vecMaxs",maxs);
        GetEntPropVector(door,Prop_Data,"m_angAbsRotation",angles);
        GetAngleVectors(angles,fwd,right,up);
        float sizeX=maxs[0]-mins[0],sizeY=maxs[1]-mins[1];
        boundsHalfWidth=0.5*(sizeX*FloatAbs(width[0]*fwd[0]+width[1]*fwd[1])
            +sizeY*FloatAbs(width[0]*right[0]+width[1]*right[1]));
    }
    if(boundsHalfWidth>=20.0 && boundsHalfWidth<=100.0 && boundsHalfWidth>halfWidth)
        halfWidth=boundsHalfWidth;
    halfWidth+=1.5;
    float halfHeight=frameHeight*0.5+1.5;
    if(halfHeight<32.0)halfHeight=32.0;
    float frameBottom=center[2]-halfHeight,frameTop=center[2]+halfHeight;
    float offset=3.0,radius=5.5;
    // Redondear las cuatro esquinas con una pequeña curva, pero mantener el
    // trazo en el mismo borde exterior del marco y no sobre la hoja interior.
    SetFusePoint(points[0],center,width,normal,-halfWidth+radius,frameBottom,offset);
    SetFusePoint(points[1],center,width,normal,halfWidth-radius,frameBottom,offset);
    SetFusePoint(points[2],center,width,normal,halfWidth-radius+radius*0.5,frameBottom+radius-radius*0.8660254,offset);
    SetFusePoint(points[3],center,width,normal,halfWidth-radius+radius*0.8660254,frameBottom+radius-radius*0.5,offset);
    SetFusePoint(points[4],center,width,normal,halfWidth,frameBottom+radius,offset);
    SetFusePoint(points[5],center,width,normal,halfWidth,(frameBottom+frameTop)*0.5,offset);
    SetFusePoint(points[6],center,width,normal,halfWidth,frameTop-radius,offset);
    SetFusePoint(points[7],center,width,normal,halfWidth-radius+radius*0.8660254,frameTop-radius+radius*0.5,offset);
    SetFusePoint(points[8],center,width,normal,halfWidth-radius+radius*0.5,frameTop-radius+radius*0.8660254,offset);
    SetFusePoint(points[9],center,width,normal,halfWidth-radius,frameTop,offset);
    SetFusePoint(points[10],center,width,normal,0.0,frameTop,offset);
    SetFusePoint(points[11],center,width,normal,-halfWidth+radius,frameTop,offset);
    SetFusePoint(points[12],center,width,normal,-halfWidth+radius-radius*0.5,frameTop-radius+radius*0.8660254,offset);
    SetFusePoint(points[13],center,width,normal,-halfWidth+radius-radius*0.8660254,frameTop-radius+radius*0.5,offset);
    SetFusePoint(points[14],center,width,normal,-halfWidth,frameTop-radius,offset);
    SetFusePoint(points[15],center,width,normal,-halfWidth,(frameBottom+frameTop)*0.5,offset);
    SetFusePoint(points[16],center,width,normal,-halfWidth,frameBottom+radius,offset);
    SetFusePoint(points[17],center,width,normal,-halfWidth+radius-radius*0.8660254,frameBottom+radius-radius*0.5,offset);
    SetFusePoint(points[18],center,width,normal,-halfWidth+radius-radius*0.5,frameBottom+radius-radius*0.8660254,offset);
    SetFusePoint(points[19],center,width,normal,-halfWidth+radius,frameBottom,offset);
    SetFusePoint(points[20],center,width,normal,0.0,frameBottom,offset);

    // Curva tipo cable colgante desde el borde inferior al punto de anclaje:
    // una panza suave y cuatro muestras, nunca una diagonal recta/láser.
    float start[3],control1[3],control2[3],end[3];
    for(int axis=0;axis<3;axis++)
    {start[axis]=points[FUSE_FRAME_POINTS-1][axis];end[axis]=bombPos[axis]+normal[axis]*3.0;}
    control1[0]=start[0]+normal[0]*10.0+width[0]*5.0;
    control1[1]=start[1]+normal[1]*10.0+width[1]*5.0;
    control1[2]=start[2]+16.0;
    control2[0]=end[0]+normal[0]*12.0-width[0]*5.0;
    control2[1]=end[1]+normal[1]*12.0-width[1]*5.0;
    control2[2]=end[2]-18.0;
    for(int sample=1;sample<=3;sample++)
    {
        float t=float(sample)*0.25,oneMinus=1.0-t;
        float a=oneMinus*oneMinus*oneMinus,b=3.0*oneMinus*oneMinus*t,c=3.0*oneMinus*t*t,d=t*t*t;
        int index=FUSE_FRAME_POINTS+sample-1;
        for(int axis=0;axis<3;axis++)points[index][axis]=a*start[axis]+b*control1[axis]+c*control2[axis]+d*end[axis];
    }
    points[FUSE_PATH_POINTS-1][0]=end[0];points[FUSE_PATH_POINTS-1][1]=end[1];points[FUSE_PATH_POINTS-1][2]=end[2];
}
void SetFusePoint(float point[3],float center[3],float width[3],float normal[3],float side,float height,float offset)
{
    point[0]=center[0]+width[0]*side+normal[0]*offset;
    point[1]=center[1]+width[1]*side+normal[1]*offset;
    point[2]=height;
}
void ShowRefugeHUD(const char[] text,float duration)
{
    // Evitar duplicar el aviso grande con el minúsculo CenterPrint del juego.
    if(GetFeatureStatus(FeatureType_Native,"Comunidad_RefugioHUD")==FeatureStatus_Available)Comunidad_RefugioHUD(text,duration);
    else if(text[0])PrintHintTextToAll("%s",text);
}
void CaptureDoorGlow(int door)
{
    static const char props[5][32]={"m_iGlowType","m_glowColorOverride","m_nGlowRange","m_nGlowRangeMin","m_bGlowEnabled"};
    for(int i=0;i<5;i++)g_DoorGlow[i]=HasEntProp(door,Prop_Send,props[i])?GetEntProp(door,Prop_Send,props[i]):0;
}
void RestoreDoorGlow(int door)
{
    static const char props[5][32]={"m_iGlowType","m_glowColorOverride","m_nGlowRange","m_nGlowRangeMin","m_bGlowEnabled"};
    for(int i=0;i<5;i++)if(HasEntProp(door,Prop_Send,props[i]))SetEntProp(door,Prop_Send,props[i],g_DoorGlow[i]);
}
void CreateSilhouette(int door)
{
    for(int i=0;i<2;i++)
    {
        int preview=CreateEntityByName("prop_dynamic_override");if(preview==-1)continue;
        float pos[3],rot[3];ChargePose(door,i,pos,rot);
        DispatchKeyValue(preview,"model","models/w_models/weapons/w_eq_pipebomb.mdl");DispatchKeyValue(preview,"solid","0");
        DispatchKeyValueFloat(preview,"modelscale",g_Scale.FloatValue);
        DispatchKeyValueVector(preview,"origin",pos);DispatchKeyValueVector(preview,"angles",rot);
        if(!DispatchSpawn(preview)){RemoveEntity(preview);continue;}
        // La antigua silueta usaba 45/255 de opacidad y se perdía por completo
        // en refugios oscuros. Mantener una pipebomb sólida, cálida y visible
        // desde ambos lados de la puerta hasta que alguien la coloque con E.
        SetEntityRenderMode(preview,RENDER_NORMAL);SetEntityRenderColor(preview,255,128,32,255);
        if(HasEntProp(preview,Prop_Send,"m_iGlowType"))
        {
            AcceptEntityInput(preview,"StartGlowing");
            SetEntProp(preview,Prop_Send,"m_iGlowType",3);
            SetEntProp(preview,Prop_Send,"m_glowColorOverride",255+(128<<8)+(32<<16));
            SetEntProp(preview,Prop_Send,"m_nGlowRange",1200);
            if(HasEntProp(preview,Prop_Send,"m_nGlowRangeMin"))SetEntProp(preview,Prop_Send,"m_nGlowRangeMin",0);
            if(HasEntProp(preview,Prop_Send,"m_bGlowEnabled"))SetEntProp(preview,Prop_Send,"m_bGlowEnabled",1);
        }
        g_Preview[i]=EntIndexToEntRef(preview);
    }
}
void UpdateSilhouette(int door)
{
    for(int i=0;i<2;i++)
    {
        int preview=EntRefToEntIndex(g_Preview[i]);
        if(preview==INVALID_ENT_REFERENCE || !IsValidEntity(preview))continue;
        float pos[3],rot[3];ChargePose(door,i,pos,rot);TeleportEntity(preview,pos,rot,NULL_VECTOR);
    }
}
public Action BombMenuCommand(int client,int args)
{
    if(client>0 && IsClientInGame(client))ShowBombTimerMenu(client);
    return Plugin_Handled;
}
void ShowBombTimerMenu(int client)
{
    Menu menu=new Menu(BombTimerMenuHandler);
    menu.SetTitle("Tiempos de la puerta del refugio\nExplosión: %d s | Entrada: %d s",g_Seconds.IntValue,g_EntrySeconds.IntValue);
    menu.AddItem("fuse_down5","Bomba: -5 segundos",g_Seconds.IntValue<=3?ITEMDRAW_DISABLED:ITEMDRAW_DEFAULT);
    menu.AddItem("fuse_down1","Bomba: -1 segundo",g_Seconds.IntValue<=3?ITEMDRAW_DISABLED:ITEMDRAW_DEFAULT);
    menu.AddItem("fuse_up1","Bomba: +1 segundo",g_Seconds.IntValue>=30?ITEMDRAW_DISABLED:ITEMDRAW_DEFAULT);
    menu.AddItem("fuse_up5","Bomba: +5 segundos",g_Seconds.IntValue>=30?ITEMDRAW_DISABLED:ITEMDRAW_DEFAULT);
    menu.AddItem("entry_down5","Entrada: -5 segundos",g_EntrySeconds.IntValue<=5?ITEMDRAW_DISABLED:ITEMDRAW_DEFAULT);
    menu.AddItem("entry_down1","Entrada: -1 segundo",g_EntrySeconds.IntValue<=5?ITEMDRAW_DISABLED:ITEMDRAW_DEFAULT);
    menu.AddItem("entry_up1","Entrada: +1 segundo",g_EntrySeconds.IntValue>=120?ITEMDRAW_DISABLED:ITEMDRAW_DEFAULT);
    menu.AddItem("entry_up5","Entrada: +5 segundos",g_EntrySeconds.IntValue>=120?ITEMDRAW_DISABLED:ITEMDRAW_DEFAULT);
    menu.Display(client,MENU_TIME_FOREVER);
}
public int BombTimerMenuHandler(Menu menu,MenuAction action,int client,int item)
{
    if(action==MenuAction_End){delete menu;return 0;}
    if(action!=MenuAction_Select)return 0;
    char info[32];menu.GetItem(item,info,sizeof(info));
    if(StrEqual(info,"fuse_down5"))AdjustTimer(g_Seconds,-5,3,30);
    else if(StrEqual(info,"fuse_down1"))AdjustTimer(g_Seconds,-1,3,30);
    else if(StrEqual(info,"fuse_up1"))AdjustTimer(g_Seconds,1,3,30);
    else if(StrEqual(info,"fuse_up5"))AdjustTimer(g_Seconds,5,3,30);
    else if(StrEqual(info,"entry_down5"))AdjustTimer(g_EntrySeconds,-5,5,120);
    else if(StrEqual(info,"entry_down1"))AdjustTimer(g_EntrySeconds,-1,5,120);
    else if(StrEqual(info,"entry_up1"))AdjustTimer(g_EntrySeconds,1,5,120);
    else if(StrEqual(info,"entry_up5"))AdjustTimer(g_EntrySeconds,5,5,120);
    ShowBombTimerMenu(client);
    return 0;
}
void AdjustTimer(ConVar timer,int delta,int minimum,int maximum)
{
    int value=timer.IntValue+delta;
    if(value<minimum)value=minimum;else if(value>maximum)value=maximum;
    timer.IntValue=value;
}
public Action BombStatus(int client,int args)
{
    int bomb=EntRefToEntIndex(g_Bomb);
    int supplies=0;for(int i=0;i<3;i++)if(EntRefToEntIndex(g_Supply[i])!=INVALID_ENT_REFERENCE)supplies++;
    int first=-1,last=-1;
    if(GetFeatureStatus(FeatureType_Native,"L4D_GetCheckpointFirst")==FeatureStatus_Available)first=L4D_GetCheckpointFirst();
    if(GetFeatureStatus(FeatureType_Native,"L4D_GetCheckpointLast")==FeatureStatus_Available)last=L4D_GetCheckpointLast();
    ReplyToCommand(client,"Refugio v3.8: PuertaB=%d | First=%d Last=%d | Carga=%d | Cable=%d/%d | Suministros=%d/3 completos=%d | Explosión=%.0f s Entrada=%.0f s Daño=%.0f",EntRefToEntIndex(g_Door),first,last,bomb,CountFuseCable(),FUSE_PATH_POINTS,supplies,g_SupplyReady,g_Seconds.FloatValue,g_EntrySeconds.FloatValue,g_Damage.FloatValue);
    int door=-1;
    while((door=FindEntityByClassname(door,"prop_door_rotating_checkpoint"))!=-1)
    {
        char name[64];GetEntPropString(door,Prop_Data,"m_iName",name,sizeof(name));
        ReplyToCommand(client,"Puerta %d (%s): HammerID=%d flags=%d utilizable=%d seleccionada=%d.",door,name,
            GetEntProp(door,Prop_Data,"m_iHammerID"),DoorFlags(door),UsableCheckpointDoor(door),EntIndexToEntRef(door)==g_Door);
    }
    return Plugin_Handled;
}
int CountFuseCable()
{
    int count=0;
    for(int i=0;i<FUSE_PATH_POINTS;i++)if(EntRefToEntIndex(g_FuseCable[i])!=INVALID_ENT_REFERENCE)count++;
    return count;
}
void CreateFuse(float pos[3])
{
    int light=CreateEntityByName("light_dynamic");
    if(light!=-1)
    {
        DispatchKeyValueVector(light,"origin",pos);DispatchKeyValue(light,"_light","255 60 20 255");DispatchKeyValue(light,"brightness","2");DispatchKeyValue(light,"distance","140");DispatchKeyValue(light,"style","10");
        DispatchSpawn(light);AcceptEntityInput(light,"TurnOn");g_Light=light<0?light:EntIndexToEntRef(light);
    }
}
public Action OnPlayerRunCmd(int client,int &buttons,int &impulse,float velocity[3],float angles[3],int &weapon,int &subtype,int &commandnum,int &tickcount,int &seed,int mouse[2])
{
    if(client<=0 || !IsClientInGame(client))return Plugin_Continue;
    bool pressed=(buttons&IN_USE)!=0;bool fresh=pressed && !g_Held[client];g_Held[client]=pressed;
    if(!fresh || g_Open || g_Armed || !IsPlayerAlive(client) || GetClientTeam(client)!=2)return Plugin_Continue;
    int door=EntRefToEntIndex(g_Door);if(door==INVALID_ENT_REFERENCE)return Plugin_Continue;
    float pos[3],eye[3];DoorCenter(door,pos);GetClientEyePosition(client,eye);if(GetVectorDistance(pos,eye)>170.0)return Plugin_Continue;
    int active=GetEntPropEnt(client,Prop_Send,"m_hActiveWeapon");if(active<=MaxClients || !IsValidEntity(active))return Plugin_Continue;
    char classname[64];GetEntityClassname(active,classname,sizeof(classname));
    if(!StrEqual(classname,"weapon_pipe_bomb")){ShowRefugeHUD("Equipa una PIPE BOMB\ny pulsa E en la puerta",2.0);return Plugin_Continue;}
    int bomb=CreateEntityByName("prop_dynamic_override");
    if(bomb==-1){PrintToChat(client,"[Refugio] No se pudo crear la carga; conservas tu pipe bomb.");return Plugin_Continue;}
    if(bomb!=-1)
    {
        float rot[3],opposite[3];ChargePose(door,0,pos,rot);ChargePose(door,1,opposite,rot);
        // Mismo cálculo para la silueta y la carga; elegir la cara del jugador.
        if(GetVectorDistance(opposite,eye)<GetVectorDistance(pos,eye))pos=opposite;
        DispatchKeyValue(bomb,"model","models/w_models/weapons/w_eq_pipebomb.mdl");DispatchKeyValue(bomb,"solid","0");
        DispatchKeyValueFloat(bomb,"modelscale",g_Scale.FloatValue);
        DispatchKeyValueVector(bomb,"origin",pos);DispatchKeyValueVector(bomb,"angles",rot);
        if(!DispatchSpawn(bomb)){RemoveEntity(bomb);return Plugin_Continue;}
        g_Bomb=EntIndexToEntRef(bomb);ApplyBombVisuals(bomb);
        CreateFuse(pos);
    }
    RemovePlayerItem(client,active);RemoveEntity(active);Cleanup(g_Hint);
    Cleanup(g_Preview[0]);Cleanup(g_Preview[1]);
    g_Armed=true;g_FuseStart=GetGameTime();g_FuseDuration=g_Seconds.FloatValue;g_Detonation=g_FuseStart+g_FuseDuration;g_LastCountdown=-1;
    CreateFuseCable(door,EntRefToEntIndex(g_Bomb));
    LogMessage("Bomba v3.8 colocada en puerta B (HammerID %d), en %.1f %.1f %.1f; cuenta %.1f segundos.",GetEntProp(door,Prop_Data,"m_iHammerID"),pos[0],pos[1],pos[2],g_Seconds.FloatValue);
    PrintToChatAll("\x04[Refugio]\x01 %N colocó la carga. ¡Defiendan y aléjense!",client);return Plugin_Continue;
}
void Detonate(int door)
{
    float pos[3];int bomb=EntRefToEntIndex(g_Bomb);
    if(bomb!=INVALID_ENT_REFERENCE && IsValidEntity(bomb))GetEntPropVector(bomb,Prop_Data,"m_vecAbsOrigin",pos);
    else DoorCenter(door,pos);
    int explosion=CreateEntityByName("env_explosion");
    if(explosion!=-1)
    {
        // La explosión del motor es sólo visual: su daño variable no se suma al fijo.
        DispatchKeyValueVector(explosion,"origin",pos);DispatchKeyValue(explosion,"iMagnitude","140");DispatchKeyValue(explosion,"iRadiusOverride","300");
        DispatchKeyValue(explosion,"spawnflags","1");
        DispatchSpawn(explosion);AcceptEntityInput(explosion,"Explode");CreateTimer(1.0,DeleteExplosion,EntIndexToEntRef(explosion),TIMER_FLAG_NO_MAPCHANGE);
    }
    float player[3];
    for(int c=1;c<=MaxClients;c++)
    {
        if(!IsClientInGame(c) || !IsPlayerAlive(c) || GetClientTeam(c)<2 || GetClientTeam(c)>3)continue;
        if(GetClientTeam(c)==3 && HasEntProp(c,Prop_Send,"m_isGhost") && GetEntProp(c,Prop_Send,"m_isGhost"))continue;
        L4D_GetEntityWorldSpaceCenter(c,player);
        if(GetVectorDistance(pos,player)>300.0 || g_Damage.FloatValue<=0.0)continue;
        // Attacker mundo, sin multiplicadores de armas ni daño de fuego amigo.
        SDKHooks_TakeDamage(c,door,0,g_Damage.FloatValue,DMG_BLAST,-1,NULL_VECTOR,pos,true);
    }
    EmitAmbientSound("weapons/hegrenade/explode5.wav",pos,door,SNDLEVEL_GUNFIRE);
    g_Open=true;g_Armed=false;AcceptEntityInput(door,"Unlock");AcceptEntityInput(door,"Open");
    Cleanup(g_Bomb);Cleanup(g_Hint);Cleanup(g_Light);CleanupFuseCable();ShowRefugeHUD("¡REFUGIO ABIERTO!\nEntren y cierren la puerta",4.0);
}
public void EntryDoorOpened(const char[] output,int caller,int activator,float delay)
{
    if(g_Open && caller==EntRefToEntIndex(g_Door) && g_EntryDeadline==0.0)StartEntryCountdown();
}
void StartEntryCountdown()
{
    // Sin una zona de cambio de mapa verificable, nunca eliminar por una suposicion.
    if(FindEntityByClassname(-1,"info_changelevel")==-1)
    {g_EntryDeadline=-1.0;LogError("Refugio sin info_changelevel: cierre punitivo omitido por seguridad.");return;}
    g_EntryDeadline=GetGameTime()+g_EntrySeconds.FloatValue;
    PrintToChatAll("\x04[Refugio]\x01 ¡Entren! Tienen \x03%.0f segundos\x01. Quien siga afuera morirá cuando cierre la puerta.",g_EntrySeconds.FloatValue);
}
void WatchEntry(int door)
{
    if(g_Sealed)
    {AcceptEntityInput(door,"Lock");if(HasEntProp(door,Prop_Data,"m_eDoorState") && GetEntProp(door,Prop_Data,"m_eDoorState")!=0)AcceptEntityInput(door,"Close");return;}
    if(g_EntryDeadline<0.0)return;
    RainbowGlow(door,false);
    if(g_EntryDeadline==0.0)
    {
        if(HasEntProp(door,Prop_Data,"m_eDoorState") && GetEntProp(door,Prop_Data,"m_eDoorState")==2)StartEntryCountdown();
        return;
    }
    int remaining=RoundToCeil(g_EntryDeadline-GetGameTime());
    if(remaining>0)
    {
        char text[128];Format(text,sizeof(text),"¡ENTREN AL REFUGIO!\nLA PUERTA CIERRA EN %d SEGUNDOS\nQuien quede afuera morirá",remaining);ShowRefugeHUD(text,0.75);return;
    }
    // Evaluar a todos antes de provocar muertes o cambios de estado de ronda.
    bool outside[MAXPLAYERS+1];int survivorsInside=0;
    for(int c=1;c<=MaxClients;c++)if(IsClientInGame(c) && GetClientTeam(c)==2 && IsPlayerAlive(c))
    {
        outside[c]=!L4D_IsInLastCheckpoint(c);
        if(!outside[c])survivorsInside++;
    }
    g_Sealed=true;int eliminated=0;
    for(int c=1;c<=MaxClients;c++)if(outside[c] && IsClientInGame(c) && IsPlayerAlive(c))
    {ForcePlayerSuicide(c);eliminated++;}
    AcceptEntityInput(door,"Close");AcceptEntityInput(door,"Lock");RestoreDoorGlow(door);
    ShowRefugeHUD("REFUGIO CERRADO\nSe terminó el tiempo de entrada",4.0);
    LogMessage("Refugio cerrado: %d supervivientes dentro, %d eliminados fuera.",survivorsInside,eliminated);
}
public Action DeleteExplosion(Handle timer,any ref){int entity=EntRefToEntIndex(ref);if(entity!=INVALID_ENT_REFERENCE && IsValidEntity(entity))RemoveEntity(entity);return Plugin_Stop;}
