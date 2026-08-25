/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/discord/discord.pwn
 Integracion con Discord (plugin discord-connector v0.3.x):
   - /discord en juego: el jugador escribe su ID de Discord y se guarda.
   - El bot (discord-cmd) puede vincular por nombre con !link.
 El token del bot se configura en server.cfg:  discord_bot_token TU_TOKEN
=============================================================================*/

#if defined _includes_discord
    #endinput
#endif
#define _includes_discord

// ---------------------------------------------------------------------------
command:discord(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;
    ShowDiscordDialog(playerid);
    return 1;
}

public ShowDiscordDialog(playerid)
{
    new cap[192];
    if (strlen(g_DiscordId[playerid]) > 0)
    {
        format(cap, sizeof(cap),
            "{7DF9FF}DISCORD - ALTA PREVIA\n\nTu cuenta esta VINCULADA.\nID: {FFFFFF}%s\n\nCanales de voz, anuncios y moderacion via Discord.",
            g_DiscordId[playerid]);
        ShowDialog(playerid, DLG_DISCORD, DIALOG_STYLE_LIST, cap,
            "Cambiar mi ID de Discord\n\nDesvincular mi cuenta");
    }
    else
    {
        copy(cap, 
            "{7DF9FF}DISCORD - ALTA PREVIA\n\nTu cuenta NO esta vinculada.\n\nVincula tu cuenta para usar el bot, los canales y la moderacion desde Discord.");
        ShowDialog(playerid, DLG_DISCORD, DIALOG_STYLE_LIST, cap,
            "Vincular mi cuenta");
    }
}

public HandleDiscordMenu(playerid, listitem)
{
    if (listitem == 0)
    {
        ShowDialog(playerid, DLG_DISCORD_ID, DIALOG_STYLE_INPUT,
            "Vincular Discord\n\n Escribe tu ID de Discord\n(Activar desarrollador: Config > Avanzado > Modos desarrollador,\nclik derecho en tu perfil > Copiar ID):",
            "Vincular", "");
    }
    else if (listitem == 1)
    {
        // desvincular
        g_DiscordId[playerid][0] = '\0';
        new q[128];
        format(q, sizeof(q), "UPDATE players SET discord_id = '' WHERE id = %d", g_PlayerId[playerid]);
        new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
        if (c != MYSQL_INVALID_CACHE) cache_delete(c);
        SendClientMessage(playerid, COLOR_GREEN, "[AP] Cuenta de Discord desvinculada.");
    }
}

public HandleDiscordId(playerid, const inputtext[])
{
    // validar: solo numeros, 17-20 digitos
    new n = strlen(inputtext);
    if (n < 17 || n > 20)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] ID invalido. Debe tener entre 17 y 20 numeros.");
        ShowDiscordDialog(playerid);
        return;
    }
    for (new i = 0; i < n; i++)
        if (inputtext[i] < '0' || inputtext[i] > '9')
        {
            SendClientMessage(playerid, COLOR_RED, "[AP] El ID de Discord solo contiene numeros.");
            ShowDiscordDialog(playerid);
            return;
        }

    copy(g_DiscordId[playerid],  inputtext);
    new q[128];
    format(q, sizeof(q), "UPDATE players SET discord_id = '%s' WHERE id = %d", inputtext, g_PlayerId[playerid]);
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c != MYSQL_INVALID_CACHE) cache_delete(c);

    SendClientMessage(playerid, COLOR_GREEN, "[AP] Cuenta de Discord vinculada. Ya puedes usar el bot.");
    SendClientMessage(playerid, COLOR_GRAY, "[AP] En Discord usa: !help para ver los comandos del bot.");
}

//  vincula un jugador online con un ID de Discord (lo usa el bot)
public bool:DiscordLinkPlayerByName(const name[], const discord_id[])
{
    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        if (!g_Connected[i] || !g_LoggedIn[i]) continue;
        if (!strcmp(g_PlayerName[i], name, true) || !strcmp(g_DiscordCode[i], name, true))
        {
            copy(g_DiscordId[i],  discord_id);
            new q[128];
            format(q, sizeof(q), "UPDATE players SET discord_id = '%s' WHERE id = %d", discord_id, g_PlayerId[i]);
            new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
            if (c != MYSQL_INVALID_CACHE) cache_delete(c);
            SendClientMessage(i, COLOR_GREEN, "[AP] Tu cuenta de Discord ha sido vinculada.");
            return true;
        }
    }
    return false;
}

//  devuelve el jugador online vinculado a un ID de Discord (-1 = ninguno)
stock DiscordFindPlayerByDiscordId(const discord_id[])
{
    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        if (!g_Connected[i] || !g_LoggedIn[i]) continue;
        if (strlen(g_DiscordId[i]) > 0 && !strcmp(g_DiscordId[i], discord_id))
            return i;
    }
    return -1;
}

