/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/login/login.pwn
 Sistema de Login / Registro completo por dialogs (contrasena hasheada SHA-1).
=============================================================================*/

#if defined _includes_login
    #endinput
#endif
#define _includes_login

// ---------------------------------------------------------------------------
//  PUNTO DE SPAWN (hospital de Los Santos)
// ---------------------------------------------------------------------------
#define SPAWN_X  255.0
#define SPAWN_Y  -1335.0
#define SPAWN_Z  1000.1
#define SPAWN_A  90.0

//  guardado temporal de la contrasena (hasheada) durante el registro
new g_TmpRegHash[MAX_PLAYERS][41];

stock g_StoreRegPass(playerid, const hash[])
{
    copy(g_TmpRegHash[playerid], hash);
}

// ---------------------------------------------------------------------------
//  CONTROL DE CONEXION
// ---------------------------------------------------------------------------

//  Se llama desde OnPlayerConnect
public OnPlayerConnectHandle(playerid)
{
    g_Connected[playerid] = 1;
    GetPlayerName(playerid, g_PlayerName[playerid], 24);

    // --- validacion del nombre ---
    new namelen = strlen(g_PlayerName[playerid]);
    if (namelen < 3 || namelen > 23)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Tu nombre debe tener entre 3 y 23 caracteres.");
        Kick(playerid);
        return;
    }
    for (new i = 0; i < namelen; i++)
    {
        new c = g_PlayerName[playerid][i];
        if (!((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == '_' || c == ' '))
        {
            SendClientMessage(playerid, COLOR_RED, "[AP] Nombres invalidos: solo letras, numeros, espacios y _");
            Kick(playerid);
            return;
        }
    }

    // --- bienvenida ---
    SendClientMessage(playerid, COLOR_AP, "==============================================");
    SendClientMessage(playerid, COLOR_AP, "   BIENVENIDO A  ALTA PREVIA RP  v" SERVER_VERSION);
    SendClientMessage(playerid, COLOR_AP, "   El servidor con mas rol del estado de San Andreas.");
    SendClientMessage(playerid, COLOR_AP, "==============================================");
    SendClientMessage(playerid, COLOR_GRAY, "   Discord: " DISCORD_INVITE);

    // --- verificacion de BAN ---
    new esc[32];
    mysql_escape_string(g_PlayerName[playerid], esc, sizeof(esc));
    new q[128];
    format(q, sizeof(q), "SELECT reason, expires_at, admin FROM bans WHERE name = '%s' ORDER BY id DESC LIMIT 1", esc);
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c != MYSQL_INVALID_CACHE)
    {
        new rc;
        cache_get_row_count(rc);
        if (rc > 0)
        {
            new exp;
            cache_get_value_name_int(0, "expires_at", exp);
            new reason[128];
            cache_get_value_name(0, "reason", reason, sizeof(reason));
            cache_delete(c);
            if (exp == 0 || time() < exp)
            {
                SendClientMessage(playerid, COLOR_RED, "[AP] Estás baneado. Motivo: ");
                SendClientMessage(playerid, COLOR_RED, reason);
                Kick(playerid);
                return;
            }
            cache_delete(c);
        }
        else cache_delete(c);
    }

    ShowLoginDialog(playerid);
}

public OnPlayerDisconnectHandle(playerid)
{
    if (!g_Connected[playerid]) return;

    // liberar estados
    KillJailTimer(playerid);
    if (g_State[playerid] != STATE_NONE)
    {
        g_State[playerid] = STATE_NONE;
        g_StateTarget[playerid] = -1;
    }

    // guardar si ya habia iniciado sesion
    if (g_LoggedIn[playerid])
    {
        Player_Save(playerid);
        new esc[32], q2[160];
        mysql_escape_string(g_PlayerName[playerid], esc, sizeof(esc));
        format(q2, sizeof(q2), "UPDATE players SET online = 0 WHERE name = '%s'", esc);
        mysql_query(MYSQL_DEFAULT_HANDLE, q2);
    }

    DestroyPlayerTextDraws(playerid);

    g_Connected[playerid] = 0;
    g_LoggedIn[playerid] = 0;
    g_Money[playerid] = 0;
    g_Bank[playerid] = 0;
    g_AdminLevel[playerid] = 0;
    g_Job[playerid] = JOB_CIVIL;
    g_JobLevel[playerid] = 1;
    g_Faction[playerid] = 0;
    g_Gang[playerid] = 0;
    g_GodMode[playerid] = 0;
    g_FlyMode[playerid] = 0;
    g_Freeze[playerid] = 0;
    g_Muted[playerid] = 0;
    g_TextDraws[playerid] = 0;
}

