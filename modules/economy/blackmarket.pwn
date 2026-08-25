/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/economy/blackmarket.pwn
 Mercado negro: compra y venta de armas en la playa, por dialogs.
=============================================================================*/

#if defined _includes_blackmarket
    #endinput
#endif
#define _includes_blackmarket

enum bm_item { bm_weapon, bm_ammo, bm_price, bm_name[32] }

new g_BlackItems[][bm_item] =
{
    { 4,  0,    15000, "Cuchillo" },
    { 8,  0,    45000, "Katana" },
    { 22, 100,  85000, "Colt 45" },
    { 23, 100,  120000, "Pistola Silenciada" },
    { 24, 60,   150000, "Desert Eagle" },
    { 25, 60,   180000, "Escopeta" },
    { 26, 40,   200000, "Sawn Off" },
    { 27, 60,   260000, "Escopeta de Combate" },
    { 28, 150,  320000, "Micro Uzi" },
    { 29, 150,  400000, "MP5" },
    { 30, 100,  520000, "AK47" },
    { 31, 100,  550000, "M4" },
    { 32, 150,  280000, "Tec9" },
    { 33, 30,   450000, "Rifle de Caza" },
    { 34, 30,   700000, "Rifle Sniper" },
    { 16, 10,   60000,  "Granadas" }
};


// ---------------------------------------------------------------------------
command:mercado(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;

    new idx = FindPOI(POI_MARKET);
    if (idx == -1)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] El mercado no esta disponible.");
        return 1;
    }
    new Float:x, Float:y, Float:z;
    GetPOIPos(idx, x, y, z);
    if (!PlayerNearPoint(playerid, x, y, z, 30.0))
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Tienes que estar en el Mercado Negro (zona de la playa).");
        return 1;
    }

    ShowDialog(playerid, DLG_MERCADO, DIALOG_STYLE_LIST,
        "{FF6666}MERCADO NEGRO\n\n {FFFFFF}El trato aqui es: {FF6666}sin preguntas.\n\n Elige una opcion:",
        "Comprar armas\n\nVender un arma");
    return 1;
}

// ---------------------------------------------------------------------------
//  COMPRAR
// ---------------------------------------------------------------------------
public ShowBMWeapons(playerid)
{
    new list[1024];
    copy(list,  "");
    for (new i = 0; i < sizeof(g_BlackItems); i++)
    {
        new s[48], ln[96];
        FormatMoney(g_BlackItems[i][bm_price], s, sizeof(s));
        format(ln, sizeof(ln), "{FFFFFF}%s {7DF9FF}- {FF6666}%s", g_BlackItems[i][bm_name], s);
        strcat(list, ln);
        if (i < sizeof(g_BlackItems) - 1) strcat(list, "\n");
    }
    ShowDialog(playerid, DLG_MERCADO_ARMA, DIALOG_STYLE_LIST,
        "{FF6666}MERCADO NEGRO - COMPRA", list);
}

public HandleBMWeapon(playerid, listitem)
{
    if (listitem < 0 || listitem >= sizeof(g_BlackItems)) return;
    new s[48], cap[160];
    FormatMoney(g_BlackItems[listitem][bm_price], s, sizeof(s));
    format(cap, sizeof(cap), "{FF6666}COMPRA\n\nArma: {FFFFFF}%s\nPrecio: {FF6666}%s\n\n¿Confirmas la compra?", g_BlackItems[listitem][bm_name], s);
    g_BMPick[playerid] = listitem;
    g_BMAction[playerid] = 0;
    ShowDialog(playerid, DLG_MERCADO_CONFIRM, DIALOG_STYLE_MSGBOX, cap, "Comprar", "Cancelar");
}

