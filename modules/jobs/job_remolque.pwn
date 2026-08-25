/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/jobs/job_remolque.pwn
 Trabajo: REMOLQUE
 Herramientas: gruar vehiculos abandonados/danados a la comisarica.
=============================================================================*/

#if defined _includes_job_remolque
    #endinput
#endif
#define _includes_job_remolque

public JobTowMenu(playerid)
{
    if (g_Job[playerid] != JOB_REMOLQUE)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Solo los de remolque pueden usar /trabajar de grua.");
        return;
    }
    ShowDialog(playerid, DLG_REMOLQUE, DIALOG_STYLE_LIST,
        "{00CCFF}SERVICIO DE GRUAS\n\n Herramientas del oficio:",
        "Grumar vehiculo cercano (/remolcar)\n\nSolicitar ascenso (/ascenso)");
}

command:remolcar(playerid, params[])
{
    if (!IsJob(playerid, JOB_REMOLQUE)) return 1;

    new best = -1, bestDist = 26;
    new Float:px, Float:py, Float:pz;
    GetPlayerPos(playerid, px, py, pz);

    for (new veh = 0; veh < VEH_POOL; veh++)
    {
        if (g_VehModel[veh] <= 0) continue;
        if (g_VehImpound[veh]) continue;
        if (g_VehOwner[veh] == g_PlayerId[playerid]) continue;
        new Float:vx, Float:vy, Float:vz;
        GetVehiclePos(veh, vx, vy, vz);
        if (GetPlayerInterior(playerid) != GetVehicleInterior(veh)) continue;
        new Float:d = PointDistance(px, py, pz, vx, vy, vz);
        if (d < bestDist)
        {
            bestDist = d;
            best = veh;
        }
    }
    if (best == -1)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No hay vehiculos que gruar cerca.");
        return 1;
    }

    // sacar a cualquier ocupante
    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        if (g_Connected[i] && GetVehicleId(i) == best)
            RemovePlayerFromVehicle(i);
    }

    SetVehicleInterior(best, INT_POLICE);
    SetVehiclePosition(best, IMPOUND_X, IMPOUND_Y, IMPOUND_Z, 90.0);
    g_VehImpound[best] = 1;
    Vehicle_UpdateDB(best);

    GiveJobPay(playerid, 6000, "Remolque");
    SendClientMessage(playerid, COLOR_GREEN, "[AP] Vehiculo gruardo en la comisarica.");
    return 1;
}

