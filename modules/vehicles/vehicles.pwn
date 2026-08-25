/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/vehicles/vehicles.pwn
 Gestion de vehiculos: carga/guardado desde MySQL, propiedad, placas,
 destrucciones, comisarica (impound) y garaje del jugador.
=============================================================================*/

#if defined _includes_vehicles
    #endinput
#endif
#define _includes_vehicles

//  Puntuacion de comisarica (interior de policia)
#define IMPOUND_X 2522.0
#define IMPOUND_Y -1363.0
#define IMPOUND_Z 1000.0

// ---------------------------------------------------------------------------
//  CREACION / DESTRUCCION
// ---------------------------------------------------------------------------
stock Vehicle_Create(model, Float:x, Float:y, Float:z, Float:a, color1 = -1, color2 = -1)
{
    if (color1 < 0) color1 = random(160);
    if (color2 < 0) color2 = random(160);
    new veh = CreateVehicle(model, x, y, z, a, color1, color2, -1);
    if (veh == -1 || veh >= VEH_POOL) return -1;

    g_VehModel[veh] = model;
    g_VehColor1[veh] = color1;
    g_VehColor2[veh] = color2;
    g_VehFuel[veh] = 100.0;
    GenPlate(g_VehPlate[veh], 8, veh);
    SetVehicleNameTag(veh, g_VehPlate[veh]);
    SetVehicleHealth(veh, 1000.0);
    return veh;
}

//  Inserta un vehiculo en la base y devuelve el id DB
stock Vehicle_InsertDB(veh)
{
    if (veh < 0 || veh >= VEH_POOL) return 0;
    new Float:vx, Float:vy, Float:vz, Float:va;
    GetVehiclePos(veh, vx, vy, vz);
    va = GetVehicleZAngle(veh);

    new esc[32];
    mysql_escape_string(g_VehPlate[veh], esc, sizeof(esc));
    new escO[32];
    mysql_escape_string(g_VehOwnerName[veh], escO, sizeof(escO));

    new q[320];
    format(q, sizeof(q),
        "INSERT INTO vehicles (model, x, y, z, angle, interior, health, fuel, color1, color2, plate, owner_id, owner_name, dealer, price, impound, created_at) VALUES (%d, %f, %f, %f, %f, %d, %f, %d, %d, %d, '%s', %d, '%s', %d, %d, %d, %d)",
        g_VehModel[veh], vx, vy, vz, va, g_VehInterior[veh], GetVehicleHealth(veh), floatround(g_VehFuel[veh]),
        g_VehColor1[veh], g_VehColor2[veh], esc, g_VehOwner[veh], escO, g_VehDealer[veh], g_VehPrice[veh], g_VehImpound[veh], time());
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c == MYSQL_INVALID_CACHE) return 0;
    new id = cache_insert_id();
    cache_delete(c);

    g_VehDBId[veh] = id;
    return id;
}

stock Vehicle_UpdateDB(veh)
{
    if (veh < 0 || veh >= VEH_POOL) return;
    if (g_VehDBId[veh] <= 0) return;
    new Float:vx, Float:vy, Float:vz, Float:va;
    GetVehiclePos(veh, vx, vy, vz);
    va = GetVehicleZAngle(veh);
    new q[320];
    format(q, sizeof(q),
        "UPDATE vehicles SET x = %f, y = %f, z = %f, angle = %f, interior = %d, health = %f, fuel = %d, impound = %d, owner_id = %d, price = %d WHERE id = %d",
        vx, vy, vz, va, g_VehInterior[veh], GetVehicleHealth(veh), floatround(g_VehFuel[veh]),
        g_VehImpound[veh], g_VehOwner[veh], g_VehPrice[veh], g_VehDBId[veh]);
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c != MYSQL_INVALID_CACHE) cache_delete(c);
}

