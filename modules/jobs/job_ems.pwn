/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/jobs/job_ems.pwn
 Trabajo: PARAMEDICO (EMS)
 Herramientas: hospitalizar a jugadores heridos o caidos.
=============================================================================*/

#if defined _includes_job_ems
    #endinput
#endif
#define _includes_job_ems

public JobEMSMenu(playerid)
{
    if (g_Job[playerid] != JOB_EMS)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Solo los paramedicos pueden usar /trabajar de EMS.");
        return;
    }
    ShowDialog(playerid, DLG_EMS, DIALOG_STYLE_LIST,
        "{FF6666}UNIDAD MEDICA MOVIL\n\n Herramientas del oficio:",
        "Hospitalizar jugador (/sanar [id])\n\nSolicitar ascenso (/ascenso)");
}

command:sanar(playerid, params[])
{
    if (!IsJob(playerid, JOB_EMS)) return 1;
    new target;
    if (!GetParamInt(params, 0, target))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /sanar [id]");
        return 1;
    }
    if (!IsLoggedIn(target))
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Ese jugador no existe en linea.");
        return 1;
    }
    if (target == playerid)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No puedes hospitalizarte a ti mismo.");
        return 1;
    }
    if (!PlayerNearPoint(playerid, GetTargetPos(target), 20.0))
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Debes estar cerca del herido.");
        return 1;
    }

    // llevar al hospital (interior 2)
    RemovePlayerFromVehicle(target);
    SetPlayerInterior(target, INT_HOSPITAL);
    SetPlayerPos(target, 135.7, -1581.5, 1001.5);
    SetPlayerHealth(target, 100.0);
    SetPlayerArmour(target, 50.0);
    CreatePlayerZoneTD(target);

    GiveJobPay(playerid, 8000, "Hospitalizacion");
    new t[96];
    format(t, sizeof(t), "[AP] %s fue hospitalizado.", g_PlayerName[target]);
    SendClientMessage(playerid, COLOR_GREEN, t);
    SendClientMessage(target, COLOR_GREEN, "[AP] Has sido hospitalizado. Ya estas curado.");
    return 1;
}

