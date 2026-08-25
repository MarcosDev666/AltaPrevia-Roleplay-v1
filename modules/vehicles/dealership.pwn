/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/vehicles/dealership.pwn
 Tres concesionarias completas por dialogs:
   1. ALTA MOTORS    (deportivos)
   2. PREVIA MOTORS  (lujo)
   3. BUCANEERO TRUCKS (camiones y todoterreno)
 Cada una con catalogo, confirmacion de compra y vehiculo al instante.
=============================================================================*/

#if defined _includes_dealership
    #endinput
#endif
#define _includes_dealership

enum dealer_car { dc_model, dc_price, dc_name[40] }

// ---------------------------------------------------------------------------
//  CATALOGOS
// ---------------------------------------------------------------------------
new g_Dealer1[][dealer_car] =
{
    { 411,  1850000, "Infernus" },
    { 480,  1450000, "Comet" },
    { 415,  1200000, "Cheetah" },
    { 560,   980000, "Sultan" },
    { 561,   890000, "Stratum" },
    { 506,   950000, "Super GT" },
    { 565,  1100000, "Flash" },
    { 559,  1050000, "Jester" },
    { 550,   720000, "Sunrise" },
    { 476,   680000, "Rustler" },
    { 496,   450000, "Blista" }
};

new g_Dealer2[][dealer_car] =
{
    { 555,  1650000, "Windsor" },
    { 541,  1550000, "Bullet" },
    { 558,  1350000, "Uranus" },
    { 562,  1250000, "Elegy" },
    { 536,  1750000, "Blade" },
    { 539,  1450000, "Vortex" },
    { 540,  1300000, "Vincent" },
    { 538,  1150000, "Streak" },
    { 587,   990000, "Euros" },
    { 586,  1500000, "Wayfarer" }
};

new g_Dealer3[][dealer_car] =
{
    { 414,   520000, "Mule" },
    { 498,   480000, "Boxville" },
    { 499,   540000, "Benson" },
    { 444,   750000, "Monster" },
    { 495,   690000, "Sandking" },
    { 524,   620000, "Cement" },
    { 531,   450000, "Tractor" },
    { 583,   580000, "Tug" },
    { 588,   380000, "Hotdog" },
    { 512,   420000, "Cropdust" },
    { 529,   470000, "Willard" },
    { 530,   400000, "Forklift" }
};

stock DealerName(dealer, dest[], len)
{
    if (dealer == 1) copy(dest,  "ALTA MOTORS");
    else if (dealer == 2) copy(dest,  "PREVIA MOTORS");
    else copy(dest,  "BUCANEERO TRUCKS");
}

// ---------------------------------------------------------------------------
//  COMANDO PRINCIPAL
// ---------------------------------------------------------------------------
command:concesionario(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;

    // buscar la concesionaria mas cercana
    new best = -1, bestDist = 9999;
    for (new d = POI_DEALER1; d <= POI_DEALER3; d++)
    {
        new idx = FindPOI(d);
        if (idx == -1) continue;
        new Float:x, Float:y, Float:z;
        GetPOIPos(idx, x, y, z);
        new Float:px, Float:py, Float:pz;
        GetPlayerPos(playerid, px, py, pz);
        new Float:dist = PointDistance(px, py, pz, x, y, z);
        if (dist < bestDist)
        {
            bestDist = dist;
            best = d;
        }
    }
    if (best == -1)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No hay concesionarias cerca.");
        return 1;
    }
    if (bestDist > 60.0)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Estás muy lejos de cualquier concesionario.");
        return 1;
    }

    new dealer = best - POI_DEALER1 + 1;
    g_ConDealer[playerid] = dealer;

    new list[1024];
    copy(list,  "");
    new i, s[48], ln[96];
    if (dealer == 1)
    {
        for (i = 0; i < sizeof(g_Dealer1); i++)
        {
            FormatMoney(g_Dealer1[i][dc_price], s, sizeof(s));
            format(ln, sizeof(ln), "{FFFFFF}%s {7DF9FF}- {00CC00}%s", g_Dealer1[i][dc_name], s);
            strcat(list, ln);
            if (i < sizeof(g_Dealer1) - 1) strcat(list, "\n");
        }
    }
    else if (dealer == 2)
    {
        for (i = 0; i < sizeof(g_Dealer2); i++)
        {
            FormatMoney(g_Dealer2[i][dc_price], s, sizeof(s));
            format(ln, sizeof(ln), "{FFFFFF}%s {7DF9FF}- {00CC00}%s", g_Dealer2[i][dc_name], s);
            strcat(list, ln);
            if (i < sizeof(g_Dealer2) - 1) strcat(list, "\n");
        }
    }
    else
    {
        for (i = 0; i < sizeof(g_Dealer3); i++)
        {
            FormatMoney(g_Dealer3[i][dc_price], s, sizeof(s));
            format(ln, sizeof(ln), "{FFFFFF}%s {7DF9FF}- {00CC00}%s", g_Dealer3[i][dc_name], s);
            strcat(list, ln);
            if (i < sizeof(g_Dealer3) - 1) strcat(list, "\n");
        }
    }

    new dname[32], cap[96];
    DealerName(dealer, dname, sizeof(dname));
    format(cap, sizeof(cap), "{7DF9FF}%s\n\n Elige un vehiculo para comprar", dname);
    ShowDialog(playerid, DLG_CON_CARS, DIALOG_STYLE_LIST, cap, list);
    return 1;
}