// ---------------------------------------------------------------------------
//  DIALOG DE LOGIN
// ---------------------------------------------------------------------------
public ShowLoginDialog(playerid)
{
    ShowDialog(playerid, DLG_LOGIN, DIALOG_STYLE_LIST,
        "{7DF9FF}ALTA PREVIA RP\n\n Iniciar Sesion",
        "Entrar (ya tengo cuenta)\n\nCrear cuenta (nuevo jugador)");
}

// ---------------------------------------------------------------------------
//  ENTRAR (LOGIN)
// ---------------------------------------------------------------------------
public ShowLoginPassDialog(playerid)
{
    ShowDialog(playerid, DLG_LOGIN_PASS, DIALOG_STYLE_INPUT,
        "Entrar a Alta Previa RP\n\n Escribe tu contrasena:",
        "Entrar", "");
}

public HandleLoginPass(playerid, const inputtext[])
{
    if (strlen(inputtext) < 4)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] La contrasena debe tener al menos 4 caracteres.");
        ShowLoginPassDialog(playerid);
        return;
    }

    new hash[41];
    SHA1Hash(inputtext, hash);

    new esc[32];
    mysql_escape_string(g_PlayerName[playerid], esc, sizeof(esc));
    new q[160];
    format(q, sizeof(q), "SELECT id, pass_hash FROM players WHERE name = '%s' LIMIT 1", esc);
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c == MYSQL_INVALID_CACHE)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Error de base de datos. Intenta mas tarde.");
        return;
    }

    new rc;
    cache_get_row_count(rc);
    if (rc < 1)
    {
        cache_delete(c);
        SendClientMessage(playerid, COLOR_RED, "[AP] No existe ninguna cuenta con tu nombre.");
        ShowLoginDialog(playerid);
        return;
    }

    new dbid, stored[41];
    cache_get_value_name_int(0, "id", dbid);
    cache_get_value_name(0, "pass_hash", stored, sizeof(stored));
    cache_delete(c);

    if (strcmp(hash, stored, true) != 0)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Contrasena incorrecta.");
        ShowLoginPassDialog(playerid);
        return;
    }

    if (!Player_Load(playerid, dbid))
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No se pudo cargar tu personaje.");
        Kick(playerid);
        return;
    }

    OnPlayerLoggedIn(playerid);
}

// ---------------------------------------------------------------------------
//  REGISTRO
// ---------------------------------------------------------------------------
public ShowRegGenderDialog(playerid)
{
    ShowDialog(playerid, DLG_REG_GENDER, DIALOG_STYLE_LIST,
        "Crear cuenta en Alta Previa RP\n\n Elige tu genero:",
        "Hombre\nMujer");
}

public ShowRegSkinDialog(playerid, gender)
{
    g_Gender[playerid] = gender;
    if (gender == 0)
        ShowDialog(playerid, DLG_REG_SKIN, DIALOG_STYLE_LIST,
            "Elige tu skin (Hombre):",
            "Civil\nNegocio\nPlaya\nRico\nObrero\nChofer");
    else
        ShowDialog(playerid, DLG_REG_SKIN, DIALOG_STYLE_LIST,
            "Elige tu skin (Mujer):",
            "Civil\nMayor\nChica\nDeportiva\nNegocio\nClasica");
}

public HandleRegSkin(playerid, listitem)
{
    new skins_m[] = { 14, 17, 18, 20, 153, 7 };
    new skins_f[] = { 9, 10, 13, 90, 150, 89 };
    if (listitem < 0) { ShowRegGenderDialog(playerid); return; }

    if (g_Gender[playerid] == 0)
    {
        if (listitem >= sizeof(skins_m)) return;
        g_Skin[playerid] = skins_m[listitem];
    }
    else
    {
        if (listitem >= sizeof(skins_f)) return;
        g_Skin[playerid] = skins_f[listitem];
    }

    ShowDialog(playerid, DLG_REG_PASS, DIALOG_STYLE_INPUT,
        "Crea tu contrasena\n\n (minimo 4 caracteres, maximo 16):",
        "Confirmar", "");
}

