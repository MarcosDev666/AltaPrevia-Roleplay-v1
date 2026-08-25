/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/economy/money.pwn
 Sistema de dinero (coins): efectivo, banco, transferencias, pagos.
=============================================================================*/

#if defined _includes_money
    #endinput
#endif
#define _includes_money

// ---------------------------------------------------------------------------
//  OPERACIONES DE DINERO
// ---------------------------------------------------------------------------
stock bool:GiveMoney(playerid, amount, const reason[] = "")
{
    if (amount <= 0) return false;
    if (g_Money[playerid] + amount > 100000000) amount = 100000000 - g_Money[playerid];
    g_Money[playerid] += amount;
    SetPlayerMoney(playerid, g_Money[playerid]);
    RefreshMoneyTD(playerid);
    if (amount > 0)
    {
        new s[48], m[64];
        FormatMoney(amount, s, sizeof(s));
        if (strlen(reason) > 0)
        {
            format(m, sizeof(m), "{7DF9FF}[AP] +{FFFFFF}%s {7DF9FF}(%s)", s, reason);
            SendClientMessage(playerid, -1, m);
        }
        else
        {
            format(m, sizeof(m), "{7DF9FF}[AP] +{FFFFFF}%s", s);
            SendClientMessage(playerid, -1, m);
        }
    }
    return true;
}

stock bool:TakeMoney(playerid, amount, const reason[] = "")
{
    if (amount <= 0) return false;
    if (g_Money[playerid] < amount)
    {
        if (amount <= 5000)
        {
            // los pequenos recargos no pueden dejar en negativo: se cobra lo que tiene
            amount = g_Money[playerid];
            if (amount <= 0) return false;
        }
        else
        {
            SendClientMessage(playerid, COLOR_RED, "[AP] No tienes dinero suficiente.");
            return false;
        }
    }
    g_Money[playerid] -= amount;
    SetPlayerMoney(playerid, g_Money[playerid]);
    RefreshMoneyTD(playerid);
    if (strlen(reason) > 0)
    {
        new s[48], m[64];
        FormatMoney(amount, s, sizeof(s));
        format(m, sizeof(m), "{FF6666}[AP] -{FFFFFF}%s {7DF9FF}(%s)", s, reason);
        SendClientMessage(playerid, -1, m);
    }
    return true;
}

//  Ganancia de trabajo (con bonus por nivel de trabajo)
stock bool:GiveJobPay(playerid, amount, const what[])
{
    new lvl = g_JobLevel[playerid];
    if (lvl > 1) amount = amount + (amount / 10) * (lvl - 1);
    if (!GiveMoney(playerid, amount, what)) return false;
    // XP por trabajar
    AddXP(playerid, amount / 50);
    return true;
}

stock AddXP(playerid, amount)
{
    if (amount <= 0) return;
    g_XP[playerid] += amount;
    while (g_XP[playerid] >= g_Level[playerid] * 10000)
    {
        g_XP[playerid] -= g_Level[playerid] * 10000;
        g_Level[playerid]++;
        SetPlayerScore(playerid, g_Level[playerid]);
        SendClientMessage(playerid, COLOR_ORANGE, "[AP] !Subiste de nivel! Ahora eres nivel ");
        new t[16];
        format(t, sizeof(t), "%d", g_Level[playerid]);
        SendClientMessage(playerid, COLOR_ORANGE, t);
    }
}

// ---------------------------------------------------------------------------
//  BANCO
// ---------------------------------------------------------------------------
public ShowBankDialog(playerid)
{
    if (!IsLoggedIn(playerid)) return;
    ShowDialog(playerid, DLG_BANCO, DIALOG_STYLE_LIST,
        "{7DF9FF}BANCO DE ALTA PREVIA\n\n Deposita o retira tu dinero",
        "Depositar al banco\n\nRetirar del banco");
}

public ShowBankDepDialog(playerid)
{
    new bal[48], cash[48];
    FormatMoney(g_Bank[playerid], bal, sizeof(bal));
    FormatMoney(g_Money[playerid], cash, sizeof(cash));
    new cap[128];
    format(cap, sizeof(cap), "{7DF9FF}BANCO DE ALTA PREVIA\n\nEn banco: {FFFFFF}%s\nEn efectivo: {FFFFFF}%s\n\nEscribe la cantidad a depositar:", bal, cash);
    ShowDialog(playerid, DLG_BANCO_DEP, DIALOG_STYLE_INPUT, cap, "Depositar", "");
}

