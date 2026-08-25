/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/jobs/job_basurero.pwn
 Trabajo: BASURERO
 Mecanica: los contenedores se llenan solos; el basurero llega y usa
 /recolectar (5 s). Cada contenedor se recarga a los 2 minutos.
=============================================================================*/

#if defined _includes_job_basurero
    #endinput
#endif
#define _includes_job_basurero


public JobGarbageMenu(playerid)
{
    if (g_Job[playerid] != JOB_BASURERO)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Solo los basureros pueden usar /trabajar de basura.");
        return;
    }
    ShowDialog(playerid, DLG_BASURERO, DIALOG_STYLE_LIST,
        "{999999}SERVICIO DE LIMPIEZA\n\n Herramientas del oficio:",
        "Recolectar contenedor lleno (/recolectar)\n\nSolicitar ascenso (/ascenso)");
}

//  los contenedores se van llenando con el tiempo
public DumpTick()
{
    for (new i = 0; i < MAX_DUMPSTERS; i++)
    {
        if (g_DumpFull[i]) continue;
        if (GetTickCount() - g_DumpRefill[i] < 120000) continue;
        g_DumpFull[i] = 1;
        for (new p = 0; p < MAX_PLAYERS; p++)
        {
            if (g_Connected[p] && g_LoggedIn[p] && g_Job[p] == JOB_BASURERO)
            {
                new t[80];
                format(t, sizeof(t), "[AP] Contenedor %d lleno en (%d, %d).", i + 1, floatround(g_DumpX[i]), floatround(g_DumpY[i]));
                SendClientMessage(p, COLOR_GRAY, t);
            }
        }
    }
}

command:recolectar(playerid, params[])
{
    if (!IsJob(playerid, JOB_BASURERO)) return 1;

    new found = -1;
    for (new i = 0; i < MAX_DUMPSTERS; i++)
    {
        if (!g_DumpFull[i]) continue;
        if (PlayerNearPoint(playerid, g_DumpX[i], g_DumpY[i], g_DumpZ[i], 15.0))
        {
            found = i;
            break;
        }
    }
    if (found == -1)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No hay contenedores llenos cerca.");
        return 1;
    }
    JobStartTimed(playerid, STATE_GARBAGE, found);
    return 1;
}

//  resolucion (WorkTick de jobs.pwn)
public WorkTickGarbage(playerid, dump)
{
    if (dump < 0 || dump >= MAX_DUMPSTERS) return;
    g_DumpFull[dump] = 0;
    g_DumpRefill[dump] = GetTickCount();
    GiveJobPay(playerid, 1500 + random(1500), "Recogida de basura");
}

