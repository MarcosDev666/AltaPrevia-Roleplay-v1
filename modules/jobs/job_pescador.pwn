/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/jobs/job_pescador.pwn
 Trabajo: PESCADOR
 Mecanica: en un punto de pesca, /pescar -> espera 12 s -> pez aleatorio.
=============================================================================*/

#if defined _includes_job_pescador
    #endinput
#endif
#define _includes_job_pescador

new g_FishName[][24] =
{
    "Perca", "Salmón", "Tiburón", "Cangrejo", "Atún", "Barracuda",
    "Pulpo", "Corvina", "Carpa", "Marlin", "Lubina", "Ancla vieja"
};

public JobFishMenu(playerid)
{
    if (g_Job[playerid] != JOB_PESCADOR)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Solo los pescadores pueden usar /trabajar de pesca.");
        return;
    }
    ShowDialog(playerid, DLG_PESCADOR, DIALOG_STYLE_LIST,
        "{00CCCC}PUERTO DE PESCA\n\n Herramientas del oficio:",
        "Lanzar la red (/pescar)\n\nSolicitar ascenso (/ascenso)");
}

command:pescar(playerid, params[])
{
    if (!IsJob(playerid, JOB_PESCADOR)) return 1;

    new found = -1;
    for (new i = 0; i < MAX_FISHPOTS; i++)
    {
        if (PlayerNearPoint(playerid, g_FishX[i], g_FishY[i], g_FishZ[i], 20.0))
        {
            found = i;
            break;
        }
    }
    if (found == -1)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Tienes que estar en un punto de pesca (cerca del agua).");
        return 1;
    }
    JobStartTimed(playerid, STATE_FISHING, found);
    return 1;
}

//  resolucion (WorkTick de jobs.pwn)
public WorkTickFish(playerid, spot)
{
    new r = random(100);
    if (r < 12)
    {
        SendClientMessage(playerid, COLOR_GRAY, "[AP] Solo has pescado una ancla vieja. Suerte la proxima.");
        return;
    }
    new fish = random(11);
    new pay = 1500 + random(13500);
    // mejor pez = mas pago
    if (fish >= 8) pay += 5000;
    if (fish >= 10) pay += 10000;
    GiveJobPay(playerid, pay, "Pesca");
    new t[96];
    format(t, sizeof(t), "[AP] Has pescado: %s (%d)", g_FishName[fish], pay);
    SendClientMessage(playerid, COLOR_GREEN, t);
}