public HandleBankDep(playerid, const inputtext[])
{
    new amount = floatround(floatstr(inputtext));
    if (amount <= 0)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Cantidad invalida.");
        ShowBankDialog(playerid);
        return;
    }
    if (amount > g_Money[playerid])
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No tienes tanto dinero en efectivo.");
        ShowBankDialog(playerid);
        return;
    }
    g_Money[playerid] -= amount;
    g_Bank[playerid] += amount;
    SetPlayerMoney(playerid, g_Money[playerid]);
    RefreshMoneyTD(playerid);
    new s[48];
    FormatMoney(amount, s, sizeof(s));
    SendClientMessage(playerid, COLOR_GREEN, "[AP] Has depositado: ");
    SendClientMessage(playerid, COLOR_GREEN, s);
    Player_Save(playerid);
    ShowBankDialog(playerid);
}

public ShowBankRetDialog(playerid)
{
    new bal[48], cash[48];
    FormatMoney(g_Bank[playerid], bal, sizeof(bal));
    FormatMoney(g_Money[playerid], cash, sizeof(cash));
    new cap[128];
    format(cap, sizeof(cap), "{7DF9FF}BANCO DE ALTA PREVIA\n\nEn banco: {FFFFFF}%s\nEn efectivo: {FFFFFF}%s\n\nEscribe la cantidad a retirar:", bal, cash);
    ShowDialog(playerid, DLG_BANCO_RET, DIALOG_STYLE_INPUT, cap, "Retirar", "");
}

public HandleBankRet(playerid, const inputtext[])
{
    new amount = floatround(floatstr(inputtext));
    if (amount <= 0)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Cantidad invalida.");
        ShowBankDialog(playerid);
        return;
    }
    if (amount > g_Bank[playerid])
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No tienes tanto dinero en el banco.");
        ShowBankDialog(playerid);
        return;
    }
    g_Bank[playerid] -= amount;
    g_Money[playerid] += amount;
    SetPlayerMoney(playerid, g_Money[playerid]);
    RefreshMoneyTD(playerid);
    new s[48];
    FormatMoney(amount, s, sizeof(s));
    SendClientMessage(playerid, COLOR_GREEN, "[AP] Has retirado: ");
    SendClientMessage(playerid, COLOR_GREEN, s);
    Player_Save(playerid);
    ShowBankDialog(playerid);
}

// ---------------------------------------------------------------------------
//  COMANDOS DE DINERO
// ---------------------------------------------------------------------------
command:dinero(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;
    new cash[48], bank[48];
    FormatMoney(g_Money[playerid], cash, sizeof(cash));
    FormatMoney(g_Bank[playerid], bank, sizeof(bank));
    SendClientMessage(playerid, COLOR_AP, "[AP] Efectivo: ");
    SendClientMessage(playerid, COLOR_WHITE, cash);
    SendClientMessage(playerid, COLOR_AP, "[AP] Banco: ");
    SendClientMessage(playerid, COLOR_WHITE, bank);
    return 1;
}

command:banco(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;
    // debe estar cerca del banco
    new idx = FindPOI(POI_BANK);
    if (idx != -1)
    {
        new Float:x, Float:y, Float:z;
        GetPOIPos(idx, x, y, z);
        if (!PlayerNearPoint(playerid, x, y, z, 20.0))
        {
            SendClientMessage(playerid, COLOR_RED, "[AP] Tienes que estar en el banco para usarlo.");
            return 1;
        }
    }
    ShowBankDialog(playerid);
    return 1;
}

command:transferir(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;
    new target, amount;
    if (!GetParamInt(params, 0, target) || !GetParamInt(params, 1, amount))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /transferir [id] [cantidad]");
        return 1;
    }
    if (target == playerid)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No puedes transferirte a ti mismo.");
        return 1;
    }
    if (!IsLoggedIn(target))
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Ese jugador no está en línea.");
        return 1;
    }
    if (amount <= 0 || amount > 10000000)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Cantidad invalida (maximo $10,000,000).");
        return 1;
    }
    if (g_Money[playerid] < amount)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No tienes dinero suficiente.");
        return 1;
    }
    g_Money[playerid] -= amount;
    g_Money[target] += amount;
    SetPlayerMoney(playerid, g_Money[playerid]);
    SetPlayerMoney(target, g_Money[target]);
    RefreshMoneyTD(playerid);
    RefreshMoneyTD(target);

    new s[48];
    FormatMoney(amount, s, sizeof(s));
    new m[128];
    format(m, sizeof(m), "[AP] Transferiste %s a %s", s, g_PlayerName[target]);
    SendClientMessage(playerid, COLOR_GREEN, m);
    format(m, sizeof(m), "[AP] %s te ha transferido %s", g_PlayerName[playerid], s);
    SendClientMessage(target, COLOR_GREEN, m);

    Player_Save(playerid);
    Player_Save(target);
    return 1;
}