//  Confirmacion final (compra o venta segun g_BMAction)
public HandleBMConfirm(playerid, bool:confirm)
{
    if (!confirm)
    {
        g_BMPick[playerid] = -1;
        return;
    }
    new pick = g_BMPick[playerid];
    g_BMPick[playerid] = -1;
    if (pick < 0 || pick >= sizeof(g_BlackItems)) return;

    if (g_BMAction[playerid] == 0)
    {
        // --- COMPRA ---
        if (g_Money[playerid] < g_BlackItems[pick][bm_price])
        {
            SendClientMessage(playerid, COLOR_RED, "[AP] No tienes dinero suficiente.");
            return;
        }
        TakeMoney(playerid, g_BlackItems[pick][bm_price], "Mercado negro");
        GivePlayerWeapon(playerid, g_BlackItems[pick][bm_weapon], g_BlackItems[pick][bm_ammo]);
        new cap[96];
        format(cap, sizeof(cap), "[AP] Has comprado: {FFFFFF}%s", g_BlackItems[pick][bm_name]);
        SendClientMessage(playerid, COLOR_GREEN, cap);
        NotifyStaff(ADMIN_HELPER, "[MERCADO NEGRO] Un jugador compro armas.");
    }
    else
    {
        // --- VENTA ---
        new ammo;
        if (!GetPlayerWeaponData(playerid, g_BlackItems[pick][bm_weapon], ammo))
        {
            SendClientMessage(playerid, COLOR_RED, "[AP] Ya no tienes esa arma.");
            return;
        }
        new val = g_BlackItems[pick][bm_price] / 2;
        RemovePlayerWeapon(playerid, g_BlackItems[pick][bm_weapon]);
        GiveMoney(playerid, val, "Mercado negro");
        new cap[96];
        format(cap, sizeof(cap), "[AP] Has vendido: {FFFFFF}%s", g_BlackItems[pick][bm_name]);
        SendClientMessage(playerid, COLOR_GREEN, cap);
    }
}

// ---------------------------------------------------------------------------
//  VENDER
// ---------------------------------------------------------------------------
public ShowBMSell(playerid)
{
    new list[1024], found = 0;
    copy(list,  "");
    for (new i = 0; i < sizeof(g_BlackItems); i++)
    {
        new ammo;
        if (!GetPlayerWeaponData(playerid, g_BlackItems[i][bm_weapon], ammo)) continue;
        new val = g_BlackItems[i][bm_price] / 2;
        new s[48], ln[96];
        FormatMoney(val, s, sizeof(s));
        format(ln, sizeof(ln), "{FFFFFF}%s {7DF9FF}- pagara {00CC00}%s", g_BlackItems[i][bm_name], s);
        strcat(list, ln);
        if (found < sizeof(g_BlackItems) - 2) strcat(list, "\n");
        found++;
    }
    if (found == 0)
    {
        SendClientMessage(playerid, COLOR_YELLOW, "[AP] No tienes armas para vender.");
        ShowDialog(playerid, DLG_MERCADO, DIALOG_STYLE_LIST,
            "{FF6666}MERCADO NEGRO\n\n {FFFFFF}El trato aqui es: {FF6666}sin preguntas.\n\n Elige una opcion:",
            "Comprar armas\n\nVender un arma");
        return;
    }
    ShowDialog(playerid, DLG_MERCADO_VENDER, DIALOG_STYLE_LIST,
        "{FF6666}MERCADO NEGRO - VENTA\n\n Te pagamos el {00CC00}50%", list);
}

public HandleBMSellPick(playerid, listitem)
{
    // reconstruir la lista para mapear listitem -> indice
    new idx_found = -1, counter = 0;
    for (new i = 0; i < sizeof(g_BlackItems); i++)
    {
        new ammo;
        if (!GetPlayerWeaponData(playerid, g_BlackItems[i][bm_weapon], ammo)) continue;
        if (counter == listitem)
        {
            idx_found = i;
            break;
        }
        counter++;
    }
    if (idx_found == -1) return;

    new val = g_BlackItems[idx_found][bm_price] / 2;
    new s[48], cap[160];
    FormatMoney(val, s, sizeof(s));
    format(cap, sizeof(cap), "{FF6666}VENTA\n\nArma: {FFFFFF}%s\nTe pagamos: {00CC00}%s\n\n¿Confirmas?", g_BlackItems[idx_found][bm_name], s);
    g_BMPick[playerid] = idx_found;
    g_BMAction[playerid] = 1;
    ShowDialog(playerid, DLG_MERCADO_CONFIRM, DIALOG_STYLE_MSGBOX, cap, "Vender", "Cancelar");
}

// ---------------------------------------------------------------------------
//  Acciones del menu principal del mercado (se enlazan en OnShowDialogForPlayer)
// ---------------------------------------------------------------------------

public BMMenuAction(playerid, listitem)
{
    if (listitem == 0)
    {
        g_BMAction[playerid] = 0;
        ShowBMWeapons(playerid);
    }
    else if (listitem == 1)
    {
        g_BMAction[playerid] = 1;
        ShowBMSell(playerid);
    }
}

