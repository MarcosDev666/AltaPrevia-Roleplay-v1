/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/jobs/jobs.pwn
 Marco comun del sistema de trabajos: lista, cambio de trabajo, ascensos y
 el tick global que resuelve las acciones de trabajo (pescar, farmear,
 apagar incendios, recolectar...).
 Cada trabajo concreto esta en su propio archivo job_*.pwn.
=============================================================================*/

#if defined _includes_jobs
    #endinput
#endif
#define _includes_jobs

// ---------------------------------------------------------------------------
//  MENU DE TRABAJOS
// ---------------------------------------------------------------------------
command:trabajos(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;
    ShowDialog(playerid, DLG_TRABAJOS, DIALOG_STYLE_LIST,
        "{7DF9FF}CENTRO DE EMPLEO - ALTA PREVIA\n\n Elige un trabajo para ver informacion:",
        "Policia\nParamedico\nMecanico\nRemolque\nBombero\nTaxista\nCamionero\nPescador\nGranjero\nBasurero\n\nSalir");
    return 1;
}

public HandleTrabajos(playerid, listitem)
{
    if (listitem < 0) return;
    if (listitem == 10) return;
    new job = listitem + 1; // 1..10
    new jn[32], cap[256];
    JobName(job, jn, sizeof(jn));
    new sal[48];
    FormatMoney(JobSalary(job), sal, sizeof(sal));
    format(cap, sizeof(cap),
        "{7DF9FF}TRABAJO: %s\n\nSalario base: {00CC00}%s\n\nEl salario sube con cada ascenso (maximo nivel 5).\n\n¿Quieres este trabajo?",
        jn, sal);
    g_JobPick[playerid] = job;
    ShowDialog(playerid, DLG_TRABAJO_INFO, DIALOG_STYLE_MSGBOX, cap, "Aceptar", "Cancelar");
}


public HandleJobConfirm(playerid, bool:confirm)
{
    if (!confirm) return;
    new job = g_JobPick[playerid];
    g_JobPick[playerid] = 0;
    if (job < JOB_POLICIA || job > JOB_BASURERO) return;

    // si ya lo tenia, no pasa nada (reafirma)
    new oldjob = g_Job[playerid];
    JobTakeVehicle(playerid);
    g_Job[playerid] = job;
    g_JobLevel[playerid] = 1;
    g_Faction[playerid] = JobFaction(job);
    g_Gang[playerid] = 0;

    JobGiveVehicle(playerid);
    Player_Save(playerid);
    UpdateNameTag(playerid);

    new jn[32];
    JobName(job, jn, sizeof(jn));
    SendClientMessage(playerid, COLOR_GREEN, "[AP] Ahora trabajas de: ");
    SendClientMessage(playerid, COLOR_GREEN, jn);
    SendClientMessage(playerid, COLOR_YELLOW, "[AP] Usa /trabajar para ver tus herramientas de trabajo.");
    if (oldjob != JOB_CIVIL)
        NotifyStaff(ADMIN_MODERADOR, "[TRABAJOS] Un jugador cambio de trabajo.");
}

stock JobFaction(job)
{
    return job + 1; // faccion 2..11 (1 = gobierno)
}

// ---------------------------------------------------------------------------
//  /TRABAJAR : despacha al menu del trabajo actual
// ---------------------------------------------------------------------------
command:trabajar(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;
    switch (g_Job[playerid])
    {
        case JOB_POLICIA:   JobPoliceMenu(playerid);
        case JOB_EMS:       JobEMSMenu(playerid);
        case JOB_MECANICO:  JobMechanicMenu(playerid);
        case JOB_REMOLQUE:  JobTowMenu(playerid);
        case JOB_BOMBERO:   JobFireMenu(playerid);
        case JOB_TAXI:      JobTaxiMenu(playerid);
        case JOB_CAMIONERO: JobTruckerMenu(playerid);
        case JOB_PESCADOR:  JobFishMenu(playerid);
        case JOB_GRANJERO:  JobFarmMenu(playerid);
        case JOB_BASURERO:  JobGarbageMenu(playerid);
        default:
            SendClientMessage(playerid, COLOR_RED, "[AP] Eres civil. Consigue un trabajo con /trabajos.");
    }
    return 1;
}

