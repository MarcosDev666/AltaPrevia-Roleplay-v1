/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/referrals/referrals.pwn
 Sistema de referidos:
   /referir       -> muestra tu codigo (tu nombre) y tus estadisticas.
   /referido [id] -> cobras $100,000 por cada jugador que se registro
                     con tu codigo (una vez por jugador).
=============================================================================*/

#if defined _includes_referrals
    #endinput
#endif
#define _includes_referrals

#define REF_REWARD 100000

// ---------------------------------------------------------------------------
command:referir(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;
    SendClientMessage(playerid, COLOR_AP, "=========== REFERIDOS ===========");
    SendClientMessage(playerid, COLOR_WHITE, "[AP] Tu codigo de referido: ");
    SendClientMessage(playerid, COLOR_ORANGE, g_PlayerName[playerid]);
    new t[96];
    format(t, sizeof(t), "[AP] Jugadores referidos por ti: %d", g_Referrals[playerid]);
    SendClientMessage(playerid, COLOR_WHITE, t);
    format(t, sizeof(t), "[AP] Recompensa por referido: $100,000");
    SendClientMessage(playerid, COLOR_WHITE, t);
    SendClientMessage(playerid, COLOR_GRAY, "[AP] Para cobrar: /referido [id]");
    return 1;
}

// ---------------------------------------------------------------------------
command:referido(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;
    new target;
    if (!GetParamInt(params, 0, target))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /referido [id]");
        return 1;
    }
    if (target == playerid)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No puedes referirte a ti mismo.");
        return 1;
    }
    if (!IsLoggedIn(target))
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Ese jugador no esta en linea.");
        return 1;
    }
    if (g_Referrer[target] != g_PlayerId[playerid])
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Ese jugador no fue referido por ti.");
        return 1;
    }
    if (g_RefReward[target])
    {
        SendClientMessage(playerid, COLOR_YELLOW, "[AP] Ya cobraste por este jugador.");
        return 1;
    }

    g_RefReward[target] = 1;
    g_Referrals[playerid]++;
    GiveMoney(playerid, REF_REWARD, "Referido");
    Player_Save(playerid);
    Player_Save(target);

    new t[128];
    format(t, sizeof(t), "[AP] Cobraste $100,000 por referir a %s.", g_PlayerName[target]);
    SendClientMessage(playerid, COLOR_GREEN, t);
    format(t, sizeof(t), "[AP] %s cobro su recompensa de referidos.", g_PlayerName[playerid]);
    SendClientMessage(target, COLOR_GRAY, t);

    // registrar en tabla referrals
    new esc1[32], esc2[32];
    mysql_escape_string(g_PlayerName[playerid], esc1, sizeof(esc1));
    mysql_escape_string(g_PlayerName[target], esc2, sizeof(esc2));
    new q[200];
    format(q, sizeof(q),
        "INSERT INTO referrals (referrer_id, referrer_name, referred_id, referred_name, reward, created_at) VALUES (%d, '%s', %d, '%s', %d, %d)",
        g_PlayerId[playerid], esc1, g_PlayerId[target], esc2, REF_REWARD, time());
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c != MYSQL_INVALID_CACHE) cache_delete(c);
    return 1;
}