public HandleRegPass(playerid, const inputtext[])
{
    new plen = strlen(inputtext);
    if (plen < 4 || plen > 16)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] La contrasena debe medir entre 4 y 16 caracteres.");
        ShowDialog(playerid, DLG_REG_PASS, DIALOG_STYLE_INPUT,
            "Crea tu contrasena\n\n (minimo 4 caracteres, maximo 16):",
            "Confirmar", "");
        return;
    }

    new hash[41];
    SHA1Hash(inputtext, hash);
    g_StoreRegPass(playerid, hash);

    ShowDialog(playerid, DLG_REG_REF, DIALOG_STYLE_INPUT,
        "Código de referido (opcional)\n\n Escribe el NOMBRE del jugador que te refirio,\no deja en blanco si no tienes codigo.",
        "Finalizar registro", "");
}

public HandleRegRef(playerid, const inputtext[])
{
    // 1) ¿existe el nombre en la base?
    new esc[32];
    mysql_escape_string(g_PlayerName[playerid], esc, sizeof(esc));
    new q[128];
    format(q, sizeof(q), "SELECT id FROM players WHERE name = '%s' LIMIT 1", esc);
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c != MYSQL_INVALID_CACHE)
    {
        new rc;
        cache_get_row_count(rc);
        if (rc > 0)
        {
            cache_delete(c);
            SendClientMessage(playerid, COLOR_RED, "[AP] Ya existe una cuenta con ese nombre.");
            Kick(playerid);
            return;
        }
        cache_delete(c);
    }

    // 2) resolver referidor (opcional)
    new referrer = 0;
    if (strlen(inputtext) >= 3)
    {
        new escR[32];
        mysql_escape_string(inputtext, escR, sizeof(escR));
        format(q, sizeof(q), "SELECT id FROM players WHERE name = '%s' LIMIT 1", escR);
        c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
        if (c != MYSQL_INVALID_CACHE)
        {
            new rc2;
            cache_get_row_count(rc2);
            if (rc2 > 0)
                cache_get_value_name_int(0, "id", referrer);
            cache_delete(c);
        }
        if (referrer == 0)
            SendClientMessage(playerid, COLOR_YELLOW, "[AP] El referido indicado no existe; se registrara sin codigo.");
    }

    // 3) crear cuenta
    new escP[48];
    mysql_escape_string(g_TmpRegHash[playerid], escP, sizeof(escP));
    new ip[45];
    GetPlayerIp(playerid, ip, sizeof(ip));
    new escI[48];
    mysql_escape_string(ip, escI, sizeof(escI));

    // primer jugador registrado = Fundador (admin nivel 5)
    new total = 0;
    new Cache:count_q = mysql_query(MYSQL_DEFAULT_HANDLE, "SELECT COUNT(*) AS n FROM players");
    if (count_q != MYSQL_INVALID_CACHE)
    {
        cache_get_value_name_int(0, "n", total);
        cache_delete(count_q);
    }
    new adminlvl = (total == 0) ? ADMIN_FUNDADOR : ADMIN_NONE;

    new isql[400];
    format(isql, sizeof(isql),
        "INSERT INTO players (name, pass_hash, discord_id, gender, skin, money, bank, admin_level, job, job_level, faction, gang, referrer, referrals, referral_rewarded, xp, level, last_ip, online, created_at, last_login) VALUES ('%s', '%s', '', %d, %d, %d, 0, %d, 0, 1, 0, 0, %d, 0, 0, 0, 1, '%s', 1, %d, %d)",
        esc, escP, g_Gender[playerid], g_Skin[playerid], START_MONEY, adminlvl, referrer, escI, time(), time());
    c = mysql_query(MYSQL_DEFAULT_HANDLE, isql);
    if (c == MYSQL_INVALID_CACHE)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Error al crear la cuenta (base de datos).");
        return;
    }
    cache_delete(c);

    // 4) cargar la cuenta recién creada
    new dbid = 0;
    format(q, sizeof(q), "SELECT id FROM players WHERE name = '%s' LIMIT 1", esc);
    c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c != MYSQL_INVALID_CACHE)
    {
        cache_get_value_name_int(0, "id", dbid);
        cache_delete(c);
    }
    g_StoreRegPass(playerid, "");

    if (!Player_Load(playerid, dbid))
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Error al cargar el personaje.");
        Kick(playerid);
        return;
    }

    if (adminlvl == ADMIN_FUNDADOR)
    {
        g_AdminLevel[playerid] = ADMIN_FUNDADOR;
        SendClientMessage(playerid, COLOR_ORANGE, "[AP] Eres el FUNDADOR del servidor: tienes permisos maximos.");
    }

    GameTextDrawForPlayer(playerid, "~n~n~h~h~n~n{FFFFFF}¡Bienvenido a{00FF00}~n{FFFFFF}ALTA PREVIA RP!~n~n{FFFFFF}Tu cuenta ha sido creada.", 6000, COLOR_BLACK, COLOR_YELLOW);
    SendClientMessage(playerid, COLOR_GREEN, "[AP] Cuenta creada. ¡Bienvenido! Usa /ayuda para empezar.");
    NotifyStaff(ADMIN_HELPER, "[REGISTRO] Nuevo jugador registrado.");

    OnPlayerLoggedIn(playerid);
}

