/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/core/utils.pwn
 Variables globales del jugador/vehiculo y funciones utilitarias (stock).
=============================================================================*/

#if defined _includes_utils
    #endinput
#endif
#define _includes_utils

// ---------------------------------------------------------------------------
//  DATOS DEL JUGADOR (en memoria, persisten en MySQL)
// ---------------------------------------------------------------------------
new g_PlayerId[MAX_PLAYERS];            // id en base de datos
new g_PlayerName[MAX_PLAYERS][24];
new g_Connected[MAX_PLAYERS];           // 1 = conectado
new g_LoggedIn[MAX_PLAYERS];            // 1 = paso el login
new g_AdminLevel[MAX_PLAYERS];
new g_Job[MAX_PLAYERS];
new g_JobLevel[MAX_PLAYERS];
new g_Faction[MAX_PLAYERS];
new g_Gang[MAX_PLAYERS];
new g_Money[MAX_PLAYERS];
new g_Bank[MAX_PLAYERS];
new g_Gender[MAX_PLAYERS];              // 0 = hombre, 1 = mujer
new g_Skin[MAX_PLAYERS];
new g_XP[MAX_PLAYERS];
new g_Level[MAX_PLAYERS];
new g_DiscordId[MAX_PLAYERS][32];
new g_Referrer[MAX_PLAYERS];            // id DB del que refirio
new g_Referrals[MAX_PLAYERS];           // cuantos me refirieron (yo referi a)
new g_RefReward[MAX_PLAYERS];           // 1 = ya cobro mi referencia
new g_JailTimer[MAX_PLAYERS];           // Timer, 0 = no esta preso
new g_Muted[MAX_PLAYERS];
new g_GodMode[MAX_PLAYERS];
new g_FlyMode[MAX_PLAYERS];
new g_Freeze[MAX_PLAYERS];
new g_State[MAX_PLAYERS];               // STATE_* (pescando, farmeando...)
new g_StateTarget[MAX_PLAYERS];         // id de objetivo del estado actual
new Float:g_StateStart[MAX_PLAYERS];    // tick de inicio del estado
new g_RefCode[MAX_PLAYERS][16];         // codigo de referidos
new g_DiscordCode[MAX_PLAYERS][12];     // codigo para vincular discord
new g_TextDraws[MAX_PLAYERS];           // 1 = textdraws de menu creados
new g_SpeakCd[MAX_PLAYERS];             // cooldown de emotes

//  Textdraws de HUD por jugador
new Text:g_TDZone[MAX_PLAYERS];
new Text:g_TDSpeed[MAX_PLAYERS];
new Text:g_TDFuel[MAX_PLAYERS];
new Text:g_TDMoney[MAX_PLAYERS];

// ---------------------------------------------------------------------------
//  DATOS DE VEHICULOS
// ---------------------------------------------------------------------------
new g_VehUsed[VEH_POOL];            // 1 = slot en uso
new g_VehDBId[VEH_POOL];            // id en base de datos (0 = libre)
new g_VehModel[VEH_POOL];
new g_VehOwner[VEH_POOL];           // id DB del dueño
new g_VehOwnerName[VEH_POOL][24];
new g_VehDealer[VEH_POOL];          // 0 = sin concesionario, 1..3 = dealer
new g_VehPrice[VEH_POOL];           // precio de compra original
new g_VehImpound[VEH_POOL];
new g_VehColor1[VEH_POOL];
new g_VehColor2[VEH_POOL];
new g_VehPlate[VEH_POOL][8];
new Float:g_VehFuel[MAX_VEHICLES];      // 0.0 - 100.0
new Float:g_VehSpawnX[MAX_VEHICLES], g_VehSpawnY[MAX_VEHICLES], g_VehSpawnZ[MAX_VEHICLES], g_VehSpawnA[MAX_VEHICLES];
new g_VehInterior[VEH_POOL];

// ---------------------------------------------------------------------------
//  FACciones / BANDAS / PUNTOS DEL MAPA (se cargan en memoria al iniciar)
// ---------------------------------------------------------------------------
new g_FactionName[MAX_FACTIONS][48];
new g_FactionTag[MAX_FACTIONS][16];
new g_FactionColor[MAX_FACTIONS];
new g_GangId[MAX_GANGS];
new g_GangName[MAX_GANGS][32];
new g_GangTag[MAX_GANGS][8];
new g_GangColor[MAX_GANGS];
new g_GangLeader[MAX_GANGS];            // id DB
new g_GangMembers[MAX_GANGS][MAX_PLAYERS];
new g_GangMemberCount[MAX_GANGS];