stock Vehicle_DeleteDB(veh)
{
    if (veh < 0 || veh >= VEH_POOL) return;
    if (g_VehDBId[veh] <= 0) return;
    new q[64];
    format(q, sizeof(q), "DELETE FROM vehicles WHERE id = %d", g_VehDBId[veh]);
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c != MYSQL_INVALID_CACHE) cache_delete(c);
    g_VehDBId[veh] = 0;
}

stock Vehicle_Destroy(veh, bool:delete_db = true)
{
    if (veh < 0 || veh >= VEH_POOL) return;
    if (g_VehOwner[veh] > 0)
    {
        new owner = FindPlayerIdByDB(g_VehOwner[veh]);
        if (owner != -1)
            SendClientMessage(owner, COLOR_RED, "[AP] Tu vehiculo fue destruido.");
    }
    if (delete_db) Vehicle_DeleteDB(veh);
    g_VehOwner[veh] = 0;
    g_VehOwnerName[veh][0] = '\0';
    g_VehDealer[veh] = 0;
    g_VehPrice[veh] = 0;
    g_VehImpound[veh] = 0;
    DestroyVehicle(veh);
}

// ---------------------------------------------------------------------------
//  CARGA INICIAL DESDE BASE DE DATOS
// ---------------------------------------------------------------------------
public LoadAllVehicles()
{
    new created = 0;
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, "SELECT * FROM vehicles ORDER BY id");
    if (c == MYSQL_INVALID_CACHE)
    {
        print("[VEHICULOS] Error al cargar la tabla de vehiculos.");
        return;
    }
    new rc;
    cache_get_row_count(rc);
    for (new i = 0; i < rc; i++)
    {
        if (created >= MAX_VEHICLES) break;
        new id, model, interior, impound, owner, dealer, price;
        new Float:vx, Float:vy, Float:vz, Float:va, Float:h;
        new fuel;
        new plate[12];
        cache_get_value_name_int(i, "id", id);
        cache_get_value_name_int(i, "model", model);
        cache_get_value_name_float(i, "x", vx);
        cache_get_value_name_float(i, "y", vy);
        cache_get_value_name_float(i, "z", vz);
        cache_get_value_name_float(i, "angle", va);
        cache_get_value_name_int(i, "interior", interior);
        cache_get_value_name_float(i, "health", h);
        cache_get_value_name_int(i, "fuel", fuel);
        cache_get_value_name_int(i, "owner_id", owner);
        cache_get_value_name_int(i, "dealer", dealer);
        cache_get_value_name_int(i, "price", price);
        cache_get_value_name_int(i, "impound", impound);
        cache_get_value_name(i, "plate", plate, sizeof(plate));

        new veh = CreateVehicle(model, vx, vy, vz, va, 0, 0, -1);
        if (veh == -1 || veh >= VEH_POOL) continue;

        g_VehModel[veh] = model;
        g_VehDBId[veh] = id;
        g_VehInterior[veh] = interior;
        g_VehOwner[veh] = owner;
        g_VehDealer[veh] = dealer;
        g_VehPrice[veh] = price;
        g_VehImpound[veh] = impound;
        g_VehFuel[veh] = (fuel < 0) ? 0.0 : (fuel > 100) ? 100.0 : Float(fuel);
        copy(g_VehPlate[veh],  plate);
        if (owner > 0)
        {
            cache_get_value_name(i, "owner_name", g_VehOwnerName[veh], 24);
            SetVehicleNameTag(veh, g_VehPlate[veh]);
        }
        else
        {
            SetVehicleNameTag(veh, g_VehPlate[veh]);
        }
        if (h <= 0.0) h = 1000.0;
        SetVehicleHealth(veh, h);
        if (interior > 0)
            SetVehicleInterior(veh, interior);

        // spawn seguro: si la salud se guardo a 0 se repara
        created++;
    }
    cache_delete(c);
    print("[VEHICULOS] Cargados %d vehiculos.", created);
}