// ---------------------------------------------------------------------------
//  CARGAR / GUARDAR PERSONAJE
// ---------------------------------------------------------------------------
public bool:Player_Load(playerid, dbid)
{
    new q[128];
    format(q, sizeof(q), "SELECT * FROM players WHERE id = %d LIMIT 1", dbid);
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c == MYSQL_INVALID_CACHE) return false;

    new rc;
    cache_get_row_count(rc);
    if (rc < 1)
    {
        cache_delete(c);
        return false;
    }

    new name[24], disc[32];
    g_PlayerId[playerid] = dbid;
    cache_get_value_name(0, "name", name, sizeof(name));
    cache_get_value_name_int(0, "gender", g_Gender[playerid]);
    cache_get_value_name_int(0, "skin", g_Skin[playerid]);
    cache_get_value_name_int(0, "money", g_Money[playerid]);
    cache_get_value_name_int(0, "bank", g_Bank[playerid]);
    cache_get_value_name_int(0, "admin_level", g_AdminLevel[playerid]);
    cache_get_value_name_int(0, "job", g_Job[playerid]);
    cache_get_value_name_int(0, "job_level", g_JobLevel[playerid]);
    cache_get_value_name_int(0, "faction", g_Faction[playerid]);
    cache_get_value_name_int(0, "gang", g_Gang[playerid]);
    cache_get_value_name_int(0, "referrer", g_Referrer[playerid]);
    cache_get_value_name_int(0, "referrals", g_Referrals[playerid]);
    cache_get_value_name_int(0, "referral_rewarded", g_RefReward[playerid]);
    cache_get_value_name_int(0, "xp", g_XP[playerid]);
    cache_get_value_name_int(0, "level", g_Level[playerid]);
    cache_get_value_name(0, "discord_id", disc, sizeof(disc));
    copy(g_DiscordId[playerid],  disc);
    cache_delete(c);

    // generar codigo de referidos
    GenCode(g_RefCode[playerid], 6, playerid);
    GenCode(g_DiscordCode[playerid], 8, playerid + 7);

    return true;
}

public Player_Save(playerid)
{
    if (g_PlayerId[playerid] <= 0) return;
    new q[512];
    format(q, sizeof(q),
        "UPDATE players SET money = %d, bank = %d, admin_level = %d, job = %d, job_level = %d, faction = %d, gang = %d, referrer = %d, referrals = %d, referral_rewarded = %d, xp = %d, level = %d, discord_id = '%s', skin = %d, last_login = %d WHERE id = %d",
        g_Money[playerid], g_Bank[playerid], g_AdminLevel[playerid], g_Job[playerid], g_JobLevel[playerid],
        g_Faction[playerid], g_Gang[playerid], g_Referrer[playerid], g_Referrals[playerid], g_RefReward[playerid],
        g_XP[playerid], g_Level[playerid], g_DiscordId[playerid], g_Skin[playerid], time(), g_PlayerId[playerid]);
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c != MYSQL_INVALID_CACHE) cache_delete(c);
}

