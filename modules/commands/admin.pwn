/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/commands/admin.pwn
 Comandos de administracion por niveles:
   1 Helper      2 Moderador   3 Administrador   4 Super Admin   5 Fundador
=============================================================================*/

#if defined _includes_admin_cmds
    #endinput
#endif
#define _includes_admin_cmds

// ---------------------------------------------------------------------------
command:adminhelp(playerid, params[])
{
    if (!IsAdmin(playerid)) return 1;
    new lvl;
    if (!GetParamInt(params, 0, lvl)) lvl = 0;
    SendClientMessage(playerid, COLOR_AP, "=========== COMANDOS ADMIN ===========");
    if (lvl == 0 || lvl == 1)
    {
        SendClientMessage(playerid, COLOR_WHITE, "{FFCC00}HELPER (1):");
        SendClientMessage(playerid, COLOR_WHITE, "[AP] /kick [id] - /mute [id] - /unmute [id]");
        SendClientMessage(playerid, COLOR_WHITE, "[AP] /jail [id] [min] [razon] - /unjail [id]");
    }
    if (lvl == 0 || lvl == 2)
    {
        SendClientMessage(playerid, COLOR_WHITE, "{FFCC00}MODERADOR (2):");
        SendClientMessage(playerid, COLOR_WHITE, "[AP] /ban [id] [min|0] [razon] - /setskin [id] [skin]");
        SendClientMessage(playerid, COLOR_WHITE, "[AP] /give [id] [monto] - /setmoney [id] [monto]");
        SendClientMessage(playerid, COLOR_WHITE, "[AP] /heal [id] - /god [id] - /fly [id] - /fr [id] - /kill [id]");
        SendClientMessage(playerid, COLOR_WHITE, "[AP] /tp [id] - /weather [0-7] - /hora [hora]");
        SendClientMessage(playerid, COLOR_WHITE, "[AP] /broadcast [mensaje] - /log [mensaje]");
    }
    if (lvl == 0 || lvl == 3)
    {
        SendClientMessage(playerid, COLOR_WHITE, "{FF6666}ADMINISTRADOR (3):");
        SendClientMessage(playerid, COLOR_WHITE, "[AP] /unban [nombre] - /setjob [id] [job 0-10]");
        SendClientMessage(playerid, COLOR_WHITE, "[AP] /setbank [id] [monto] - /spawnveh [modelo] - /killveh [id]");
    }
    if (lvl == 0 || lvl == 4)
    {
        SendClientMessage(playerid, COLOR_WHITE, "{FF0000}SUPER ADMIN (4):");
        SendClientMessage(playerid, COLOR_WHITE, "[AP] /setadmin [id] [nivel 0-5]");
    }
    if (lvl == 0 || lvl == 5)
    {
        SendClientMessage(playerid, COLOR_WHITE, "{AA00FF}FUNDADOR (5):");
        SendClientMessage(playerid, COLOR_WHITE, "[AP] /reload - (todos los comandos)");
    }
    return 1;
}

command:adminlist(playerid, params[])
{
    if (!IsAdmin(playerid)) return 1;
    new list[1024];
    copy(list,  "");
    new any = 0;
    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        if (!g_Connected[i] || !g_LoggedIn[i]) continue;
        if (g_AdminLevel[i] < ADMIN_HELPER) continue;
        any = 1;
        new an[32], ln[96];
        AdminName(g_AdminLevel[i], an, sizeof(an));
        format(ln, sizeof(ln), "{FFFFFF}%s {7DF9FF}(%s) {FFFFFF}#%d\n", g_PlayerName[i], an, i);
        strcat(list, ln);
    }
    if (!any)
    {
        SendClientMessage(playerid, COLOR_YELLOW, "[AP] No hay mas staff en linea.");
        return 1;
    }
    ShowDialog(playerid, DLG_ADMIN_HELP, DIALOG_STYLE_LIST, "{FF6666}EQUIPO DE STAFF EN LINEA", list);
    return 1;
}