public SaveAllVehicles()
{
    for (new veh = 0; veh < VEH_POOL; veh++)
    {
        if (g_VehModel[veh] > 0 && g_VehDBId[veh] > 0 && IsVehicleInUse(veh))
            Vehicle_UpdateDB(veh);
    }
}

stock bool:IsVehicleInUse(veh)
{
    if (veh < 0 || veh >= VEH_POOL) return false;
    new Float:x, Float:y, Float:z;
    GetVehiclePos(veh, x, y, z);
    return (x != 0.0 || y != 0.0 || z != 0.0);
}

// ---------------------------------------------------------------------------
//  MUERTE DE VEHICULOS
// ---------------------------------------------------------------------------
public OnVehicleDeathHandle(vehicleid, killerid)
{
    if (vehicleid < 0 || vehicleid >= VEH_POOL) return;
    if (g_VehModel[vehicleid] <= 0) return;
    Vehicle_Destroy(vehicleid, true);
}

// ---------------------------------------------------------------------------
//  VEHICULOS DE SERVICIO (trabajos)
// ---------------------------------------------------------------------------

stock FindPlayerIdByDB(dbid)
{
    for (new i = 0; i < MAX_PLAYERS; i++)
        if (g_Connected[i] && g_LoggedIn[i] && g_PlayerId[i] == dbid) return i;
    return -1;
}

public JobGiveVehicle(playerid)
{
    JobTakeVehicle(playerid);
    if (g_Job[playerid] == JOB_CIVIL) return;

    new model = JobVehicle(g_Job[playerid]);
    if (model == 0) return;

    // aparcado en la base del trabajo (primer POI de su tipo)
    new poi = JobPOI(g_Job[playerid]);
    new idx = FindPOI(poi);
    new Float:x = SPAWN_X, Float:y = SPAWN_Y, Float:z = SPAWN_Z + 0.5, Float:a = 90.0;
    if (idx != -1)
    {
        x = g_POI[idx][px] + 12.0;
        y = g_POI[idx][py];
        z = g_POI[idx][pz] + 0.5;
        a = g_POI[idx][pa];
    }

    new veh = Vehicle_Create(model, x, y, z, a, 0, 0);
    if (veh == -1)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Error: no hay hueco para el vehiculo de servicio.");
        return;
    }
    g_JobVehicle[playerid] = veh;
    SetVehicleNameTag(veh, "{7DF9FF}SERVICIO");
    Vehicle_InsertDB(veh);
}

public JobTakeVehicle(playerid)
{
    if (g_JobVehicle[playerid] > 0 && g_JobVehicle[playerid] < VEH_POOL)
    {
        Vehicle_Destroy(g_JobVehicle[playerid], true);
        g_JobVehicle[playerid] = -1;
    }
}

stock JobPOI(job)
{
    switch (job)
    {
        case JOB_POLICIA:   return POI_POLICE;
        case JOB_EMS:       return POI_HOSPITAL;
        case JOB_MECANICO:  return POI_MECANICO;
        case JOB_REMOLQUE:  return POI_REMOLQUE;
        case JOB_BOMBERO:   return POI_FIRE;
        case JOB_TAXI:      return POI_TAXI;
        case JOB_CAMIONERO: return POI_WAREHOUSE;
        case JOB_PESCADOR:  return POI_FISH;
        case JOB_GRANJERO:  return POI_FARM;
        case JOB_BASURERO:  return POI_BASURERO;
        default:            return POI_HOSPITAL;
    }
}

