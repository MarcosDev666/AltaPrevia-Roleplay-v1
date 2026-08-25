/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/discord/discord_cmds.pwn
 Comandos del BOT de Discord (plugin discord-cmd, prefijo "!"):
   !help        - lista de comandos
   !stats       - estado del servidor
   !link [jugador]   - vincula tu cuenta con un jugador online
   !unlink      - desvincula tu cuenta
   !anunciar [texto] - broadcast al servidor (solo en canal #anuncios)
   !ban [jugador] [minutos|0] [razon]   - para staff vinculado
   !unban [nombre]   - para staff vinculado
   !reporte [texto]  - crea un reporte en el servidor
=============================================================================*/

#if defined _includes_discord_cmds
    #endinput
#endif
#define _includes_discord_cmds

//  auxiliares
stock DReply(DCC_Channel:channel, const text[])
{
    DCC_SendChannelMessage(channel, text);
}

stock DLog(const discord_id[], const cmd[], const channel[])
{
    new esc1[48], esc2[48], esc3[160];
    mysql_escape_string(discord_id, esc1, sizeof(esc1));
    mysql_escape_string(cmd, esc2, sizeof(esc2));
    mysql_escape_string(channel, esc3, sizeof(esc3));
    new q[320];
    format(q, sizeof(q), "INSERT INTO discord_log (discord_id, name, command, channel, created_at) VALUES ('%s', '', '%s', '%s', %d)",
        esc1, esc2, esc3, time());
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c != MYSQL_INVALID_CACHE) cache_delete(c);
}

//  obtiene datos basicos del mensaje actual
stock DGetInfo(DCC_User:user, DCC_Channel:channel, discord_id[], channel_name[])
{
    DCC_GetUserId(user, discord_id, sizeof(discord_id));
    DCC_GetChannelName(channel, channel_name, sizeof(channel_name));
}

//  ¿el usuario de discord es staff vinculado al menos de nivel admin?
stock bool:DiscordUserIsStaff(DCC_User:user, min_level = ADMIN_ADMIN)
{
    new id[DCC_ID_SIZE];
    DCC_GetUserId(user, id, sizeof(id));
    if (strlen(id) == 0) return false;
    new p = DiscordFindPlayerByDiscordId(id);
    if (p == -1) return false;
    return (g_AdminLevel[p] >= min_level);
}

// ---------------------------------------------------------------------------
DCMD:help(user, channel, params[])
{
    DCC_TriggerBotTypingIndicator(channel);
    DReply(channel, "**BOT DE ALTA PREVIA RP**\n"
        " `!help` - esta ayuda\n"
        " `!stats` - estado del servidor\n"
        " `!link [jugador]` - vincula tu cuenta con un jugador online\n"
        " `!unlink` - desvincula tu cuenta\n"
        " `!anunciar [texto]` - broadcast (canal #anuncios)\n"
        " `!ban [jugador] [min|0] [razon]` - staff\n"
        " `!unban [nombre]` - staff\n"
        " `!reporte [texto]` - crea un reporte");
    return 1;
}

// ---------------------------------------------------------------------------
DCMD:stats(user, channel, params[])
{
    DCC_TriggerBotTypingIndicator(channel);
    new online = CountOnline();
    new t[128];
    format(t, sizeof(t), "**%s** v%s\nJugadores online: **%d**\nDiscord: %s",
        SERVER_NAME, SERVER_VERSION, online, DISCORD_INVITE);
    DReply(channel, t);
    return 1;
}

// ---------------------------------------------------------------------------
DCMD:link(user, channel, params[])
{
    if (params[0] == '\1')
    {
        DReply(channel, "Uso: `!link [nombre de jugador online]`");
        return 1;
    }
    new id[DCC_ID_SIZE];
    DCC_GetUserId(user, id, sizeof(id));
    if (!DiscordLinkPlayerByName(params, id))
    {
        DReply(channel, "No he encontrado a ese jugador online. Escribe su nombre exacto.");
        return 1;
    }
    DLog(id, "link", channel);
    DReply(channel, "Cuenta vinculada correctamente.");
    return 1;
}

// ---------------------------------------------------------------------------
DCMD:unlink(user, channel, params[])
{
    new id[DCC_ID_SIZE];
    DCC_GetUserId(user, id, sizeof(id));
    new p = DiscordFindPlayerByDiscordId(id);
    if (p == -1)
    {
        DReply(channel, "No tienes ninguna cuenta vinculada en este momento.");
        return 1;
    }
    g_DiscordId[p][0] = '\0';
    new q[128];
    format(q, sizeof(q), "UPDATE players SET discord_id = '' WHERE id = %d", g_PlayerId[p]);
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c != MYSQL_INVALID_CACHE) cache_delete(c);
    DLog(id, "unlink", channel);
    DReply(channel, "Cuenta desvinculada.");
    return 1;
}