// ---------------------------------------------------------------------------
//  CONTROL DE JUGADORES
// ---------------------------------------------------------------------------
command:kick(playerid, params[])
{
    if (!IsAdmin(playerid, ADMIN_HELPER)) return 1;
    new target;
    if (!GetParamInt(params, 0, target) || !IsLoggedIn(target))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /kick [id]");
        return 1;
    }
    if (g_AdminLevel[target] > g_AdminLevel[playerid])
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No puedes expulsar a un admin de igual o superior nivel.");
        return 1;
    }
    new infK[64];
    format(infK, sizeof(infK), "Expulsado por %s", g_PlayerName[playerid]);
    AddLog("KICK", g_PlayerName[target], infK);
    new msgK[96];
    format(msgK, sizeof(msgK), "[AP] Has sido expulsado por: %s", g_PlayerName[playerid]);
    SendClientMessage(target, COLOR_RED, msgK);
    Kick(target);
    return 1;
}

command:ban(playerid, params[])
{
    if (!IsAdmin(playerid, ADMIN_MODERADOR)) return 1;
    new target, minutes = 0;
    if (!GetParamInt(params, 0, target) || !IsLoggedIn(target))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /ban [id] [minutos|0] [razon]");
        return 1;
    }
    if (g_AdminLevel[target] > g_AdminLevel[playerid])
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No puedes banear a un admin de igual o superior nivel.");
        return 1;
    }
    if (GetParamInt(params, 1, minutes))
    {
        if (minutes < 1) minutes = 1;
        if (minutes > 43200) minutes = 43200; // maximo 30 dias
    }
    new reason[128];
    reason[0] = '\0';
    // resto de params = razon
    new start = 0;
    for (new i = 0; params[i]; i++)
        if (params[i] == ' ') { start = i + 1; }
    if (strlen(&params[start]) > 0)
        copy(reason,  &params[start]);
    if (strlen(reason) == 0)
        copy(reason,  "Sin razon");

    new exp = 0;
    if (minutes > 0) exp = time() + minutes * 60;

    new escN[32], escR[160], escA[32];
    mysql_escape_string(g_PlayerName[target], escN, sizeof(escN));
    mysql_escape_string(reason, escR, sizeof(escR));
    mysql_escape_string(g_PlayerName[playerid], escA, sizeof(escA));
    new q[320];
    format(q, sizeof(q), "INSERT INTO bans (name, name_hash, reason, admin, expires_at, created_at) VALUES ('%s', %d, '%s', '%s', %d, %d)",
        escN, HashName(g_PlayerName[target]), escR, escA, exp, time());
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c != MYSQL_INVALID_CACHE) cache_delete(c);

    AddLog("BAN", g_PlayerName[target], reason);
    new t[96];
    format(t, sizeof(t), "[AP] Has sido baneado. Razon: %s", reason);
    SendClientMessage(target, COLOR_RED, t);
    if (minutes > 0)
    {
        format(t, sizeof(t), "[AP] Duracion: %d minutos.", minutes);
        SendClientMessage(target, COLOR_YELLOW, t);
    }
    else
    {
        SendClientMessage(target, COLOR_YELLOW, "[AP] Baneo permanente.");
    }
    NotifyStaff(ADMIN_HELPER, "[BAN] Un jugador ha sido baneado.");
    Kick(target);
    return 1;
}

command:unban(playerid, params[])
{
    if (!IsAdmin(playerid, ADMIN_ADMIN)) return 1;
    new name[32];
    if (!GetParam(params, 0, name, sizeof(name)) || strlen(name) < 3)
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /unban [nombre]");
        return 1;
    }
    new esc[32];
    mysql_escape_string(name, esc, sizeof(esc));
    new q[128];
    format(q, sizeof(q), "DELETE FROM bans WHERE name = '%s'", esc);
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c != MYSQL_INVALID_CACHE) cache_delete(c);
    new infU[64];
    format(infU, sizeof(infU), "Levantado por %s", g_PlayerName[playerid]);
    AddLog("UNBAN", name, infU);
    new msgU[96];
    format(msgU, sizeof(msgU), "[AP] Baneo de %s levantado.", name);
    SendClientMessage(playerid, COLOR_GREEN, msgU);
    return 1;
}

// ---------------------------------------------------------------------------
command:mute(playerid, params[])
{
    if (!IsAdmin(playerid, ADMIN_HELPER)) return 1;
    new target;
    if (!GetParamInt(params, 0, target) || !IsLoggedIn(target))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /mute [id]");
        return 1;
    }
    if (g_AdminLevel[target] > g_AdminLevel[playerid])
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No puedes mutear a un admin superior.");
        return 1;
    }
    g_Muted[target] = 1;
    SendClientMessage(target, COLOR_RED, "[AP] Has sido muteado por el staff.");
    return 1;
}