// ---------------------------------------------------------------------------
//  COMISARIA (IMPOUND)
// ---------------------------------------------------------------------------
public Vehicle_Impound(vehicleid)
{
    if (vehicleid < 0 || vehicleid >= VEH_POOL) return;
    if (g_VehModel[vehicleid] <= 0) return;
    g_VehImpound[vehicleid] = 1;
    SetVehicleInterior(vehicleid, INT_POLICE);
    SetVehiclePosition(vehicleid, IMPOUND_X, IMPOUND_Y, IMPOUND_Z, 90.0);
    SetVehicleHealth(vehicleid, 1000.0);
    Vehicle_UpdateDB(vehicleid);
    if (g_VehOwner[vehicleid] > 0)
    {
        new owner = FindPlayerIdByDB(g_VehOwner[vehicleid]);
        if (owner != -1)
            SendClientMessage(owner, COLOR_YELLOW, "[AP] Tu vehiculo ha sido confiscado por la policia (comisaria).");
    }
}

public Vehicle_ReleaseFromImpound(vehicleid)
{
    if (vehicleid < 0 || vehicleid >= VEH_POOL) return;
    if (g_VehModel[vehicleid] <= 0) return;
    g_VehImpound[vehicleid] = 0;
    SetVehicleInterior(vehicleid, 0);
    SetVehiclePosition(vehicleid, 2528.0, -1369.0, 1000.1, 90.0);
    Vehicle_UpdateDB(vehicleid);
}

// ---------------------------------------------------------------------------
//  GARAJE DEL JUGADOR
// ---------------------------------------------------------------------------
public ShowGarageDialog(playerid)
{
    new esc[32];
    mysql_escape_string(g_PlayerName[playerid], esc, sizeof(esc));
    new q[128];
    format(q, sizeof(q), "SELECT id, plate, model, impound FROM vehicles WHERE owner_id = %d ORDER BY id", g_PlayerId[playerid]);
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c == MYSQL_INVALID_CACHE)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Error de base de datos.");
        return;
    }
    new rc;
    cache_get_row_count(rc);
    if (rc < 1)
    {
        cache_delete(c);
        SendClientMessage(playerid, COLOR_YELLOW, "[AP] No tienes vehiculos. Visita un concesionario (/concesionario).");
        return;
    }
    new list[512];
    copy(list,  "");
    for (new i = 0; i < rc; i++)
    {
        new vid, vidb, imp;
        new plate[12], mn[40];
        cache_get_value_name_int(i, "id", vidb);
        cache_get_value_name(i, "plate", plate, sizeof(plate));
        cache_get_value_name_int(i, "impound", imp);
        cache_get_value_name_int(i, "model", vid);
        GetVehicleModelName(vid, mn, sizeof(mn));
        new ln[96];
        if (imp)
            format(ln, sizeof(ln), "{FF6666}[%s] %s (COMISARIA)", plate, mn);
        else
            format(ln, sizeof(ln), "{FFFFFF}[%s] %s", plate, mn);
        strcat(list, ln);
        if (i < rc - 1) strcat(list, "\n");
    }
    cache_delete(c);

    if (strlen(list) > 1024)
        format(list, sizeof(list), "%s", list);
    ShowDialog(playerid, DLG_GARAJE, DIALOG_STYLE_LIST,
        "{7DF9FF}TU GARAJE\n\n Elige un vehiculo para sacarlo (aparecera a tu lado):",
        list);
    g_GarageCount[playerid] = rc;
}


public HandleGarage(playerid, listitem)
{
    if (listitem < 0) return;
    new esc[32];
    mysql_escape_string(g_PlayerName[playerid], esc, sizeof(esc));
    new q[128];
    format(q, sizeof(q), "SELECT id FROM vehicles WHERE owner_id = %d ORDER BY id", g_PlayerId[playerid]);
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c == MYSQL_INVALID_CACHE) return;

    new rc;
    cache_get_row_count(rc);
    if (listitem >= rc)
    {
        cache_delete(c);
        return;
    }
    cache_set_result(0);
    cache_get_value_name_int(listitem, "id", g_GarageDB[playerid]);
    cache_delete(c);

    // buscar el vehiculo en memoria
    new veh = -1;
    for (new v = 0; v < VEH_POOL; v++)
    {
        if (g_VehDBId[v] == g_GarageDB[playerid])
        {
            veh = v;
            break;
        }
    }
    if (veh == -1)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Ese vehiculo no esta disponible ahora.");
        return;
    }

    new Float:px, Float:py, Float:pz;
    GetPlayerPos(playerid, px, py, pz);
    SetVehicleInterior(veh, 0);
    SetVehiclePosition(veh, px + 5.0, py, pz + 0.5, GetPlayerFacingAngle(playerid));
    g_VehImpound[veh] = 0;
    SetVehicleHealth(veh, 1000.0);
    Vehicle_UpdateDB(veh);
    SendClientMessage(playerid, COLOR_GREEN, "[AP] Vehiculo sacado del garaje.");
}


