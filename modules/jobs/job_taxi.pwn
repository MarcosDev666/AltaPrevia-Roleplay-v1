/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/jobs/job_taxi.pwn
 Trabajo: TAXISTA
 Mecanica:
   - El taxista usa /trabajar > "Iniciar turno" (debe estar en su taxi).
   - Los pasajeros usan /taxi: suben al taxi mas cercano.
   - /taxicobrar: cobra segun la distancia recorrida.
=============================================================================*/

#if defined _includes_job_taxi
    #endinput
#endif
#define _includes_job_taxi


public JobTaxiMenu(playerid)
{
    if (g_Job[playerid] != JOB_TAXI)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Solo los taxistas pueden usar /trabajar de taxi.");
        return;
    }
    ShowDialog(playerid, DLG_TAXI, DIALOG_STYLE_LIST,
        "{FFCC00}TAXI ALTA PREVIA\n\n Herramientas del oficio:",
        "Iniciar / cerrar turno (/taxiturismo)\n\nCobrar a mi pasajero (/taxicobrar)");
}

command:taxiturismo(playerid, params[])
{
    if (!IsJob(playerid, JOB_TAXI)) return 1;
    if (g_TaxiTurno[playerid])
    {
        g_TaxiTurno[playerid] = 0;
        if (g_TaxiPassenger[playerid] != -1)
        {
            RemovePlayerFromVehicle(g_TaxiPassenger[playerid]);
            g_TaxiPassenger[playerid] = -1;
        }
        SendClientMessage(playerid, COLOR_GREEN, "[AP] Fin del turno. ¡Buen trabajo!");
        return 1;
    }
    new veh = GetVehicleId(playerid);
    if (veh == -1 || veh < 0 || veh >= VEH_POOL || g_VehModel[veh] != 420)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Necesitas estar en tu taxi (modelo Taxi) para iniciar turno.");
        return 1;
    }
    g_TaxiTurno[playerid] = 1;
    SendClientMessage(playerid, COLOR_GREEN, "[AP] Turno iniciado. Los pasajeros te llamaron con /taxi.");
    return 1;
}

//  PASAJERO: llamar taxi
command:taxi(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;
    if (g_Job[playerid] == JOB_TAXI)
    {
        SendClientMessage(playerid, COLOR_YELLOW, "[AP] Tu eres el taxista, usa /trabajar.");
        return 1;
    }
    new Float:px, Float:py, Float:pz;
    GetPlayerPos(playerid, px, py, pz);

    new best = -1, bestDist = 81;
    for (new t = 0; t < MAX_PLAYERS; t++)
    {
        if (!g_Connected[t] || !g_LoggedIn[t]) continue;
        if (g_Job[t] != JOB_TAXI || !g_TaxiTurno[t]) continue;
        if (g_TaxiPassenger[t] != -1) continue;
        new tv = GetVehicleId(t);
        if (tv == -1 || tv < 0 || tv >= VEH_POOL) continue;
        if (GetPlayerInterior(t) != GetPlayerInterior(playerid)) continue;
        new Float:tx, Float:ty, Float:tz;
        GetPlayerPos(t, tx, ty, tz);
        new Float:d = PointDistance(px, py, pz, tx, ty, tz);
        if (d < bestDist)
        {
            bestDist = d;
            best = t;
        }
    }
    if (best == -1)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No hay taxistas cerca. Intenta en otra zona.");
        return 1;
    }
    new tv = GetVehicleId(best);
    PutPlayerInVehicle(playerid, tv, 1);
    g_TaxiPassenger[best] = playerid;
    g_TaxiStartX[best] = px;
    g_TaxiStartY[best] = py;
    SendClientMessage(playerid, COLOR_GREEN, "[AP] Te ha subido un taxi. El taxista cobrara al llegar.");
    SendClientMessage(best, COLOR_GREEN, "[AP] Pasajero a bordo. Cobra con /taxicobrar al llegar.");
    return 1;
}

//  TAXISTA: cobrar
command:taxicobrar(playerid, params[])
{
    if (!IsJob(playerid, JOB_TAXI)) return 1;
    if (g_TaxiPassenger[playerid] == -1)
    {
        SendClientMessage(playerid, COLOR_YELLOW, "[AP] No tienes pasajero a bordo.");
        return 1;
    }
    new passenger = g_TaxiPassenger[playerid];
    if (!IsLoggedIn(passenger))
    {
        g_TaxiPassenger[playerid] = -1;
        return 1;
    }
    new Float:px, Float:py, Float:pz;
    GetPlayerPos(playerid, px, py, pz);
    new Float:dist = PointDistance(g_TaxiStartX[playerid], g_TaxiStartY[playerid], pz, px, py, pz);
    new fare = 500 + (floatround(dist) * 150);
    if (fare < 500) fare = 500;
    if (fare > 20000) fare = 20000;

    RemovePlayerFromVehicle(passenger);
    GiveJobPay(playerid, fare, "Taxi");
    new s[48];
    FormatMoney(fare, s, sizeof(s));
    new t[96];
    format(t, sizeof(t), "[AP] Pasajero bajado. Flete cobrado: %s", s);
    SendClientMessage(playerid, COLOR_GREEN, t);
    format(t, sizeof(t), "[AP] Tu trayecto a %s costo %s", g_PlayerName[playerid], s);
    SendClientMessage(passenger, COLOR_YELLOW, t);
    g_TaxiPassenger[playerid] = -1;
    return 1;
}

