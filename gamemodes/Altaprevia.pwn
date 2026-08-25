/*=============================================================================
    ALTA PREVIA RP  -  v1.0.0
    --------------------------------------------------------------------------
    Gamemode Roleplay completo, modular y funcional para SA-MP 0.3.7 r5.

    Estructura de modulos (carpeta /modules):
      core/        definiciones, utilidades, SHA-1
      login/       login/registro por dialogs
      maps/        mapeo: interiores, zonas, marcadores, puntos
      economy/     dinero, banco, mercado negro
      vehicles/    vehiculos, concesionarias, velocimetro, gasolina
      jobs/        10 trabajos completos
      factions/    facciones
      gangs/       bandas
      referrals/   sistema de referidos
      commands/    comandos de jugador y de admin
      discord/     integracion Discord (connector + discord-cmd)

    Compilar:  pawnc -o gamemodes/Altaprevia gamemodes/Altaprevia.pwn
               (o con sampctl:  sampctl compile)
=============================================================================*/

#include <mysql>
#include <crashdetect>
#include <discord-connector>
#include <discord-cmd>

#include "../modules/core/defines.pwn"
#include "../modules/core/utils.pwn"
#include "../modules/core/sha1.pwn"
#include "../modules/login/login.pwn"
#include "../modules/maps/interiors.pwn"
#include "../modules/economy/money.pwn"
#include "../modules/economy/blackmarket.pwn"
#include "../modules/vehicles/vehicles.pwn"
#include "../modules/vehicles/speedometer.pwn"
#include "../modules/vehicles/fuel.pwn"
#include "../modules/vehicles/dealership.pwn"
#include "../modules/jobs/jobs.pwn"
#include "../modules/jobs/job_police.pwn"
#include "../modules/jobs/job_ems.pwn"
#include "../modules/jobs/job_mecanico.pwn"
#include "../modules/jobs/job_remolque.pwn"
#include "../modules/jobs/job_bombero.pwn"
#include "../modules/jobs/job_taxi.pwn"
#include "../modules/jobs/job_camionero.pwn"
#include "../modules/jobs/job_pescador.pwn"
#include "../modules/jobs/job_granjero.pwn"
#include "../modules/jobs/job_basurero.pwn"
#include "../modules/factions/factions.pwn"
#include "../modules/gangs/gangs.pwn"
#include "../modules/referrals/referrals.pwn"
#include "../modules/commands/player.pwn"
#include "../modules/commands/admin.pwn"
#include "../modules/discord/discord.pwn"
#include "../modules/discord/discord_cmds.pwn"

// ---------------------------------------------------------------------------
//  MAIN
// ---------------------------------------------------------------------------
main()
{
    print("==================================================");
    print("   " SERVER_NAME "  -  v" SERVER_VERSION);
    print("   Roleplay modular para SA-MP 0.3.7");
    print("==================================================");

    ConnectPlugin("crashdetect");

    new MySQL:m = MYSQL_INVALID_HANDLE;
#if DB_USE_INI_FILE
    m = mysql_connect_file("mysql.ini");
#else
    m = mysql_connect(DB_HOST, DB_USER, DB_PASS, DB_NAME);
#endif
    if (m == MYSQL_INVALID_HANDLE)
        print("[DB] ERROR: no se pudo conectar a MySQL (revisa mysql.ini o los defines).");
    else
    {
        mysql_set_charset("latin1");
        print("[DB] Conectado a MySQL correctamente.");
    }

    // el plugin discord-connector lee el token de server.cfg
    // (discord_bot_token TU_TOKEN) y se carga con "plugins discord-connector"
    print("[DISCORD] El bot se conecta desde server.cfg (discord_bot_token).");
}

// ---------------------------------------------------------------------------
//  INICIO / FIN
// ---------------------------------------------------------------------------
public OnGameModeInit()
{
    SetGameModeText(SERVER_NAME);
    SetTime(12, 0);
    SetWeather(1);

    InitMapPoints();
    LoadFactions();
    LoadGangs();
    LoadAllVehicles();
    CreateDealerExhibits();

    SetTimer("SpeedoTick", 250, true);
    SetTimer("FuelTick", 1000, true);
    SetTimer("WorkTick", 1000, true);
    SetTimer("DumpTick", 10000, true);
    SetTimer("FireAlertTick", 90000, true);
    SetTimer("SaveOnlineTick", 300000, true);

    print("[INIT] Alta Previa RP inicializado. Listo para jugadores.");
    return 1;
}

