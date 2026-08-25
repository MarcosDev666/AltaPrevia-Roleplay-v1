/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/maps/interiors.pwn
 Mapeo: interiores (hospital, policia, banco, bomberos) con nombres de zona
 personalizados, marcadores de puntos de interes y posicion de todos los
 puntos de trabajo (pesca, granja, basura, incendios, patrulla, entregas).

 AJUSTE RAPIDO: todos los puntos del mapa estan en InitMapPoints().
=============================================================================*/

#if defined _includes_maps
    #endinput
#endif
#define _includes_maps

// ---------------------------------------------------------------------------
//  POSICION DE TODOS LOS PUNTOS (edita aqui para mover el mapeo)
// ---------------------------------------------------------------------------
public InitMapPoints()
{
    //  puntos de pesca (playa de Ocean Docks)
    new Float:pts_f[] =
    {
        1980.5, -300.5, 0.5,
        2010.0, -279.0, 0.5,
        2050.0, -260.0, 0.5,
        2090.0, -240.0, 0.5,
        2130.0, -220.0, 0.5,
        2170.0, -200.0, 0.5
    };
    for (new i = 0; i < MAX_FISHPOTS; i++)
    {
        g_FishX[i] = pts_f[i * 3];
        g_FishY[i] = pts_f[i * 3 + 1];
        g_FishZ[i] = pts_f[i * 3 + 2];
    }

    //  parcelas de la granja
    new Float:pts_m[] =
    {
        1120.0, -545.0, 93.5,
        1135.0, -560.0, 93.5,
        1115.0, -570.0, 93.5,
        1150.0, -555.0, 93.5,
        1145.0, -540.0, 93.5,
        1130.0, -545.0, 93.5
    };
    for (new i = 0; i < MAX_FARMSPOTS; i++)
    {
        g_FarmX[i] = pts_m[i * 3];
        g_FarmY[i] = pts_m[i * 3 + 1];
        g_FarmZ[i] = pts_m[i * 3 + 2];
    }

    //  contenedores de basura
    new Float:pts_b[] =
    {
        2415.0, -1285.0, 1000.5,
        2425.0, -1295.0, 1000.5,
        2405.0, -1298.0, 1000.5,
        2550.0, -1410.0, 1000.5,
        2510.0, -1320.0, 1000.5,
        2470.0, -1310.0, 1000.5,
        2440.0, -1300.0, 1000.5,
        2585.0, -1385.0, 1000.5
    };
    for (new i = 0; i < MAX_DUMPSTERS; i++)
    {
        g_DumpX[i] = pts_b[i * 3];
        g_DumpY[i] = pts_b[i * 3 + 1];
        g_DumpZ[i] = pts_b[i * 3 + 2];
        g_DumpFull[i] = (i % 2 == 0); // algunos arrancan llenos
        g_DumpRefill[i] = 0;
    }

    //  posibles focos de incendio
    new Float:pts_fi[] =
    {
        2500.0, -1320.0, 1000.5,
        2560.0, -1390.0, 1000.5,
        2470.0, -1350.0, 1000.5,
        2600.0, -1330.0, 1000.5,
        2530.0, -1420.0, 1000.5,
        2480.0, -1280.0, 1000.5
    };
    for (new i = 0; i < MAX_FIRESPOTS; i++)
    {
        g_FireX[i] = pts_fi[i * 3];
        g_FireY[i] = pts_fi[i * 3 + 1];
        g_FireZ[i] = pts_fi[i * 3 + 2];
        g_FireActive[i] = 0;
    }

    //  puntos de patrulla
    new Float:pts_pa[] =
    {
        2520.0, -1360.0, 1000.5,
        2540.0, -1340.0, 1000.5,
        2490.0, -1300.0, 1000.5,
        2560.0, -1400.0, 1000.5,
        2500.0, -1350.0, 1000.5,
        2450.0, -1290.0, 1000.5,
        2580.0, -1370.0, 1000.5,
        2470.0, -1320.0, 1000.5
    };
    for (new i = 0; i < MAX_PATROLPTS; i++)
    {
        g_PatrolX[i] = pts_pa[i * 3];
        g_PatrolY[i] = pts_pa[i * 3 + 1];
        g_PatrolZ[i] = pts_pa[i * 3 + 2];
    }

    //  destinos de entrega (camionero)
    new Float:pts_de[] =
    {
        2650.0, -1500.0, 1000.5,
        2350.0, -1250.0, 1000.5,
        2700.0, -1350.0, 1000.5,
        2300.0, -1450.0, 1000.5,
        2600.0, -1550.0, 1000.5,
        2400.0, -1200.0, 1000.5,
        2750.0, -1400.0, 1000.5,
        2250.0, -1350.0, 1000.5
    };
    for (new i = 0; i < MAX_DELIVERYPTS; i++)
    {
        g_DelivX[i] = pts_de[i * 3];
        g_DelivY[i] = pts_de[i * 3 + 1];
        g_DelivZ[i] = pts_de[i * 3 + 2];
    }
}

