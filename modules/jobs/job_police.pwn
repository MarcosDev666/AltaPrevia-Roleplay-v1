/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/jobs/job_police.pwn
 Trabajo: POLICIA
 Herramientas: patrulla, arresto, multa, liberar, confiscar vehiculo.
=============================================================================*/

#if defined _includes_job_police
    #endinput
#endif
#define _includes_job_police


public JobPoliceMenu(playerid)
{
    if (g_Job[playerid] != JOB_POLICIA)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Solo los policias pueden usar /trabajar de policia.");
        return;
    }
    ShowDialog(playerid, DLG_POLICIA, DIALOG_STYLE_LIST,
        "{0066FF}CENTRO DE POLICIA\n\n Herramientas del oficio:",
        "Ir a un punto de patrulla (/patrulla)\n\nLlegar al punto (/llegar)\n\nSolicitar ascenso (/ascenso)");
}

// ---------------------------------------------------------------------------
//  PATRULLA
// ---------------------------------------------------------------------------
command:patrulla(playerid, params[])
{
    if (!IsJob(playerid, JOB_POLICIA)) return 1;
    if (GetTickCount() - g_PatrolCd[playerid] < 60000)
    {
        SendClientMessage(playerid, COLOR_YELLOW, "[AP] Espera 60 segundos entre patrullas.");
        return 1;
    }
    new pt = random(sizeof(g_PatrolX));
    g_PatrolPoint[playerid] = pt;
    ShowPlayMarker(playerid, g_PatrolX[pt], g_PatrolY[pt], g_PatrolZ[pt], 2, 4, 0, 24.0, -1);
    new t[96];
    format(t, sizeof(t), "[AP] Punto de patrulla %d asignado. Sigue el icono y usa /llegar.", pt + 1);
    SendClientMessage(playerid, COLOR_BLUE, t);
    return 1;
}

command:llegar(playerid, params[])
{
    if (!IsJob(playerid, JOB_POLICIA)) return 1;
    if (g_PatrolPoint[playerid] < 0)
    {
        SendClientMessage(playerid, COLOR_YELLOW, "[AP] Pide un punto antes con /patrulla.");
        return 1;
    }
    new pt = g_PatrolPoint[playerid];
    if (!PlayerNearPoint(playerid, g_PatrolX[pt], g_PatrolY[pt], g_PatrolZ[pt], 15.0))
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No estas en el punto de patrulla.");
        return 1;
    }
    HidePlayMarkerForPlayer(playerid);
    g_PatrolPoint[playerid] = -1;
    g_PatrolCd[playerid] = GetTickCount();
    GiveJobPay(playerid, 6000 + random(3000), "Patrulla");
    return 1;
}

// ---------------------------------------------------------------------------
//  ARRESTO
// ---------------------------------------------------------------------------
command:arrest(playerid, params[])
{
    if (!IsJob(playerid, JOB_POLICIA)) return 1;
    new target;
    if (!GetParamInt(params, 0, target))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /arrest [id]");
        return 1;
    }
    if (!IsLoggedIn(target))
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Ese jugador no existe en linea.");
        return 1;
    }
    if (target == playerid)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No puedes arrestarte a ti mismo.");
        return 1;
    }
    if (g_AdminLevel[target] > ADMIN_HELPER)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No puedes arrestar a un staff.");
        return 1;
    }
    if (g_GodMode[target])
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Ese jugador no puede ser arrestado.");
        return 1;
    }
    new Float:tx, Float:ty, Float:tz;
    GetPlayerPos(target, tx, ty, tz);
    if (!PlayerNearPoint(playerid, tx, ty, tz, 15.0))
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Debes estar cerca de la persona.");
        return 1;
    }
    SetPlayerJail(target, 10, "Arrestado por la policia");
    GiveJobPay(playerid, 5000, "Arresto");
    return 1;
}

// ---------------------------------------------------------------------------
//  MULTA
// ---------------------------------------------------------------------------
command:ticket(playerid, params[])
{
    if (!IsJob(playerid, JOB_POLICIA)) return 1;
    new target, amount;
    if (!GetParamInt(params, 0, target))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /ticket [id] [importe 2000-10000]");
        return 1;
    }
    if (!GetParamInt(params, 1, amount)) amount = 2000 + random(8000);
    if (amount < 2000) amount = 2000;
    if (amount > 10000) amount = 10000;

    if (!IsLoggedIn(target) || target == playerid)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Objeto invalido.");
        return 1;
    }
    if (g_AdminLevel[target] > ADMIN_HELPER)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No puedes multar a un staff.");
        return 1;
    }
    new Float:tx2, Float:ty2, Float:tz2;
    GetPlayerPos(target, tx2, ty2, tz2);
    if (!PlayerNearPoint(playerid, tx2, ty2, tz2, 15.0))
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Debes estar cerca de la persona.");
        return 1;
    }
    if (g_Money[target] < amount)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] El sujeto no tiene dinero para la multa.");
        return 1;
    }
    TakeMoney(target, amount, "Multa de trafico");
    GiveJobPay(playerid, amount, "Multa");
    new t[96];
    format(t, sizeof(t), "[AP] Multa cobrada a %s por %d", g_PlayerName[target], amount);
    SendClientMessage(playerid, COLOR_GREEN, t);
    NotifyStaff(ADMIN_HELPER, "[POLICIA] Multa emitida.");
    return 1;
}

// ---------------------------------------------------------------------------
//  LIBERAR PRESO
// ---------------------------------------------------------------------------
command:liberar(playerid, params[])
{
    if (!IsJob(playerid, JOB_POLICIA)) return 1;
    new target;
    if (!GetParamInt(params, 0, target))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /liberar [id]");
        return 1;
    }
    if (!IsLoggedIn(target))
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Ese jugador no existe en linea.");
        return 1;
    }
    if (g_JailTimer[target] == 0)
    {
        SendClientMessage(playerid, COLOR_YELLOW, "[AP] Ese jugador no esta encarcelado.");
        return 1;
    }
    KillJailTimer(target);
    SendClientMessage(target, COLOR_GREEN, "[AP] Has sido puesto en libertad.");
    SpawnPlayerFull(target);
    return 1;
}

// ---------------------------------------------------------------------------
//  CONFISCAR VEHICULO
// ---------------------------------------------------------------------------
command:impound(playerid, params[])
{
    if (!IsJob(playerid, JOB_POLICIA)) return 1;
    new target;
    if (!GetParamInt(params, 0, target))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /impound [id]");
        return 1;
    }
    if (!IsLoggedIn(target))
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Ese jugador no existe en linea.");
        return 1;
    }
    new veh = GetVehicleId(target);
    if (veh == -1)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Ese jugador no esta en un vehiculo.");
        return 1;
    }
    if (veh < 0 || veh >= VEH_POOL || g_VehModel[veh] <= 0) return 1;
    if (g_VehImpound[veh])
    {
        SendClientMessage(playerid, COLOR_YELLOW, "[AP] Ese vehiculo ya esta en comisarica.");
        return 1;
    }
    new Float:tx3, Float:ty3, Float:tz3;
    GetPlayerPos(target, tx3, ty3, tz3);
    if (!PlayerNearPoint(playerid, tx3, ty3, tz3, 30.0))
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Debes estar cerca del vehiculo.");
        return 1;
    }
    RemovePlayerFromVehicle(target);
    Vehicle_Impound(veh);
    GiveJobPay(playerid, 4000, "Confiscacion");
    return 1;
}