enum poiinfo { poi_type, Float:px, Float:py, Float:pz, Float:pa }
new g_POI[][poiinfo] =
{
    { 0, 255.0,  -1335.0,  1000.1,  90.0  },
    { 1, 2527.8, -1367.8,  1000.2,  180.0 },
    { 2, 2225.0, -1717.0,  1000.2,  0.0   },
    { 3, 2549.0, -1369.0,  1000.2,  180.0 },
    { 4, 2463.0, -1312.0,  1000.1,  90.0  },
    { 5, 2497.0, -1330.0,  1000.1,  90.0  },
    { 6, 2430.0, -1296.0,  1000.1,  90.0  },
    { 7, 1869.0, -336.0,    4.6,    0.0   },
    { 8, 2555.0, -1407.0,  1000.1,  180.0 },
    { 9, 2010.0, -279.0,    2.0,    90.0  },
    { 10, 1131.0, -552.0,   93.0,   180.0 },
    { 11, 2505.0, -1352.0,  1000.1,  90.0  },
    { 12, 2233.0, -1688.0,  1000.1,  0.0   },
    { 13, 2475.0, -1318.0,  1000.1,  90.0  },
    { 14, 2458.0, -1305.0,  1000.1,  90.0  },
    { 15, 2418.0, -1288.0,  1000.1,  90.0  }
};

//  Gasolineras (puntos de repostaje)
enum gasinfo { Float:gx, Float:gy, Float:gz }
new g_GasStations[][gasinfo] =
{
    { 2555.0, -1407.0, 1000.1 },
    { 2512.0, -1318.0, 1000.1 },
    { 1770.0, -285.0,  4.6 },
    { 2463.0, -1305.0, 1000.1 },
    { 1120.0, -540.0,  93.0 },
    { 2225.0, -1710.0, 1000.1 }
};

//  Puntos de pesca
new Float:g_FishX[MAX_FISHPOTS], Float:g_FishY[MAX_FISHPOTS], Float:g_FishZ[MAX_FISHPOTS];

//  Puntos de granja
new Float:g_FarmX[MAX_FARMSPOTS], Float:g_FarmY[MAX_FARMSPOTS], Float:g_FarmZ[MAX_FARMSPOTS];

//  Contenedores de basura
new Float:g_DumpX[MAX_DUMPSTERS], Float:g_DumpY[MAX_DUMPSTERS], Float:g_DumpZ[MAX_DUMPSTERS];
new g_DumpFull[MAX_DUMPSTERS];

//  Incendios activos
new Float:g_FireX[MAX_FIRESPOTS], Float:g_FireY[MAX_FIRESPOTS], Float:g_FireZ[MAX_FIRESPOTS];
new g_FireActive[MAX_FIRESPOTS];
new g_FireId[MAX_PLAYERS];              // jugador con incendio asignado

//  Puntos de patrulla (policia)
new Float:g_PatrolX[MAX_PATROLPTS], Float:g_PatrolY[MAX_PATROLPTS], Float:g_PatrolZ[MAX_PATROLPTS];
new g_PatrolDone[MAX_PLAYERS][MAX_PATROLPTS];

//  Puntos de entrega (camionero)
new Float:g_DelivX[MAX_DELIVERYPTS], Float:g_DelivY[MAX_DELIVERYPTS], Float:g_DelivZ[MAX_DELIVERYPTS];

// ---------------------------------------------------------------------------
//  UTILITARIOS
// ---------------------------------------------------------------------------

//  djb2: hash estable para nombres
stock HashName(const name[])
{
    new hash = 5381;
    for (new i = 0; name[i] != '\0'; i++)
        hash = ((hash << 5) + hash) + name[i];
    return hash;
}

stock CountOnline()
{
    new count;
    for (new i = 0; i < MAX_PLAYERS; i++)
        if (g_Connected[i] && IsPlayerConnected(i)) count++;
    return count;
}

stock bool:IsLoggedIn(playerid)
{
    return (g_Connected[playerid] && g_LoggedIn[playerid]);
}

stock bool:IsAdmin(playerid, level = ADMIN_HELPER)
{
    return (g_Connected[playerid] && g_AdminLevel[playerid] >= level);
}

stock bool:IsJob(playerid, job)
{
    return (g_Connected[playerid] && g_Job[playerid] == job);
}

stock bool:IsInGang(playerid)
{
    return (g_Gang[playerid] > 0);
}

//  Formatea dinero: 1250000 -> "$1,250,000"
stock FormatMoney(money, dest[], len)
{
    new str[32];
    format(str, sizeof(str), "%d", money);
    new out[40], pos, n = strlen(str), i, c;
    for (i = 0; i < n; i++)
    {
        c = str[i];
        if (i > 0 && (n - i) % 3 == 0)
        {
            if (pos + 1 < len) out[pos++] = ',';
        }
        if (pos + 1 < len) out[pos++] = c;
    }
    if (pos + 1 < len) out[pos++] = '\0';
    format(dest, len, "$%s", out);
}