command:unmute(playerid, params[])
{
    if (!IsAdmin(playerid, ADMIN_HELPER)) return 1;
    new target;
    if (!GetParamInt(params, 0, target) || !IsLoggedIn(target))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /unmute [id]");
        return 1;
    }
    g_Muted[target] = 0;
    SendClientMessage(target, COLOR_GREEN, "[AP] Ya no estas muteado.");
    return 1;
}

// ---------------------------------------------------------------------------
command:jail(playerid, params[])
{
    if (!IsAdmin(playerid, ADMIN_HELPER)) return 1;
    new target, minutes = 10;
    if (!GetParamInt(params, 0, target) || !IsLoggedIn(target))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /jail [id] [minutos] [razon]");
        return 1;
    }
    if (g_AdminLevel[target] > g_AdminLevel[playerid])
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No puedes encarcelar a un admin superior.");
        return 1;
    }
    if (GetParamInt(params, 1, minutes))
    {
        if (minutes < 1) minutes = 1;
        if (minutes > 1440) minutes = 1440;
    }
    new reason[128];
    reason[0] = '\0';
    new start = 0;
    for (new i = 0; params[i]; i++)
        if (params[i] == ' ') start = i + 1;
    if (strlen(&params[start]) > 0)
        copy(reason,  &params[start]);
    if (strlen(reason) == 0)
        copy(reason,  "Orden del staff");
    SetPlayerJail(target, minutes, reason);
    AddLog("JAIL", g_PlayerName[target], reason);
    return 1;
}

command:unjail(playerid, params[])
{
    if (!IsAdmin(playerid, ADMIN_HELPER)) return 1;
    new target;
    if (!GetParamInt(params, 0, target) || !IsLoggedIn(target))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /unjail [id]");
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
//  DINERO Y APARIENCIA
// ---------------------------------------------------------------------------
command:give(playerid, params[])
{
    if (!IsAdmin(playerid, ADMIN_MODERADOR)) return 1;
    new target, amount;
    if (!GetParamInt(params, 0, target) || !GetParamInt(params, 1, amount) || !IsLoggedIn(target))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /give [id] [monto]");
        return 1;
    }
    if (amount <= 0 || amount > 10000000)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Monto invalido.");
        return 1;
    }
    GiveMoney(target, amount, "Admin");
    Player_Save(target);
    new infG[64];
    format(infG, sizeof(infG), "Recibio %d", amount);
    AddLog("GIVE", g_PlayerName[target], infG);
    return 1;
}

command:setmoney(playerid, params[])
{
    if (!IsAdmin(playerid, ADMIN_MODERADOR)) return 1;
    new target, amount;
    if (!GetParamInt(params, 0, target) || !GetParamInt(params, 1, amount) || !IsLoggedIn(target))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /setmoney [id] [monto]");
        return 1;
    }
    if (amount < 0 || amount > 100000000)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Monto invalido.");
        return 1;
    }
    g_Money[target] = amount;
    SetPlayerMoney(target, amount);
    RefreshMoneyTD(target);
    Player_Save(target);
    return 1;
}

command:setbank(playerid, params[])
{
    if (!IsAdmin(playerid, ADMIN_ADMIN)) return 1;
    new target, amount;
    if (!GetParamInt(params, 0, target) || !GetParamInt(params, 1, amount) || !IsLoggedIn(target))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /setbank [id] [monto]");
        return 1;
    }
    if (amount < 0 || amount > 100000000)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Monto invalido.");
        return 1;
    }
    g_Bank[target] = amount;
    Player_Save(target);
    return 1;
}

command:setskin(playerid, params[])
{
    if (!IsAdmin(playerid, ADMIN_MODERADOR)) return 1;
    new target, sk;
    if (!GetParamInt(params, 0, target) || !GetParamInt(params, 1, sk) || !IsLoggedIn(target))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /setskin [id] [skin]");
        return 1;
    }
    if (sk < 0 || sk > 300)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Skin invalido.");
        return 1;
    }
    SetPlayerSkin(target, sk);
    g_Skin[target] = sk;
    Player_Save(target);
    return 1;
}