// ---------------------------------------------------------------------------
//  NOMBRES DE ZONA (mapeo por interiores)
// ---------------------------------------------------------------------------
stock SetZoneForInterior(playerid, interior)
{
    switch (interior)
    {
        case INT_HOSPITAL: SetPlayerZoneName(playerid, "Hospital Central - Glen Park");
        case INT_POLICE:   SetPlayerZoneName(playerid, "Cuartel de Policia - Los Santos");
        case INT_BANK:     SetPlayerZoneName(playerid, "Banco de Alta Previa");
        case INT_FIRE:     SetPlayerZoneName(playerid, "Bomberos de Alta Previa");
        default:           SetPlayerZoneName(playerid, "Los Santos - San Andreas");
    }
}

public OnPlayerChangeZoneHandle(playerid, newzone, oldzone)
{
    if (!g_LoggedIn[playerid]) return;
    new interior = GetPlayerInterior(playerid);
    if (interior > 0)
        SetZoneForInterior(playerid, interior);
    else
        SetPlayerZoneName(playerid, "Los Santos - San Andreas");
}

public OnPlayerEnterInteriorHandle(playerid)
{
    if (!g_LoggedIn[playerid]) return;
    SetZoneForInterior(playerid, GetPlayerInterior(playerid));
}

public OnPlayerLeaveInteriorHandle(playerid, interior)
{
    if (!g_LoggedIn[playerid]) return;
    SetPlayerZoneName(playerid, "Los Santos - San Andreas");
}

// ---------------------------------------------------------------------------
//  MARCADORES (POI) para cada jugador al conectar
// ---------------------------------------------------------------------------
public ShowPOIMarkers(playerid)
{
    // puntos principales
    ShowPlayMarker(playerid, 255.0, -1335.0, 1001.0, 5, 5, 416, 24.0, -1);   // hospital
    ShowPlayMarker(playerid, 2527.8, -1367.8, 1001.0, 2, 5, 596, 24.0, -1); // policia
    ShowPlayMarker(playerid, 2225.0, -1717.0, 1001.0, 15, 5, 431, 24.0, -1);// banco
    ShowPlayMarker(playerid, 2549.0, -1369.0, 1001.0, 1, 5, 407, 24.0, -1); // bomberos
    ShowPlayMarker(playerid, 2463.0, -1312.0, 1001.0, 4, 5, 411, 24.0, -1); // concesionarios
    ShowPlayMarker(playerid, 2497.0, -1330.0, 1001.0, 4, 5, 555, 24.0, -1);
    ShowPlayMarker(playerid, 2430.0, -1296.0, 1001.0, 4, 5, 414, 24.0, -1);
    ShowPlayMarker(playerid, 1869.0, -336.0, 5.0, 12, 5, 0, 24.0, -1);      // mercado negro
    ShowPlayMarker(playerid, 2555.0, -1407.0, 1001.0, 8, 5, 514, 24.0, -1); // gasolinera
    ShowPlayMarker(playerid, 2010.0, -279.0, 1.0, 3, 5, 473, 24.0, -1);     // pesca
    ShowPlayMarker(playerid, 1131.0, -552.0, 94.0, 7, 5, 531, 24.0, -1);    // granja
}

//  colores de tag por faccion
public UpdateNameTag(playerid)
{
    if (g_Gang[playerid] > 0)
        SetPlayerNameTagColor(playerid, 0xFFFF4444);
    else if (g_AdminLevel[playerid] >= ADMIN_HELPER)
        SetPlayerNameTagColor(playerid, 0xFF7DF9FF);
    else if (g_Job[playerid] == JOB_POLICIA)
        SetPlayerNameTagColor(playerid, 0xFF4466FF);
    else if (g_Job[playerid] == JOB_EMS)
        SetPlayerNameTagColor(playerid, 0xFFFF4444);
    else if (g_Job[playerid] == JOB_BOMBERO)
        SetPlayerNameTagColor(playerid, 0xFFFF8800);
    else if (g_Job[playerid] != JOB_CIVIL)
        SetPlayerNameTagColor(playerid, 0xFFFFCC00);
    else
        SetPlayerNameTagColor(playerid, COLOR_WHITE);
}

