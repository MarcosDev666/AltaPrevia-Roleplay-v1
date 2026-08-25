/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/jobs/job_bombero.pwn
 Trabajo: BOMBERO
 Mecanica: el sistema genera incendios aleatorios (icono rojo en el mapa).
 El bombero llega, usa /apagar y espera 8 s en el sitio.
=============================================================================*/

#if defined _includes_job_bombero
    #endinput
#endif
#define _includes_job_bombero

public JobFireMenu(playerid)
{
    if (g_Job[playerid] != JOB_BOMBERO)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Solo los bomberos pueden usar /trabajar de bombero.");
        return;
    }
    new active = 0;
    for (new i = 0; i < MAX_FIRESPOTS; i++)
        if (g_FireActive[i]) active++;
    new cap[160];
    format(cap, sizeof(cap),
        "{FF3300}BOMBA DE ALTA PREVIA\n\n Incendios activos: {FFFFFF}%d\n\n Ve al icono rojo y usa /apagar.", active);
    ShowDialog(playerid, DLG_BOMBERO, DIALOG_STYLE_LIST, cap,
        "Apagar incendio cercano (/apagar)\n\nSolicitar ascenso (/ascenso)");
}

// ---------------------------------------------------------------------------
//  ALERTAS DE INCENDIO (cada 90 s, maximo 3 activos)
// ---------------------------------------------------------------------------
public FireAlertTick()
{
    new active = 0;
    for (new i = 0; i < MAX_FIRESPOTS; i++)
        if (g_FireActive[i]) active++;
    if (active >= 3) return;
    if (random(2) != 0) return;

    new spot = random(MAX_FIRESPOTS);
    if (g_FireActive[spot]) return;
    g_FireActive[spot] = 1;
    CreateExplosion(g_FireX[spot], g_FireY[spot], g_FireZ[spot], 6);

    for (new p = 0; p < MAX_PLAYERS; p++)
    {
        if (g_Connected[p] && g_LoggedIn[p])
            ShowPlayMarker(p, g_FireX[spot], g_FireY[spot], g_FireZ[spot] + 1.0, 1, 1, 651, 30.0, -1);
    }
    NotifyStaff(ADMIN_HELPER, "[BOMBEROS] Se ha detectado un incendio en la ciudad.");
    for (new p = 0; p < MAX_PLAYERS; p++)
    {
        if (g_Connected[p] && g_LoggedIn[p] && g_Job[p] == JOB_BOMBERO)
        {
            new t[80];
            format(t, sizeof(t), "[AP] ALERTA: incendio en el punto %d. Ve con /trabajar.", spot + 1);
            SendClientMessage(p, COLOR_ORANGE, t);
        }
    }
}

// ---------------------------------------------------------------------------
//  APAGAR
// ---------------------------------------------------------------------------
command:apagar(playerid, params[])
{
    if (!IsJob(playerid, JOB_BOMBERO)) return 1;

    new found = -1;
    for (new i = 0; i < MAX_FIRESPOTS; i++)
    {
        if (!g_FireActive[i]) continue;
        if (PlayerNearPoint(playerid, g_FireX[i], g_FireY[i], g_FireZ[i], 15.0))
        {
            found = i;
            break;
        }
    }
    if (found == -1)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No hay ningun incendio cerca.");
        return 1;
    }
    JobStartTimed(playerid, STATE_FIRING, found);
    return 1;
}

//  resolucion (llamada por WorkTick de jobs.pwn)
public WorkTickFire(playerid, fire)
{
    if (fire < 0 || fire >= MAX_FIRESPOTS) return;
    g_FireActive[fire] = 0;
    for (new p = 0; p < MAX_PLAYERS; p++)
        if (g_Connected[p] && g_LoggedIn[p])
            HidePlayMarkerForPlayer(p);
    GiveJobPay(playerid, 10000, "Incendio apagado");
    NotifyStaff(ADMIN_HELPER, "[BOMBEROS] Incendio controlado.");
}