command:setjob(playerid, params[])
{
    if (!IsAdmin(playerid, ADMIN_ADMIN)) return 1;
    new target, job;
    if (!GetParamInt(params, 0, target) || !GetParamInt(params, 1, job) || !IsLoggedIn(target))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /setjob [id] [0-10]");
        return 1;
    }
    if (job < JOB_CIVIL || job >= JOB_COUNT)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Trabajo invalido.");
        return 1;
    }
    JobTakeVehicle(target);
    g_Job[target] = job;
    g_JobLevel[target] = 1;
    g_Faction[target] = JobFaction(job);
    JobGiveVehicle(target);
    Player_Save(target);
    new jn[32];
    JobName(job, jn, sizeof(jn));
    new msgJ[96];
    format(msgJ, sizeof(msgJ), "[AP] Un admin te ha asignado el trabajo: %s", jn);
    SendClientMessage(target, COLOR_GREEN, msgJ);
    return 1;
}

command:setadmin(playerid, params[])
{
    if (!IsAdmin(playerid, ADMIN_SUPER)) return 1;
    new target, lvl;
    if (!GetParamInt(params, 0, target) || !GetParamInt(params, 1, lvl) || !IsLoggedIn(target))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /setadmin [id] [0-5]");
        return 1;
    }
    if (lvl < 0 || lvl > ADMIN_FUNDADOR)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Nivel invalido.");
        return 1;
    }
    if (lvl >= g_AdminLevel[playerid])
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No puedes dar un nivel igual o superior al tuyo.");
        return 1;
    }
    g_AdminLevel[target] = lvl;
    Player_Save(target);
    new an[32];
    AdminName(lvl, an, sizeof(an));
    new msgA[96];
    format(msgA, sizeof(msgA), "[AP] Tu nuevo nivel de admin: %s", an);
    SendClientMessage(target, COLOR_ORANGE, msgA);
    AddLog("SETADMIN", g_PlayerName[target], an);
    return 1;
}

// ---------------------------------------------------------------------------
//  UTILES
// ---------------------------------------------------------------------------
command:heal(playerid, params[])
{
    if (!IsAdmin(playerid, ADMIN_MODERADOR)) return 1;
    new target = playerid;
    GetParamInt(params, 0, target);
    if (!IsLoggedIn(target)) target = playerid;
    SetPlayerHealth(target, 100.0);
    SetPlayerArmour(target, 100.0);
    return 1;
}

command:god(playerid, params[])
{
    if (!IsAdmin(playerid, ADMIN_MODERADOR)) return 1;
    new target = playerid;
    GetParamInt(params, 0, target);
    if (!IsLoggedIn(target)) target = playerid;
    g_GodMode[target] = !g_GodMode[target];
    SendClientMessage(target, g_GodMode[target] ? COLOR_GREEN : COLOR_YELLOW,
        g_GodMode[target] ? "[AP] Modo dios ACTIVADO." : "[AP] Modo dios DESACTIVADO.");
    return 1;
}

command:fly(playerid, params[])
{
    if (!IsAdmin(playerid, ADMIN_MODERADOR)) return 1;
    new target = playerid;
    GetParamInt(params, 0, target);
    if (!IsLoggedIn(target)) target = playerid;
    g_FlyMode[target] = !g_FlyMode[target];
    SetPlayerGravity(target, g_FlyMode[target] ? 0.0 : 1.0);
    SendClientMessage(target, g_FlyMode[target] ? COLOR_GREEN : COLOR_YELLOW,
        g_FlyMode[target] ? "[AP] Vuelo ACTIVADO (manten tecla de salto)." : "[AP] Vuelo DESACTIVADO.");
    return 1;
}

command:fr(playerid, params[])
{
    if (!IsAdmin(playerid, ADMIN_MODERADOR)) return 1;
    new target;
    if (!GetParamInt(params, 0, target) || !IsLoggedIn(target))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /fr [id]");
        return 1;
    }
    g_Freeze[target] = !g_Freeze[target];
    TogglePlayerControllable(target, !g_Freeze[target]);
    return 1;
}

command:kill(playerid, params[])
{
    if (!IsAdmin(playerid, ADMIN_MODERADOR)) return 1;
    new target;
    if (!GetParamInt(params, 0, target) || !IsLoggedIn(target))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /kill [id]");
        return 1;
    }
    if (g_GodMode[target])
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Ese jugador tiene modo dios.");
        return 1;
    }
    SetPlayerHealth(target, 0.0);
    return 1;
}