// ---------------------------------------------------------------------------
//  VENDER VEHICULO (en concesionario)
// ---------------------------------------------------------------------------
public ShowSellDialog(playerid)
{
    new veh = GetVehicleId(playerid);
    if (veh == -1)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Tienes que estar en tu vehiculo para venderlo.");
        return;
    }
    if (veh >= VEH_POOL) return;
    if (g_VehOwner[veh] != g_PlayerId[playerid])
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Ese vehiculo no es tuyo.");
        return;
    }
    new near_dealer = false;
    for (new d = POI_DEALER1; d <= POI_DEALER3; d++)
    {
        new idx = FindPOI(d);
        if (idx == -1) continue;
        new Float:x, Float:y, Float:z;
        GetPOIPos(idx, x, y, z);
        if (PlayerNearPoint(playerid, x, y, z, 40.0))
        {
            near_dealer = true;
            break;
        }
    }
    if (!near_dealer)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Tienes que estar en un concesionario para vender.");
        return;
    }
    new val = (g_VehPrice[veh] > 0) ? g_VehPrice[veh] / 2 : 50000;
    new s[48], cap[128], mn[40];
    GetVehicleModelName(g_VehModel[veh], mn, sizeof(mn));
    FormatMoney(val, s, sizeof(s));
    format(cap, sizeof(cap), "{7DF9FF}VENDER VEHICULO\n\nVehiculo: {FFFFFF}%s\nPlaca: {FFFFFF}%s\nValor de recompra: {00CC00}%s\n\n¿Confirmas la venta?", mn, g_VehPlate[veh], s);
    g_SellTarget[playerid] = veh;
    ShowDialog(playerid, DLG_VENDER_VEH, DIALOG_STYLE_MSGBOX, cap, "Vender", "Cancelar");
}


public HandleSellConfirm(playerid, bool:confirm)
{
    if (!confirm) return;
    new veh = g_SellTarget[playerid];
    g_SellTarget[playerid] = -1;
    if (veh < 0 || veh >= VEH_POOL) return;
    if (g_VehOwner[veh] != g_PlayerId[playerid]) return;
    if (GetVehicleId(playerid) != veh)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Siete subido de tu vehiculo, no se pudo vender.");
        return;
    }
    new val = (g_VehPrice[veh] > 0) ? g_VehPrice[veh] / 2 : 50000;
    GiveMoney(playerid, val, "Venta de vehiculo");
    RemovePlayerFromVehicle(playerid);
    Vehicle_Destroy(veh, true);
    NotifyStaff(ADMIN_MODERADOR, "[VENTA] Un vehiculo fue vendido en el concesionario.");
}