command:pagar(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;
    new target, amount;
    if (!GetParamInt(params, 0, target) || !GetParamInt(params, 1, amount))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /pagar [id] [cantidad]");
        return 1;
    }
    if (target == playerid)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No puedes pagarte a ti mismo.");
        return 1;
    }
    if (!IsLoggedIn(target))
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Ese jugador no está en línea.");
        return 1;
    }
    if (amount <= 0 || amount > 100000000)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Cantidad invalida.");
        return 1;
    }
    if (g_Money[playerid] < amount)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No tienes dinero suficiente.");
        return 1;
    }
    g_Money[playerid] -= amount;
    g_Money[target] += amount;
    SetPlayerMoney(playerid, g_Money[playerid]);
    SetPlayerMoney(target, g_Money[target]);
    RefreshMoneyTD(playerid);
    RefreshMoneyTD(target);

    new s[48];
    FormatMoney(amount, s, sizeof(s));
    new m[128];
    format(m, sizeof(m), "[AP] Le diste %s a %s", s, g_PlayerName[target]);
    SendClientMessage(playerid, COLOR_GREEN, m);
    format(m, sizeof(m), "[AP] %s te ha pagado %s", g_PlayerName[playerid], s);
    SendClientMessage(target, COLOR_GREEN, m);

    Player_Save(playerid);
    Player_Save(target);
    return 1;
}

command:top(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, "SELECT name, money + bank AS total FROM players WHERE online = 1 ORDER BY total DESC LIMIT 5");
    if (c == MYSQL_INVALID_CACHE)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Error de base de datos.");
        return 1;
    }
    new rc;
    cache_get_row_count(rc);
    if (rc < 1)
    {
        cache_delete(c);
        SendClientMessage(playerid, COLOR_YELLOW, "[AP] No hay nadie mas en linea.");
        return 1;
    }
    SendClientMessage(playerid, COLOR_AP, "=========== TOP 5 ===========");
    for (new i = 0; i < rc; i++)
    {
        new name[24], total;
        cache_get_value_name(i, "name", name, sizeof(name));
        cache_get_value_name_int(i, "total", total);
        new s[48], m[96];
        FormatMoney(total, s, sizeof(s));
        format(m, sizeof(m), "{FFFFFF}%d. {7DF9FF}%s {FFFFFF}- {FFFFFF}%s", i + 1, name, s);
        SendClientMessage(playerid, -1, m);
    }
    cache_delete(c);
    return 1;
}

command:stats(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;
    new jn[32], an[32], fn[48], gn[32];
    JobName(g_Job[playerid], jn, sizeof(jn));
    AdminName(g_AdminLevel[playerid], an, sizeof(an));
    if (g_Faction[playerid] > 0) copy(fn,  g_FactionName[g_Faction[playerid]]);
    else copy(fn,  "Ninguna");
    if (g_Gang[playerid] > 0) copy(gn,  g_GangName[g_Gang[playerid]]);
    else copy(gn,  "Ninguna");

    new cash[48], bank[48];
    FormatMoney(g_Money[playerid], cash, sizeof(cash));
    FormatMoney(g_Bank[playerid], bank, sizeof(bank));

    SendClientMessage(playerid, COLOR_AP, "----------- TUS STATS ----------");
    SendClientMessage(playerid, COLOR_WHITE, "[AP] Trabajo: ");
    SendClientMessage(playerid, COLOR_WHITE, jn);
    SendClientMessage(playerid, COLOR_WHITE, "[AP] Nivel de trabajo: ");
    new t[16];
    format(t, sizeof(t), "%d", g_JobLevel[playerid]);
    SendClientMessage(playerid, COLOR_WHITE, t);
    SendClientMessage(playerid, COLOR_WHITE, "[AP] Facción: ");
    SendClientMessage(playerid, COLOR_WHITE, fn);
    SendClientMessage(playerid, COLOR_WHITE, "[AP] Banda: ");
    SendClientMessage(playerid, COLOR_WHITE, gn);
    SendClientMessage(playerid, COLOR_WHITE, "[AP] Dinero: ");
    SendClientMessage(playerid, COLOR_WHITE, cash);
    SendClientMessage(playerid, COLOR_WHITE, "[AP] Banco: ");
    SendClientMessage(playerid, COLOR_WHITE, bank);
    SendClientMessage(playerid, COLOR_WHITE, "[AP] Nivel: ");
    format(t, sizeof(t), "%d (XP: %d)", g_Level[playerid], g_XP[playerid]);
    SendClientMessage(playerid, COLOR_WHITE, t);
    SendClientMessage(playerid, COLOR_WHITE, "[AP] Rango: ");
    SendClientMessage(playerid, COLOR_WHITE, an);
    return 1;
}

command:skin(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;
    new sk;
    if (!GetParamInt(params, 0, sk))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /skin [id]  (ej: /skin 153)");
        return 1;
    }
    if (sk < 0 || sk > 300)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] ID de skin invalido.");
        return 1;
    }
    if (sk == 0)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Ese skin no se puede usar.");
        return 1;
    }
    SetPlayerSkin(playerid, sk);
    g_Skin[playerid] = sk;
    Player_Save(playerid);
    SendClientMessage(playerid, COLOR_GREEN, "[AP] Skin cambiado correctamente.");
    return 1;
}