command:tp(playerid, params[])
{
    if (!IsAdmin(playerid, ADMIN_MODERADOR)) return 1;
    new target;
    if (!GetParamInt(params, 0, target) || !IsLoggedIn(target))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /tp [id]");
        return 1;
    }
    new Float:px, Float:py, Float:pz;
    GetPlayerPos(target, px, py, pz);
    if (GetPlayerInterior(playerid) != GetPlayerInterior(target))
        SetPlayerInterior(playerid, GetPlayerInterior(target));
    SetPlayerPos(playerid, px + 1.0, py, pz);
    return 1;
}

command:weather(playerid, params[])
{
    if (!IsAdmin(playerid, ADMIN_MODERADOR)) return 1;
    new w = 0;
    GetParamInt(params, 0, w);
    if (w < 0 || w > 7) w = 0;
    SetWeather(w);
    new t[32];
    format(t, sizeof(t), "[AP] Clima cambiado a %d.", w);
    SendClientMessage(playerid, COLOR_GREEN, t);
    return 1;
}

command:hora(playerid, params[])
{
    if (!IsAdmin(playerid, ADMIN_MODERADOR)) return 1;
    new h = 12;
    GetParamInt(params, 0, h);
    if (h < 0 || h > 23) h = 12;
    SetTime(h, 0);
    new t[32];
    format(t, sizeof(t), "[AP] Hora cambiada a las %d:00.", h);
    SendClientMessage(playerid, COLOR_GREEN, t);
    return 1;
}

command:broadcast(playerid, params[])
{
    if (!IsAdmin(playerid, ADMIN_MODERADOR)) return 1;
    if (strlen(params) < 2)
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /broadcast [mensaje]");
        return 1;
    }
    new t[192];
    format(t, sizeof(t), "{7DF9FF}[AP] {FFFFFF}%s", params);
    SendClientMessageToAll(-1, t);
    AddLog("BROADCAST", g_PlayerName[playerid], params);
    return 1;
}

command:log(playerid, params[])
{
    if (!IsAdmin(playerid, ADMIN_MODERADOR)) return 1;
    if (strlen(params) < 2)
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /log [mensaje]");
        return 1;
    }
    AddLog("STAFF", g_PlayerName[playerid], params);
    SendClientMessage(playerid, COLOR_GREEN, "[AP] Log guardado.");
    return 1;
}

// ---------------------------------------------------------------------------
//  VEHICULOS ADMIN
// ---------------------------------------------------------------------------
command:spawnveh(playerid, params[])
{
    if (!IsAdmin(playerid, ADMIN_ADMIN)) return 1;
    new model;
    if (!GetParamInt(params, 0, model))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /spawnveh [modelo]  (ej: /spawnveh 411)");
        return 1;
    }
    if (model < 400 || model > 611)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Modelo invalido (400-611).");
        return 1;
    }
    new Float:px, Float:py, Float:pz;
    GetPlayerPos(playerid, px, py, pz);
    new veh = Vehicle_Create(model, px + 5.0, py, pz + 0.5, GetPlayerFacingAngle(playerid));
    if (veh == -1)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No se pudo crear el vehiculo.");
        return 1;
    }
    SetVehicleNameTag(veh, "{FF6666}ADMIN");
    return 1;
}

command:killveh(playerid, params[])
{
    if (!IsAdmin(playerid, ADMIN_ADMIN)) return 1;
    new target;
    if (!GetParamInt(params, 0, target) || !IsLoggedIn(target))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /killveh [id]  (destruye el vehiculo de ese jugador)");
        return 1;
    }
    new veh = GetVehicleId(target);
    if (veh == -1)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Ese jugador no esta en un vehiculo.");
        return 1;
    }
    if (veh < 0 || veh >= VEH_POOL) return 1;
    RemovePlayerFromVehicle(target);
    Vehicle_Destroy(veh, true);
    SendClientMessage(playerid, COLOR_GREEN, "[AP] Vehiculo destruido.");
    return 1;
}

// ---------------------------------------------------------------------------
command:reload(playerid, params[])
{
    if (!IsAdmin(playerid, ADMIN_FUNDADOR)) return 1;
    LoadFactions();
    LoadGangs();
    SendClientMessage(playerid, COLOR_GREEN, "[AP] Facciones y bandas recargadas.");
    return 1;
}

