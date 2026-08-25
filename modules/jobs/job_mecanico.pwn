/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/jobs/job_mecanico.pwn
 Trabajo: MECANICO
 Herramientas: reparar vehiculos danados cerca.
=============================================================================*/

#if defined _includes_job_mecanico
    #endinput
#endif
#define _includes_job_mecanico

public JobMechanicMenu(playerid)
{
    if (g_Job[playerid] != JOB_MECANICO)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Solo los mecanicos pueden usar /trabajar de mecanico.");
        return;
    }
    ShowDialog(playerid, DLG_MECANICO, DIALOG_STYLE_LIST,
        "{FFAA00}TALLER ALTA PREVIA\n\n Herramientas del oficio:",
        "Reparar vehiculo cercano (/reparar)\n\nSolicitar ascenso (/ascenso)");
}

command:reparar(playerid, params[])
{
    if (!IsJob(playerid, JOB_MECANICO)) return 1;

    // buscar el vehiculo danado mas cercano (25 m)
    new best = -1, bestDist = 26;
    new Float:px, Float:py, Float:pz;
    GetPlayerPos(playerid, px, py, pz);

    for (new veh = 0; veh < VEH_POOL; veh++)
    {
        if (g_VehModel[veh] <= 0) continue;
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
        SendClientMessage(playerid, COLOR_RED, "[AP] No hay vehiculos cerca para reparar.");
        return 1;
    }

    new Float:health = GetVehicleHealth(best);
    if (health >= 990.0)
    {
        SendClientMessage(playerid, COLOR_YELLOW, "[AP] Ese vehiculo no esta danado.");
        return 1;
    }

    new damage = floatround(1000.0 - health);
    new pay = 3000 + (damage / 10);
    if (pay > 25000) pay = 25000;

    SetVehicleHealth(best, 1000.0);
    GiveJobPay(playerid, pay, "Reparacion");

    // si el dueno esta en linea le cobramos el servicio
    if (g_VehOwner[best] > 0)
    {
        new owner = FindPlayerIdByDB(g_VehOwner[best]);
        if (owner != -1 && owner != playerid && g_Money[owner] >= 2000)
        {
            TakeMoney(owner, 2000, "Reparacion de vehiculo");
        }
    }
    new t[96];
    format(t, sizeof(t), "[AP] Vehiculo reparado (%d%% de dano). Cobro: %d", damage, pay);
    SendClientMessage(playerid, COLOR_GREEN, t);
    return 1;
}