// ---------------------------------------------------------------------------
//  ASCENSO
// ---------------------------------------------------------------------------
command:ascenso(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;
    if (g_Job[playerid] == JOB_CIVIL)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Necesitas un trabajo para pedir ascenso.");
        return 1;
    }
    if (g_JobLevel[playerid] >= 5)
    {
        SendClientMessage(playerid, COLOR_YELLOW, "[AP] Ya tienes el nivel maximo de trabajo.");
        return 1;
    }
    // requisito: XP
    new need = g_Level[playerid] * 5000 + g_JobLevel[playerid] * 3000;
    if (g_XP[playerid] < need)
    {
        new t[96];
        format(t, sizeof(t), "[AP] Necesitas %d de XP para ascender (tienes %d). Trabaja mas!", need, g_XP[playerid]);
        SendClientMessage(playerid, COLOR_RED, t);
        return 1;
    }
    g_JobLevel[playerid]++;
    Player_Save(playerid);
    new t[64];
    format(t, sizeof(t), "[AP] !Ascenso! Ahora eres nivel %d en tu trabajo.", g_JobLevel[playerid]);
    SendClientMessage(playerid, COLOR_ORANGE, t);
    return 1;
}

// ---------------------------------------------------------------------------
//  TICK GLOBAL DE TRABAJOS (cada 1000 ms)
// ---------------------------------------------------------------------------
stock JobStateDuration(pstate)
{
    switch (pstate)
    {
        case STATE_FISHING:  return 12000;
        case STATE_FARMING:  return 10000;
        case STATE_FIRING:   return 8000;
        case STATE_TAXI:     return 0;
        case STATE_DELIVERY: return 0;
        case STATE_GARBAGE:  return 5000;
        default:             return 0;
    }
}

public WorkTick()
{
    new now = GetTickCount();
    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        if (!g_Connected[i] || !g_LoggedIn[i]) continue;
        if (g_State[i] == STATE_NONE) continue;

        new dur = JobStateDuration(g_State[i]);
        if (dur <= 0) continue; // los estados instantaneos se resuelven con comandos
        if (now - g_StateStart[i] < dur) continue;

        // termino
        new pstate = g_State[i];
        new target = g_StateTarget[i];
        g_State[i] = STATE_NONE;
        g_StateTarget[i] = -1;

        switch (pstate)
        {
            case STATE_FISHING:  WorkTickFish(i, target);
            case STATE_FARMING:  WorkTickFarm(i, target);
            case STATE_FIRING:   WorkTickFire(i, target);
            case STATE_GARBAGE:  WorkTickGarbage(i, target);
        }
    }
}

// ---------------------------------------------------------------------------
//  UTILIDADES DE TRABAJOS
// ---------------------------------------------------------------------------
stock JobRequireNearPOI(playerid, poi_type)
{
    new idx = FindPOI(poi_type);
    if (idx == -1)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Punto no disponible.");
        return;
    }
    new Float:x, Float:y, Float:z;
    GetPOIPos(idx, x, y, z);
    if (!PlayerNearPoint(playerid, x, y, z, 35.0))
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Tienes que estar en tu area de trabajo.");
    }
}

//  inicia un trabajo con duracion (devuelve 1 si se pudo iniciar)
stock bool:JobStartTimed(playerid, pstate, target = -1)
{
    if (g_State[playerid] != STATE_NONE)
    {
        SendClientMessage(playerid, COLOR_YELLOW, "[AP] Ya estas realizando una accion de trabajo.");
        return false;
    }
    if (IsPlayerInAnyVehicle(playerid))
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Baje del vehiculo para trabajar.");
        return false;
    }
    g_State[playerid] = pstate;
    g_StateTarget[playerid] = target;
    g_StateStart[playerid] = GetTickCount();
    new t[96];
    format(t, sizeof(t), "[AP] Trabajando... no se mueva (%d s).", JobStateDuration(pstate) / 1000);
    SendClientMessage(playerid, COLOR_YELLOW, t);
    return true;
}