public OnGameModeTerminate()
{
    for (new i = 0; i < MAX_PLAYERS; i++)
        if (g_Connected[i] && g_LoggedIn[i])
            Player_Save(i);
    SaveAllVehicles();
    print("[TERM] Alta Previa RP cerrado correctamente.");
    return 1;
}

public OnQueryStateChange(bool:accepted)
{
    if (accepted)
        print("[CONN] Solicitud de conexion: ACEPTADA");
    else
        print("[CONN] Solicitud de conexion: DENEGADA");
    return 1;
}

// ---------------------------------------------------------------------------
//  CONEXION / DESCONECTION
// ---------------------------------------------------------------------------
public OnPlayerConnect(playerid)
{
    OnPlayerConnectHandle(player);
    return 1;
}

public OnPlayerDisconnect(playerid, reason)
{
    OnPlayerDisconnectHandle(player);
    return 1;
}

// ---------------------------------------------------------------------------
//  CHAT
// ---------------------------------------------------------------------------
public OnPlayerText(playerid, const text[])
{
    if (!g_Connected[player] || !g_LoggedIn[player])
        return 1;
    if (g_Muted[player])
    {
        SendClientMessage(player, COLOR_RED, "[AP] Estás muteado por el staff.");
        return 1;
    }
    return 0;
}

// ---------------------------------------------------------------------------
//  DAÑO / MUERTE
// ---------------------------------------------------------------------------
public OnPlayerTakeDamage(playerid, issuerid, weaponid, Float:health_loss)
{
    if (!g_LoggedIn[player])
        return 0;
    if (g_GodMode[player])
        return 1;
    return 0;
}

public OnPlayerDeath(playerid, killerid, reason)
{
    if (!g_LoggedIn[player])
        return;
    if (g_State[player] != STATE_NONE)
    {
        g_State[player] = STATE_NONE;
        g_StateTarget[player] = -1;
    }
    if (g_GodMode[player])
    {
        // resucita en el hospital
        SpawnPlayerFull(player);
        return;
    }
    new victim[24];
    copy(victim,  g_PlayerName[player]);
    new killername[24];
    killername[0] = '\0';
    if (killer != INVALID_PLAYER_ID && g_Connected[killer] && g_LoggedIn[killer])
        copy(killername,  g_PlayerName[killer]);

    new t[128];
    if (strlen(killername) > 0)
        format(t, sizeof(t), "[POLICIA] %s ha muerto, responsable: %s.", victim, killername);
    else
        format(t, sizeof(t), "[POLICIA] %s ha muerto.", victim);

    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        if (!g_Connected[i] || !g_LoggedIn[i]) continue;
        if (g_Job[i] != JOB_POLICIA) continue;
        SendClientMessage(i, COLOR_GRAY, t);
    }
}

// ---------------------------------------------------------------------------
//  RESPAWN
// ---------------------------------------------------------------------------
public OnPlayerRequestSpawn(playerid)
{
    OnPlayerRequestSpawnHandle(player);
    return 1;
}

// ---------------------------------------------------------------------------
//  ZONAS / INTERIORES (mapeo)
// ---------------------------------------------------------------------------
public OnPlayerChangeZone(playerid, newzone, oldzone)
{
    OnPlayerChangeZoneHandle(player, newzone, oldzone);
    return 1;
}

public OnPlayerEnterInterior(playerid)
{
    OnPlayerEnterInteriorHandle(player);
    return 1;
}

public OnPlayerLeaveInterior(playerid, interior)
{
    OnPlayerLeaveInteriorHandle(player, interior);
    return 1;
}

// ---------------------------------------------------------------------------
//  VEHICULOS
// ---------------------------------------------------------------------------
public OnVehicleDeath(vehicleid, killerid)
{
    OnVehicleDeathHandle(vehicleid, killerid);
    return 1;
}