// ---------------------------------------------------------------------------
//  NOMBRES DE MODELO
// ---------------------------------------------------------------------------
stock GetVehicleModelName(model, dest[], len)
{
    switch (model)
    {
        case 411: copy(dest,  "Infernus");
        case 415: copy(dest,  "Cheetah");
        case 480: copy(dest,  "Comet");
        case 560: copy(dest,  "Sultan");
        case 561: copy(dest,  "Stratum");
        case 541: copy(dest,  "Bullet");
        case 555: copy(dest,  "Windsor");
        case 559: copy(dest,  "Jester");
        case 565: copy(dest,  "Flash");
        case 558: copy(dest,  "Uranus");
        case 562: copy(dest,  "Elegy");
        case 506: copy(dest,  "Super GT");
        case 540: copy(dest,  "Vincent");
        case 536: copy(dest,  "Blade");
        case 539: copy(dest,  "Vortex");
        case 538: copy(dest,  "Streak");
        case 443: copy(dest,  "Packer");
        case 444: copy(dest,  "Monster");
        case 455: copy(dest,  "Flatbed");
        case 456: copy(dest,  "Yankee");
        case 414: copy(dest,  "Mule");
        case 498: copy(dest,  "Boxville");
        case 499: copy(dest,  "Benson");
        case 524: copy(dest,  "Cement");
        case 525: copy(dest,  "Towtruck");
        case 526: copy(dest,  "Fortune");
        case 529: copy(dest,  "Willard");
        case 530: copy(dest,  "Forklift");
        case 531: copy(dest,  "Tractor");
        case 532: copy(dest,  "Combine");
        case 583: copy(dest,  "Tug");
        case 588: copy(dest,  "Hotdog");
        case 512: copy(dest,  "Cropdust");
        case 514: copy(dest,  "Petrolician");
        case 431: copy(dest,  "Bus");
        case 437: copy(dest,  "Coach");
        case 420: copy(dest,  "Taxi");
        case 438: copy(dest,  "Cabbie");
        case 407: copy(dest,  "Firetruck");
        case 416: copy(dest,  "Ambulance");
        case 596: copy(dest,  "Police (LSPD)");
        case 597: copy(dest,  "Police (SFPD)");
        case 601: copy(dest,  "SWAT");
        case 523: copy(dest,  "Cop Bike");
        case 462: copy(dest,  "Faggio");
        case 468: copy(dest,  "Sanchez");
        case 477: copy(dest,  "ZR-350");
        case 474: copy(dest,  "Hermes");
        case 482: copy(dest,  "Burrito");
        case 483: copy(dest,  "Camper");
        case 439: copy(dest,  "Stallion");
        case 440: copy(dest,  "Rumpo");
        case 436: copy(dest,  "Previon");
        case 491: copy(dest,  "Virgo");
        case 492: copy(dest,  "Greenwood");
        case 493: copy(dest,  "Jetmax");
        case 494: copy(dest,  "Hotring");
        case 495: copy(dest,  "Sandking");
        case 496: copy(dest,  "Blista");
        case 475: copy(dest,  "Sabre");
        case 476: copy(dest,  "Rustler");
        case 544: copy(dest,  "Firelane");
        case 545: copy(dest,  "Hustler");
        case 546: copy(dest,  "Intruder");
        case 547: copy(dest,  "Primo");
        case 549: copy(dest,  "Tampa");
        case 550: copy(dest,  "Sunrise");
        case 551: copy(dest,  "Merit");
        case 552: copy(dest,  "Utility");
        case 553: copy(dest,  "Nevada");
        case 554: copy(dest,  "Yosemite");
        case 533: copy(dest,  "Feltzer");
        case 534: copy(dest,  "Remington");
        case 535: copy(dest,  "Slamvan");
        case 542: copy(dest,  "Clover");
        case 543: copy(dest,  "Sadler");
        case 470: copy(dest,  "Patriot");
        case 471: copy(dest,  "Quad");
        case 461: copy(dest,  "PCJ-600");
        case 521: copy(dest,  "FCR 900");
        case 522: copy(dest,  "NRG 500");
        case 429: copy(dest,  "Banshee");
        case 430: copy(dest,  "Predator");
        case 425: copy(dest,  "Hunter");
        case 424: copy(dest,  "BF Injection");
        case 432: copy(dest,  "Rhino");
        case 433: copy(dest,  "Barracks");
        case 406: copy(dest,  "Dumper");
        case 409: copy(dest,  "Stretch");
        case 410: copy(dest,  "Manana");
        case 413: copy(dest,  "Pony");
        case 412: copy(dest,  "Voodoo");
        case 417: copy(dest,  "Leviathan");
        case 418: copy(dest,  "Moonbeam");
        case 419: copy(dest,  "Esperanto");
        case 421: copy(dest,  "Washington");
        case 422: copy(dest,  "Bobcat");
        case 423: copy(dest,  "Mr. Whoopee");
        case 426: copy(dest,  "Premier");
        case 427: copy(dest,  "Enforcer");
        case 428: copy(dest,  "Securika");
        case 434: copy(dest,  "Hotknife");
        case 435: copy(dest,  "Artict");
        case 448: copy(dest,  "Pizzaboy");
        case 449: copy(dest,  "Tram");
        case 452: copy(dest,  "Speeder");
        case 453: copy(dest,  "Reefer");
        case 454: copy(dest,  "Tropic");
        case 458: copy(dest,  "Solair");
        case 459: copy(dest,  "Topfun");
        case 460: copy(dest,  "Skimmer");
        case 463: copy(dest,  "Freeway");
        case 466: copy(dest,  "Glendale");
        case 467: copy(dest,  "Oceanic");
        case 469: copy(dest,  "Sparrow");
        case 472: copy(dest,  "Coastguard");
        case 473: copy(dest,  "Dinghy");
        case 478: copy(dest,  "Walton");
        case 479: copy(dest,  "Regina");
        case 481: copy(dest,  "BMX");
        case 484: copy(dest,  "Marquis");
        case 485: copy(dest,  "Baggage");
        case 486: copy(dest,  "Dozer");
        case 487: copy(dest,  "Maverick");
        case 488: copy(dest,  "VCNMav");
        case 489: copy(dest,  "Rancher");
        case 490: copy(dest,  "FBI Rancher");
        case 509: copy(dest,  "Bike");
        case 510: copy(dest,  "MT Bike");
        case 511: copy(dest,  "Beagle");
        case 513: copy(dest,  "Stuntcycle");
        case 516: copy(dest,  "Nebula");
        case 517: copy(dest,  "Majestic");
        case 518: copy(dest,  "Buccaneer");
        case 519: copy(dest,  "Shamal");
        case 520: copy(dest,  "Hydra");
        case 573: copy(dest,  "Dune");
        case 574: copy(dest,  "Sweeper");
        case 575: copy(dest,  "Broadway");
        case 576: copy(dest,  "Tornado");
        case 577: copy(dest,  "AT-400");
        case 578: copy(dest,  "DFT-30");
        case 579: copy(dest,  "Huntley");
        case 580: copy(dest,  "Stafford");
        case 585: copy(dest,  "Emperor");
        case 586: copy(dest,  "Wayfarer");
        case 587: copy(dest,  "Euros");
        case 589: copy(dest,  "Club");
        case 590: copy(dest,  "Freibox");
        case 592: copy(dest,  "Andromada");
        case 593: copy(dest,  "Dodo");
        case 595: copy(dest,  "Launch");
        case 600: copy(dest,  "Picador");
        case 602: copy(dest,  "Alpha");
        case 603: copy(dest,  "Phoenix");
        case 609: copy(dest,  "Boxburg");
        case 610: copy(dest,  "Farmtr1");
        case 611: copy(dest,  "Utiltr1");
        case 408: copy(dest,  "Trashmaster");
        case 400: copy(dest,  "Landstalker");
        case 401: copy(dest,  "Bravura");
        case 402: copy(dest,  "Buffalo");
        case 403: copy(dest,  "Linerunner");
        case 404: copy(dest,  "Perenniel");
        case 405: copy(dest,  "Sentinel");
        default: format(dest, len, "Modelo %d", model);
    }
}

