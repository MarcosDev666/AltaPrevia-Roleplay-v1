/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/jobs/job_granjero.pwn
 Trabajo: GRANJERO
 Mecanica: en la granja, /cultivar -> espera 10 s -> cosecha aleatoria.
=============================================================================*/

#if defined _includes_job_granjero
    #endinput
#endif
#define _includes_job_granjero

new g_CropName[][24] =
{
    "Maíz", "Trigo", "Tomate", "Zanahoria", "Papa", "Maíz dulce",
    "Garbanzo", "Berenjena", "Lechuga", "Calabaza"
};

public JobFarmMenu(playerid)
{
    if (g_Job[playerid] != JOB_GRANJERO)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Solo los granjeros pueden usar /trabajar de granja.");
        return;
    }
    ShowDialog(playerid, DLG_GRANJERO, DIALOG_STYLE_LIST,
        "{66CC33}GRANJA ALTA PREVIA\n\n Herramientas del oficio:",
        "Cultivar el campo (/cultivar)\n\nSolicitar ascenso (/ascenso)");
}

command:cultivar(playerid, params[])
{
    if (!IsJob(playerid, JOB_GRANJERO)) return 1;

    new found = -1;
    for (new i = 0; i < MAX_FARMSPOTS; i++)
    {
        if (PlayerNearPoint(playerid, g_FarmX[i], g_FarmY[i], g_FarmZ[i], 20.0))
        {
            found = i;
            break;
        }
    }
    if (found == -1)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Tienes que estar en la granja para cultivar.");
        return 1;
    }
    JobStartTimed(playerid, STATE_FARMING, found);
    return 1;
}

//  resolucion (WorkTick de jobs.pwn)
public WorkTickFarm(playerid, spot)
{
    new crop = random(10);
    new pay = 2000 + random(10000);
    if (crop >= 8) pay += 4000;
    GiveJobPay(playerid, pay, "Cosecha");
    new t[96];
    format(t, sizeof(t), "[AP] Cosecha de %s vendida (%d).", g_CropName[crop], pay);
    SendClientMessage(playerid, COLOR_GREEN, t);
}