//  Busca el indice de un POI por tipo
stock FindPOI(type)
{
    for (new i = 0; i < sizeof(g_POI); i++)
        if (g_POI[i][poi_type] == type) return i;
    return -1;
}

stock GetPOIPos(index, &Float:x, &Float:y, &Float:z)
{
    x = g_POI[index][px];
    y = g_POI[index][py];
    z = g_POI[index][pz];
}

//  Distancia 3D entre dos puntos
stock Float:PointDistance(Float:x1, Float:y1, Float:z1, Float:x2, Float:y2, Float:z2)
{
    new Float:dx = x2 - x1, Float:dy = y2 - y1, Float:dz = z2 - z1;
    return float:floatsqrt(dx * dx + dy * dy + dz * dz);
}

//  ¿Está el jugador cerca de un punto?
stock bool:PlayerNearPoint(playerid, Float:x, Float:y, Float:z, Float:range)
{
    new Float:px, Float:py, Float:pz;
    GetPlayerPos(playerid, px, py, pz);
    if (PointDistance(px, py, pz, x, y, z) <= range) return true;
    return false;
}

//  Genera un codigo alfanumerico aleatorio
stock GenCode(dest[], len, playerid)
{
    new chars[] = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
    for (new i = 0; i < len; i++)
        dest[i] = chars[random(26) % (sizeof(chars) - 1)];
    dest[len] = '\0';
}

//  Placa de vehiculo aleatoria
stock GenPlate(dest[], len, vehicleid)
{
    new chars[] = "ABCDEFGHJKLMNPQRSTUVWXYZ0123456789";
    for (new i = 0; i < len - 1; i++)
        dest[i] = chars[random(36) % (sizeof(chars) - 1)];
    dest[len - 1] = '\0';
}

//  Busca jugador por nombre (conectado)
stock FindPlayerByName(const name[])
{
    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        if (!g_Connected[i] || !IsPlayerConnected(i)) continue;
        if (!strcmp(g_PlayerName[i], name, true)) return i;
    }
    return -1;
}

//  Extrae el n-esimo parametro de una cadena de params
stock bool:GetParam(const params[], index, dest[], len)
{
    new count = -1, pos = 0, start = 0;
    new n = strlen(params);
    if (n == 0) return false;
    while (pos <= n)
    {
        if (pos == n || params[pos] == ' ')
        {
            if (pos > start)
            {
                count++;
                if (count == index)
                {
                    new take = pos - start;
                    if (take >= len) take = len - 1;
                    for (new i = 0; i < take; i++) dest[i] = params[start + i];
                    dest[take] = '\0';
                    return true;
                }
            }
            start = pos + 1;
        }
        pos++;
    }
    return false;
}

//  Convierte el n-esimo parametro a entero
stock bool:GetParamInt(const params[], index, &dest)
{
    new tmp[32];
    if (!GetParam(params, index, tmp, sizeof(tmp))) return false;
    new num = 0, neg = false, n = strlen(tmp);
    if (n == 0) return false;
    new start = 0;
    if (tmp[0] == '-') { neg = true; start = 1; }
    for (new i = start; i < n; i++)
    {
        if (tmp[i] < '0' || tmp[i] > '9') return false;
        num = num * 10 + (tmp[i] - '0');
    }
    dest = neg ? -num : num;
    return true;
}

//  Convierte el n-esimo parametro a float
stock bool:GetParamFloat(const params[], index, &Float:dest)
{
    new tmp[32];
    if (!GetParam(params, index, tmp, sizeof(tmp))) return false;
    dest = floatstr(tmp);
    return true;
}

//  Nombre de trabajo
stock JobName(job, dest[], len)
{
    switch (job)
    {
        case JOB_CIVIL:     copy(dest,  "Civil");
        case JOB_POLICIA:   copy(dest,  "Policía");
        case JOB_EMS:       copy(dest,  "Paramédico");
        case JOB_MECANICO:  copy(dest,  "Mecánico");
        case JOB_REMOLQUE:  copy(dest,  "Remolque");
        case JOB_BOMBERO:   copy(dest,  "Bombero");
        case JOB_TAXI:      copy(dest,  "Taxista");
        case JOB_CAMIONERO: copy(dest,  "Camionero");
        case JOB_PESCADOR:  copy(dest,  "Pescador");
        case JOB_GRANJERO:  copy(dest,  "Granjero");
        case JOB_BASURERO:  copy(dest,  "Basurero");
        default:            copy(dest,  "Desconocido");
    }
}