// ---------------------------------------------------------------------------
//  POST-LOGIN: skin, spawn, HUD
// ---------------------------------------------------------------------------
public OnPlayerLoggedIn(playerid)
{
    g_LoggedIn[playerid] = 1;

    SetPlayerMoney(playerid, g_Money[playerid]);
    SetPlayerSkin(playerid, g_Skin[playerid]);
    SetPlayerHealth(playerid, 100.0);
    SetPlayerArmour(playerid, 50.0);
    SetPlayerScore(playerid, g_Level[playerid]);

    SpawnPlayerFull(playerid);
    CreatePlayerHUD(playerid);
    CreatePlayerZoneTD(playerid);
    CreateSpeedometer(playerid);
    ShowPOIMarkers(playerid);
    UpdateNameTag(playerid);

    new esc[32], q3[160];
    mysql_escape_string(g_PlayerName[playerid], esc, sizeof(esc));
    format(q3, sizeof(q3), "UPDATE players SET online = 1 WHERE name = '%s'", esc);
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q3);
    if (c != MYSQL_INVALID_CACHE) cache_delete(c);

    new tmp[96];
    JobName(g_Job[playerid], tmp, sizeof(tmp));
    SendClientMessage(playerid, COLOR_GREEN, "[AP] Has entrado a la ciudad. Trabajo actual: ");
    SendClientMessage(playerid, COLOR_WHITE, tmp);
    SendClientMessage(playerid, COLOR_YELLOW, "[AP] Escribe /ayuda para ver todos los comandos.");

    // vehiculo de trabajo si aplica
    JobGiveVehicle(playerid);
}

public SpawnPlayerFull(playerid)
{
    SetPlayerInterior(playerid, 0);
    SetPlayerPos(playerid, SPAWN_X, SPAWN_Y, SPAWN_Z);
    SetPlayerFacingAngle(playerid, SPAWN_A);
    SetPlayerHealth(playerid, 100.0);
    SetPlayerArmour(playerid, 50.0);
    SetCameraParams(playerid, 0.0, 0.0, 0.0, 0.0, 0.0);
}

// ---------------------------------------------------------------------------
//  RESPAWN (tras morir)
// ---------------------------------------------------------------------------
public OnPlayerRequestSpawnHandle(playerid)
{
    if (!g_LoggedIn[playerid])
    {
        SetPlayerPos(playerid, SPAWN_X, SPAWN_Y, SPAWN_Z);
        return;
    }
    // tarifa del hospital
    new fee = min(5000, g_Money[playerid]);
    g_Money[playerid] -= fee;
    SetPlayerMoney(playerid, g_Money[playerid]);
    if (fee > 0)
        SendClientMessage(playerid, COLOR_YELLOW, "[AP] Tarifa del hospital: -$5,000");

    SpawnPlayerFull(playerid);
    SetPlayerHealth(playerid, 100.0);
    SetPlayerArmour(playerid, 25.0);
    CreatePlayerZoneTD(playerid);
}

// ---------------------------------------------------------------------------
//  CARCEL (timer de jail)
// ---------------------------------------------------------------------------
public KillJailTimer(playerid)
{
    if (g_JailTimer[playerid] != 0)
    {
        KillTimer(g_JailTimer[playerid]);
        g_JailTimer[playerid] = 0;
    }
}

public JailReleaseTick(playerid)
{
    if (!g_Connected[playerid] || !g_LoggedIn[playerid]) return;
    g_JailTimer[playerid] = 0;
    if (GetPlayerInterior(playerid) != 0)
    {
        SetPlayerInterior(playerid, 0);
        SetPlayerPos(playerid, 2528.0, -1369.0, 1000.1);
    }
    SendClientMessage(playerid, COLOR_GREEN, "[AP] Has sido liberado de la carcel.");
    SpawnPlayerFull(playerid);
}

