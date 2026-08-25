/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/jobs/job_camionero.pwn
 Trabajo: CAMIONERO
 Mecanica: recibe entregas (almacen -> punto alejano), conduce el camion
 y usa /entregar en el destino para cobrar por distancia.
=============================================================================*/

#if defined _includes_job_camionero
    #endinput
#endif
#define _includes_job_camionero


public JobTruckerMenu(playerid)
{
    if (g_Job[playerid] != JOB_CAMIONERO)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Solo los camioneros pueden usar /trabajar de camiones.");
        return;
    }
    ShowDialog(playerid, DLG_CAMIONERO, DIALOG_STYLE_LIST,
        "{FF8800}TRANSPORTES ALTA PREVIA\n\n Herramientas del oficio:",
        "Aceptar una entrega (/entrega)\n\nEntregar en destino (/entregar)");
}

command:entrega(playerid, params[])
{
    if (!IsJob(playerid, JOB_CAMIONERO)) return 1;
    if (g_DelivTarget[playerid] != -1)
    {
        SendClientMessage(playerid, COLOR_YELLOW, "[AP] Ya tienes una entrega en curso. Usa /entregar.");
        return 1;
    }
    new wh = FindPOI(POI_WAREHOUSE);
    if (wh == -1) return 1;
    new Float:wx, Float:wy, Float:wz;
    GetPOIPos(wh, wx, wy, wz);
    if (!PlayerNearPoint(playerid, wx, wy, wz, 40.0))
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Debes estar en el almacen para aceptar entregas.");
        return 1;
    }
    new veh = GetVehicleId(playerid);
    if (veh == -1 || veh < 0 || veh >= VEH_POOL || g_VehModel[veh] != 414)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Necesitas tu camion (Mule) para hacer entregas.");
        return 1;
    }
    new dest = random(MAX_DELIVERYPTS);
    g_DelivTarget[playerid] = dest;
    ShowPlayMarker(playerid, g_DelivX[dest], g_DelivY[dest], g_DelivZ[dest], 5, 5, 0, 24.0, -1);
    new t[128];
    format(t, sizeof(t), "[AP] Entrega %d aceptada. Destino: (%d, %d). Cobra con /entregar.", dest + 1, floatround(g_DelivX[dest]), floatround(g_DelivY[dest]));
    SendClientMessage(playerid, COLOR_ORANGE, t);
    return 1;
}

command:entregar(playerid, params[])
{
    if (!IsJob(playerid, JOB_CAMIONERO)) return 1;
    if (g_DelivTarget[playerid] == -1)
    {
        SendClientMessage(playerid, COLOR_YELLOW, "[AP] No tienes ninguna entrega. Usa /entrega.");
        return 1;
    }
    new dest = g_DelivTarget[playerid];
    if (!PlayerNearPoint(playerid, g_DelivX[dest], g_DelivY[dest], g_DelivZ[dest], 15.0))
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No estas en el destino.");
        return 1;
    }
    HidePlayMarkerForPlayer(playerid);
    g_DelivTarget[playerid] = -1;

    // pago segun distancia almacen -> destino
    new wh = FindPOI(POI_WAREHOUSE);
    new Float:wx2 = 2233.0, Float:wy2 = -1688.0, Float:wz2 = 1000.1;
    if (wh != -1)
    {
        GetPOIPos(wh, wx2, wy2, wz2);
    }
    new Float:dist = PointDistance(wx2, wy2, wz2, g_DelivX[dest], g_DelivY[dest], g_DelivZ[dest]);
    new pay = 3000 + floatround(dist) * 60;
    if (pay > 30000) pay = 30000;
    GiveJobPay(playerid, pay, "Entrega");
    return 1;
}