//  Nivel de admin
stock AdminName(level, dest[], len)
{
    switch (level)
    {
        case ADMIN_HELPER:    copy(dest,  "Helper");
        case ADMIN_MODERADOR: copy(dest,  "Moderador");
        case ADMIN_ADMIN:     copy(dest,  "Administrador");
        case ADMIN_SUPER:     copy(dest,  "Super Admin");
        case ADMIN_FUNDADOR:  copy(dest,  "Fundador");
        default:              copy(dest,  "Jugador");
    }
}

//  Salario base por trabajo (se escala con el nivel de trabajo)
stock JobSalary(job)
{
    switch (job)
    {
        case JOB_POLICIA:   return 45000;
        case JOB_EMS:       return 40000;
        case JOB_MECANICO:  return 38000;
        case JOB_REMOLQUE:  return 36000;
        case JOB_BOMBERO:   return 38000;
        case JOB_TAXI:      return 32000;
        case JOB_CAMIONERO: return 42000;
        case JOB_PESCADOR:  return 28000;
        case JOB_GRANJERO:  return 30000;
        case JOB_BASURERO:  return 26000;
        default:            return 0;
    }
}

//  Vehiculo asignado a cada trabajo
stock JobVehicle(job)
{
    switch (job)
    {
        case JOB_POLICIA:   return 596;   // Police (LSPD)
        case JOB_EMS:       return 416;   // Ambulance
        case JOB_MECANICO:  return 530;   // Forklift
        case JOB_REMOLQUE:  return 525;   // Towtruck
        case JOB_BOMBERO:   return 407;   // Firetruck
        case JOB_TAXI:      return 420;   // Taxi
        case JOB_CAMIONERO: return 414;   // Mule
        case JOB_PESCADOR:  return 473;   // Dinghy
        case JOB_GRANJERO:  return 531;   // Tractor
        case JOB_BASURERO:  return 408;   // Trashmaster
        default:            return 0;
    }
}

//  Log a consola + tabla logs
stock AddLog(const type[], const target[], const info[])
{
    print("{7DF9FF}[LOG] {FFFFFF}");
    printf("Tipo: %s | Objetivo: %s | Info: %s", type, target, info);
    new q[256], escT[64], escG[64], escI[256];
    mysql_escape_string(type, escT, sizeof(escT));
    mysql_escape_string(target, escG, sizeof(escG));
    mysql_escape_string(info, escI, sizeof(escI));
    format(q, sizeof(q), "INSERT INTO logs (type, target, info, created_at) VALUES ('%s', '%s', '%s', %d)", escT, escG, escI, time());
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c != MYSQL_INVALID_CACHE) cache_delete(c);
}

//  Notificacion a staff (admin level >= level)
stock NotifyStaff(level, const text[])
{
    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        if (g_Connected[i] && g_LoggedIn[i] && g_AdminLevel[i] >= level)
            SendClientMessage(i, COLOR_AP, text);
    }
}

//  ¿Tiene combustible el vehiculo? (0 = no)
stock bool:VehHasFuel(vehicleid)
{
    if (vehicleid < 0 || vehicleid >= MAX_VEHICLES) return false;
    return (g_VehFuel[vehicleid] > 0.0);
}

// ---------------------------------------------------------------------------
//  ESTADO PER-MODULO (centralizado para evitar forward refs)
// ---------------------------------------------------------------------------
new g_PatrolCd[MAX_PLAYERS];
new g_PatrolPoint[MAX_PLAYERS]; // -1 = sin punto activo
new g_TaxiTurno[MAX_PLAYERS]; // 1 = turno activo
new g_TaxiPassenger[MAX_PLAYERS]; // pasajero en el taxi (-1 = ninguno)
new Float:g_TaxiStartX[MAX_PLAYERS], Float:g_TaxiStartY[MAX_PLAYERS];
new g_DelivTarget[MAX_PLAYERS]; // -1 = sin entrega
new Float:g_DelivDist[MAX_PLAYERS];
new g_DumpRefill[MAX_DUMPSTERS];
new g_BMPick[MAX_PLAYERS];
new g_BMAction[MAX_PLAYERS];
new g_ConDealer[MAX_PLAYERS];
new g_ConPick[MAX_PLAYERS];
new g_ConPickModel[MAX_PLAYERS];
new g_ConPickPrice[MAX_PLAYERS];
new g_JobVehicle[MAX_PLAYERS]; // vehiculo de servicio del jugador
new g_GarageCount[MAX_PLAYERS];
new g_GarageDB[MAX_PLAYERS];
new g_SellTarget[MAX_PLAYERS];
new g_FuelWarned[VEH_POOL]; // aviso "sin gasolina" ya enviado
new g_FuelSaveCounter; // guardado periodico a BD (60 s)
new g_JobPick[MAX_PLAYERS];