// ---------------------------------------------------------------------------
//  DIALOGS
// ---------------------------------------------------------------------------
public OnShowDialogForPlayer(playerid, dialogid, response, listitem, const inputtext[], extra)
{
    if (!g_Connected[player])
        return 1;

    // no dejar que un jugador sin login use dialogs
    switch (dialogid)
    {
        case DLG_LOGIN, DLG_LOGIN_PASS, DLG_REG_GENDER, DLG_REG_SKIN, DLG_REG_PASS, DLG_REG_REF:
            break;
        default:
            if (!g_LoggedIn[player])
                return 1;
    }

    switch (dialogid)
    {
        case DLG_LOGIN:
        {
            if (!response) break;
            if (listitem == 0) ShowLoginPassDialog(player);
            else if (listitem == 1) ShowRegGenderDialog(player);
        }
        case DLG_LOGIN_PASS:
            if (response) HandleLoginPass(player, inputtext);
        case DLG_REG_GENDER:
            if (response && (listitem == 0 || listitem == 1)) ShowRegSkinDialog(player, listitem);
        case DLG_REG_SKIN:
            if (response) HandleRegSkin(player, listitem);
        case DLG_REG_PASS:
            if (response) HandleRegPass(player, inputtext);
        case DLG_REG_REF:
            if (response) HandleRegRef(player, inputtext);

        case DLG_MENU:
            if (response) HandleMenu(player, listitem);

        case DLG_BANCO:
            if (response)
            {
                if (listitem == 0) ShowBankDepDialog(player);
                else if (listitem == 1) ShowBankRetDialog(player);
            }
        case DLG_BANCO_DEP:
            if (response) HandleBankDep(player, inputtext);
        case DLG_BANCO_RET:
            if (response) HandleBankRet(player, inputtext);

        case DLG_TRABAJOS:
            if (response) HandleTrabajos(player, listitem);
        case DLG_TRABAJO_INFO:
            HandleJobConfirm(player, (response == 1));

        case DLG_GASOLINA:
            if (response && listitem == 0) HandleGasoline(player, true);

        case DLG_CON_CARS:
            if (response) HandleConCar(player, listitem);
        case DLG_CON_CONFIRM:
            HandleConConfirm(player, (response == 1));
        case DLG_GARAJE:
            if (response) HandleGarage(player, listitem);
        case DLG_VENDER_VEH:
            HandleSellConfirm(player, (response == 1));

        case DLG_MERCADO:
            if (response) BMMenuAction(player, listitem);
        case DLG_MERCADO_ARMA:
            if (response) HandleBMWeapon(player, listitem);
        case DLG_MERCADO_VENDER:
            if (response) HandleBMSellPick(player, listitem);
        case DLG_MERCADO_CONFIRM:
            HandleBMConfirm(player, (response == 1));

        case DLG_DISCORD:
            if (response) HandleDiscordMenu(player, listitem);
        case DLG_DISCORD_ID:
            if (response) HandleDiscordId(player, inputtext);

        case DLG_FACTION_LIST, DLG_ADMIN_HELP:
            // listas informativas, no hacen nada al hacer click
            break;

        // menus de trabajo (accion por opcion)
        case DLG_POLICIA:
            if (!response) break;
            if (listitem == 0) patrulla(player, "");
            else if (listitem == 1) llegar(player, "");
            else if (listitem == 2) ascenso(player, "");
        case DLG_EMS:
            if (!response) break;
            if (listitem == 0)
                SendClientMessage(player, COLOR_AP, "[AP] Uso: /sanar [id]");
            else if (listitem == 1) ascenso(player, "");
        case DLG_MECANICO:
            if (!response) break;
            if (listitem == 0) reparar(player, "");
            else if (listitem == 1) ascenso(player, "");
        case DLG_REMOLQUE:
            if (!response) break;
            if (listitem == 0) remolcar(player, "");
            else if (listitem == 1) ascenso(player, "");
        case DLG_BOMBERO:
            if (!response) break;
            if (listitem == 0) apagar(player, "");
            else if (listitem == 1) ascenso(player, "");
        case DLG_TAXI:
            if (!response) break;
            if (listitem == 0) taxiturismo(player, "");
            else if (listitem == 1) taxicobrar(player, "");
        case DLG_CAMIONERO:
            if (!response) break;
            if (listitem == 0) entrega(player, "");
            else if (listitem == 1) entregar(player, "");
        case DLG_PESCADOR:
            if (!response) break;
            if (listitem == 0) pescar(player, "");
            else if (listitem == 1) ascenso(player, "");
        case DLG_GRANJERO:
            if (!response) break;
            if (listitem == 0) cultivar(player, "");
            else if (listitem == 1) ascenso(player, "");
        case DLG_BASURERO:
            if (!response) break;
            if (listitem == 0) recolectar(player, "");
            else if (listitem == 1) ascenso(player, "");
    }
    return 1;
}