public HandleConCar(playerid, listitem)
{
    if (listitem < 0) return;
    new dealer = g_ConDealer[playerid];
    new model, price;
    if (dealer == 1)     { if (listitem >= sizeof(g_Dealer1)) return; model = g_Dealer1[listitem][dc_model]; price = g_Dealer1[listitem][dc_price]; }
    else if (dealer == 2) { if (listitem >= sizeof(g_Dealer2)) return; model = g_Dealer2[listitem][dc_model]; price = g_Dealer2[listitem][dc_price]; }
    else                { if (listitem >= sizeof(g_Dealer3)) return; model = g_Dealer3[listitem][dc_model]; price = g_Dealer3[listitem][dc_price]; }

    new s[48], mn[40];
    FormatMoney(price, s, sizeof(s));
    GetVehicleModelName(model, mn, sizeof(mn));
    new cap[160];
    format(cap, sizeof(cap), "{7DF9FF}CONFIRMAR COMPRA\n\nVehiculo: {FFFFFF}%s\nPrecio: {00CC00}%s\n\n¿Seguro que quieres comprarlo?", mn, s);
    g_ConPick[playerid] = listitem;
    g_ConPickModel[playerid] = model;
    g_ConPickPrice[playerid] = price;
    ShowDialog(playerid, DLG_CON_CONFIRM, DIALOG_STYLE_MSGBOX, cap, "Comprar", "Cancelar");
}


public HandleConConfirm(playerid, bool:confirm)
{
    if (!confirm) return;
    new model = g_ConPickModel[playerid];
    new price = g_ConPickPrice[playerid];
    g_ConPickModel[playerid] = 0;
    g_ConPickPrice[playerid] = 0;
    if (model == 0) return;

    if (g_Money[playerid] < price)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No tienes dinero suficiente.");
        return;
    }

    new Float:px, Float:py, Float:pz, Float:ang;
    GetPlayerPos(playerid, px, py, pz);
    pa = GetPlayerFacingAngle(playerid);

    new veh = Vehicle_Create(model, px + 5.0, py, pz + 0.5, pa, 0, 1);
    if (veh == -1)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Error: no se pudo crear el vehiculo.");
        return;
    }

    TakeMoney(playerid, price, "Compra de vehiculo");
    g_VehOwner[veh] = g_PlayerId[playerid];
    copy(g_VehOwnerName[veh],  g_PlayerName[playerid]);
    g_VehPrice[veh] = price;
    SetVehicleNameTag(veh, g_VehPlate[veh]);
    Vehicle_InsertDB(veh);

    new mn[40];
    GetVehicleModelName(model, mn, sizeof(mn));
    SendClientMessage(playerid, COLOR_GREEN, "[AP] Compra realizada: ");
    SendClientMessage(playerid, COLOR_GREEN, mn);
    SendClientMessage(playerid, COLOR_YELLOW, "[AP] El vehiculo es tuyo. Usa /garaje para guardarlo/sacarlo.");
    NotifyStaff(ADMIN_MODERADOR, "[CONCESIONARIO] Un vehiculo fue comprado.");
}

// ---------------------------------------------------------------------------
//  EXHIBICIONES (vehiculos decorativos en el aparcamiento)
// ---------------------------------------------------------------------------
public CreateDealerExhibits()
{
    new exhibit[3][3] =
    {
        { 411, 480, 555 },
        { 555, 541, 536 },
        { 414, 444, 495 }
    };

    for (new d = POI_DEALER1; d <= POI_DEALER3; d++)
    {
        new idx = FindPOI(d);
        if (idx == -1) continue;
        new Float:x = g_POI[idx][px], Float:y = g_POI[idx][py], Float:z = g_POI[idx][pz] + 0.5;
        new a = d - POI_DEALER1;
        for (new i = 0; i < 3; i++)
        {
            new veh = CreateVehicle(exhibit[a][i], x + (i * 14.0) + 8.0, y + 6.0, z, g_POI[idx][pa], 0, 0);
            if (veh != -1 && veh < VEH_POOL)
            {
                g_VehModel[veh] = exhibit[a][i];
                g_VehFuel[veh] = 100.0;
                g_VehDBId[veh] = 0; // no persiste (decorativo)
                SetVehicleNameTag(veh, "{7DF9FF}EXHIBICION");
                SetVehicleHealth(veh, 1000.0);
            }
        }
    }
}