// ---------------------------------------------------------------------------
DCMD:anunciar(user, channel, params[])
{
    if (params[0] == '\1')
    {
        DReply(channel, "Uso: `!anunciar [texto del anuncio]` (solo en #anuncios)");
        return 1;
    }
    new chan[64];
    DCC_GetChannelName(channel, chan, sizeof(chan));
    if (strcmp(chan, "anuncios", true) != 0)
    {
        DReply(channel, "Los anuncios solo se pueden hacer en el canal **#anuncios**.");
        return 1;
    }
    new msg[320];
    format(msg, sizeof(msg), "{7DF9FF}[ANUNCIO] {FFFFFF}%s", params);
    SendClientMessageToAll(-1, msg);
    new id[DCC_ID_SIZE];
    DCC_GetUserId(user, id, sizeof(id));
    DLog(id, "anunciar", chan);
    DReply(channel, "Anuncio enviado al servidor.");
    return 1;
}

// ---------------------------------------------------------------------------
DCMD:ban(user, channel, params[])
{
    if (!DiscordUserIsStaff(user))
    {
        DReply(channel, "Solo el **staff vinculado** puede usar este comando.");
        return 1;
    }
    if (params[0] == '\1')
    {
        DReply(channel, "Uso: `!ban [jugador] [minutos|0] [razon]`");
        return 1;
    }
    new target;
    if (!GetParamInt(params, 0, target) || !IsLoggedIn(target))
    {
        DReply(channel, "Ese jugador no esta en linea (usa su nombre o id).");
        return 1;
    }
    new minutes = 0;
    GetParamInt(params, 1, minutes);
    new exp = (minutes > 0) ? time() + minutes * 60 : 0;

    new escN[32], escA[32];
    mysql_escape_string(g_PlayerName[target], escN, sizeof(escN));
    new id[DCC_ID_SIZE];
    DCC_GetUserId(user, id, sizeof(id));
    new p = DiscordFindPlayerByDiscordId(id);
    mysql_escape_string((p != -1) ? g_PlayerName[p] : "discord-bot", escA, sizeof(escA));

    new escR[160];
    escR[0] = '\0';
    new start = 0;
    for (new i = 0; params[i]; i++)
        if (params[i] == ' ') start = i + 1;
    if (strlen(&params[start]) > 0)
        copy(escR,  &params[start]);
    new escR2[160];
    mysql_escape_string(escR, escR2, sizeof(escR2));

    new q[320];
    format(q, sizeof(q), "INSERT INTO bans (name, name_hash, reason, admin, expires_at, created_at) VALUES ('%s', %d, '%s', '%s', %d, %d)",
        escN, HashName(g_PlayerName[target]), (strlen(escR2) > 0) ? escR2 : "Baneado desde Discord", escA, exp, time());
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c != MYSQL_INVALID_CACHE) cache_delete(c);

    AddLog("BAN", g_PlayerName[target], "Via Discord");
    new msg[128];
    format(msg, sizeof(msg), "[AP] Has sido baneado desde Discord. Razon: %s", (strlen(escR) > 0) ? escR : "no especificada");
    SendClientMessage(target, COLOR_RED, msg);
    Kick(target);
    DLog(id, "ban", channel);
    DReply(channel, "Jugador baneado correctamente.");
    return 1;
}

// ---------------------------------------------------------------------------
DCMD:unban(user, channel, params[])
{
    if (!DiscordUserIsStaff(user))
    {
        DReply(channel, "Solo el **staff vinculado** puede usar este comando.");
        return 1;
    }
    if (params[0] == '\1')
    {
        DReply(channel, "Uso: `!unban [nombre de jugador]`");
        return 1;
    }
    new esc[32];
    mysql_escape_string(params, esc, sizeof(esc));
    new q[128];
    format(q, sizeof(q), "DELETE FROM bans WHERE name = '%s'", esc);
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c != MYSQL_INVALID_CACHE) cache_delete(c);
    new id[DCC_ID_SIZE];
    DCC_GetUserId(user, id, sizeof(id));
    DLog(id, "unban", channel);
    DReply(channel, "Baneo levantado.");
    return 1;
}

// ---------------------------------------------------------------------------
DCMD:reporte(user, channel, params[])
{
    if (params[0] == '\1')
    {
        DReply(channel, "Uso: `!reporte [texto del reporte]`");
        return 1;
    }
    new id[DCC_ID_SIZE];
    DCC_GetUserId(user, id, sizeof(id));
    new esc[320];
    mysql_escape_string(params, esc, sizeof(esc));
    new q[400];
    format(q, sizeof(q), "INSERT INTO tickets (player_id, player_name, reason, created_at, closed) VALUES (0, 'discord:%s', '%s', %d, 0)",
        id, esc, time());
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c != MYSQL_INVALID_CACHE) cache_delete(c);
    DLog(id, "reporte", channel);
    NotifyStaff(ADMIN_HELPER, "[REPORTE] Reporte recibido desde Discord.");
    DReply(channel, "Reporte enviado al equipo de staff.");
    return 1;
}