public SetPlayerJail(playerid, minutes, const reason[])
{
    KillJailTimer(playerid);
    g_JailTimer[playerid] = SetTimerEx("JailReleaseTick", minutes * 60000, false, "i", playerid);

    RemovePlayerFromVehicle(playerid);
    SetPlayerInterior(playerid, INT_POLICE);
    SetPlayerPos(playerid, 2527.0, -1367.0, 1000.0);
    SetPlayerArmour(playerid, 0.0);

    SendClientMessage(playerid, COLOR_RED, "[AP] HAS SIDO ENCARCELADO");
    SendClientMessage(playerid, COLOR_WHITE, "[AP] Motivo: ");
    SendClientMessage(playerid, COLOR_WHITE, reason);
    new tmp[64];
    format(tmp, sizeof(tmp), "%d minutos", minutes);
    SendClientMessage(playerid, COLOR_YELLOW, "[AP] Tiempo restante: ");
    SendClientMessage(playerid, COLOR_YELLOW, tmp);

    NotifyStaff(ADMIN_HELPER, "[CARCEL] Un jugador fue encarcelado.");
}

// ---------------------------------------------------------------------------
//  TEXTDRAWS DE HUD (dinero / zona)
// ---------------------------------------------------------------------------
public CreatePlayerHUD(playerid)
{
    g_TDMoney[playerid] = TextDrawCreate(0.20, 0.92, "{7DF9FF}$0");
    TextDrawFont(g_TDMoney[playerid], 1);
    TextDrawSize(g_TDMoney[playerid], 0.26, 1.30);
    TextDrawColor(g_TDMoney[playerid], COLOR_AP);
    TextDrawBackgroundColor(g_TDMoney[playerid], COLOR_BLACK);
    TextDrawAlignment(g_TDMoney[playerid], 1);
    TextDrawSetShadow(g_TDMoney[playerid], 1);
    TextDrawShowForPlayer(playerid, g_TDMoney[playerid]);
    RefreshMoneyTD(playerid);
}

public RefreshMoneyTD(playerid)
{
    if (g_TDMoney[playerid] == Text:0) return;
    new s[48];
    FormatMoney(g_Money[playerid], s, sizeof(s));
    TextDrawSetString(g_TDMoney[playerid], s);
}

public CreatePlayerZoneTD(playerid)
{
    if (g_TDZone[playerid] != Text:0)
        TextDrawDestroy(g_TDZone[playerid]);
    g_TDZone[playerid] = TextDrawCreate(0.05, 0.02, "Los Santos");
    TextDrawFont(g_TDZone[playerid], 1);
    TextDrawSize(g_TDZone[playerid], 2.20, 1.10);
    TextDrawColor(g_TDZone[playerid], 0xFFDDDDDD);
    TextDrawBackgroundColor(g_TDZone[playerid], 0x88000000);
    TextDrawSetShadow(g_TDZone[playerid], 1);
    TextDrawShowForPlayer(playerid, g_TDZone[playerid]);
}

//  Cambia el nombre de zona mostrado (mapeo)
public SetPlayerZoneName(playerid, const name[])
{
    if (g_TDZone[playerid] != Text:0)
        TextDrawSetString(g_TDZone[playerid], name);
}

public DestroyPlayerTextDraws(playerid)
{
    if (g_TDZone[playerid] != Text:0) TextDrawDestroy(g_TDZone[playerid]);
    if (g_TDSpeed[playerid] != Text:0) TextDrawDestroy(g_TDSpeed[playerid]);
    if (g_TDFuel[playerid] != Text:0) TextDrawDestroy(g_TDFuel[playerid]);
    if (g_TDMoney[playerid] != Text:0) TextDrawDestroy(g_TDMoney[playerid]);
    g_TDZone[playerid] = Text:0;
    g_TDSpeed[playerid] = Text:0;
    g_TDFuel[playerid] = Text:0;
    g_TDMoney[playerid] = Text:0;
}

// ---------------------------------------------------------------------------
//  SALVADO PERIODICO (cada 5 min) - se registra en main
// ---------------------------------------------------------------------------
public SaveOnlineTick()
{
    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        if (g_Connected[i] && g_LoggedIn[i])
        {
            Player_Save(i);
            RefreshMoneyTD(i);
        }
    }
}

