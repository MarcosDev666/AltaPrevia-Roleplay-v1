/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/commands/player.pwn
 Comandos de jugador: ayuda, menu principal, emotes con animaciones,
 reporte a staff, zonas del mapa y otras acciones sociales.
=============================================================================*/

#if defined _includes_player_cmds
    #endinput
#endif
#define _includes_player_cmds

// ---------------------------------------------------------------------------
//  AYUDA
// ---------------------------------------------------------------------------
command:ayuda(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;
    SendClientMessage(playerid, COLOR_AP, "========== ALTA PREVIA RP ==========");
    SendClientMessage(playerid, COLOR_WHITE, "[AP] /menu          - Menu principal");
    SendClientMessage(playerid, COLOR_WHITE, "[AP] /stats         - Tu perfil");
    SendClientMessage(playerid, COLOR_WHITE, "[AP] /dinero        - Ver dinero");
    SendClientMessage(playerid, COLOR_WHITE, "[AP] /banco         - Banco (depositar/retirar)");
    SendClientMessage(playerid, COLOR_WHITE, "[AP] /transferir    - Transferir dinero [id] [monto]");
    SendClientMessage(playerid, COLOR_WHITE, "[AP] /pagar         - Pagar a alguien [id] [monto]");
    SendClientMessage(playerid, COLOR_WHITE, "[AP] /top           - Top 5 mas ricos");
    SendClientMessage(playerid, COLOR_WHITE, "[AP] /skin [id]     - Cambiar de skin");
    SendClientMessage(playerid, COLOR_AP, "---------- TRABAJOS ----------");
    SendClientMessage(playerid, COLOR_WHITE, "[AP] /trabajos      - Ver trabajos disponibles");
    SendClientMessage(playerid, COLOR_WHITE, "[AP] /trabajar      - Menu de tu trabajo");
    SendClientMessage(playerid, COLOR_WHITE, "[AP] /ascenso       - Pedir ascenso");
    SendClientMessage(playerid, COLOR_AP, "---------- VEHICULOS ----------");
    SendClientMessage(playerid, COLOR_WHITE, "[AP] /concesionario - Comprar vehiculo");
    SendClientMessage(playerid, COLOR_WHITE, "[AP] /garaje        - Tus vehiculos");
    SendClientMessage(playerid, COLOR_WHITE, "[AP] /vendervehiculo- Vender tu vehiculo");
    SendClientMessage(playerid, COLOR_WHITE, "[AP] /gasolina      - Repostar en gasolinera");
    SendClientMessage(playerid, COLOR_AP, "---------- SOCIEDAD ----------");
    SendClientMessage(playerid, COLOR_WHITE, "[AP] /banda         - Menu de bandas");
    SendClientMessage(playerid, COLOR_WHITE, "[AP] /faccion       - Tu faccion");
    SendClientMessage(playerid, COLOR_WHITE, "[AP] /referir       - Tu codigo de referido");
    SendClientMessage(playerid, COLOR_WHITE, "[AP] /referido [id] - Cobrar referencia");
    SendClientMessage(playerid, COLOR_WHITE, "[AP] /reporte [txt] - Reportar a un staff");
    SendClientMessage(playerid, COLOR_WHITE, "[AP] /discord       - Vincular tu Discord");
    SendClientMessage(playerid, COLOR_WHITE, "[AP] /zonas         - Zonas del mapa");
    return 1;
}

// ---------------------------------------------------------------------------
//  MENU PRINCIPAL
// ---------------------------------------------------------------------------
command:menu(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;
    ShowDialog(playerid, DLG_MENU, DIALOG_STYLE_LIST,
        "{7DF9FF}ALTA PREVIA RP - MENU PRINCIPAL",
        "Perfil (/stats)\n\nBanco (/banco)\n\nTrabajos (/trabajos)\n\nConcesionario (/concesionario)\n\nGaraje (/garaje)\n\nMercado Negro (/mercado)\n\nBanda (/banda)\n\nFaccion (/faccion)\n\nDiscord (/discord)\n\nAyuda (/ayuda)");
    return 1;
}

public HandleMenu(playerid, listitem)
{
    if (listitem < 0) return;
    switch (listitem)
    {
        case 0: stats(playerid, "");
        case 1: ShowBankDialog(playerid);
        case 2: ShowDialog(playerid, DLG_TRABAJOS, DIALOG_STYLE_LIST,
                "{7DF9FF}CENTRO DE EMPLEO - ALTA PREVIA\n\n Elige un trabajo para ver informacion:",
                "Policia\nParamedico\nMecanico\nRemolque\nBombero\nTaxista\nCamionero\nPescador\nGranjero\nBasurero\n\nSalir");
        case 3: concesionario(playerid, "");
        case 4: ShowGarageDialog(playerid);
        case 5: mercado(playerid, "");
        case 6: GangShowInfo(playerid);
        case 7: faccion(playerid, "");
        case 8: ShowDiscordDialog(playerid);
        case 9: ayuda(playerid, "");
    }
}

// ---------------------------------------------------------------------------
//  EMOTES (animaciones + frases)
// ---------------------------------------------------------------------------
stock EmoteDo(playerid, const verb[])
{
    if (!IsLoggedIn(playerid)) return;
    if (GetTickCount() - g_SpeakCd[playerid] < 3000) return;
    g_SpeakCd[playerid] = GetTickCount();
    new t[160];
    format(t, sizeof(t), "%s %s a la gente de la zona.", g_PlayerName[playerid], verb);
    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        if (!g_Connected[i] || !g_LoggedIn[i]) continue;
        if (GetPlayerVirtualWorld(i) != GetPlayerVirtualWorld(playerid)) continue;
        new Float:ax, Float:ay, Float:az, Float:bx, Float:by, Float:bz;
        GetPlayerPos(i, ax, ay, az);
        GetPlayerPos(playerid, bx, by, bz);
        if (PointDistance(ax, ay, az, bx, by, bz) < 50.0)
            SendClientMessage(i, COLOR_GRAY, t);
    }
}

command:saludar(playerid, params[]) { EmoteDo(playerid, "saluda"); return 1; }
command:sonreir(playerid, params[]) { EmoteDo(playerid, "sonrie"); return 1; }
command:llorar(playerid, params[])  { EmoteDo(playerid, "llora"); return 1; }

command:abrazar(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;
    new target;
    if (!GetParamInt(params, 0, target) || target == playerid || !IsLoggedIn(target))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /abrazar [id]");
        return 1;
    }
    new t[160];
    format(t, sizeof(t), "%s le da un abrazo a %s.", g_PlayerName[playerid], g_PlayerName[target]);
    SendClientMessage(playerid, COLOR_GRAY, t);
    SendClientMessage(target, COLOR_GRAY, t);
    return 1;
}

command:beso(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;
    new target;
    if (!GetParamInt(params, 0, target) || target == playerid || !IsLoggedIn(target))
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /beso [id]");
        return 1;
    }
    new t[160];
    format(t, sizeof(t), "%s le da un beso a %s.", g_PlayerName[playerid], g_PlayerName[target]);
    SendClientMessage(playerid, COLOR_GRAY, t);
    SendClientMessage(target, COLOR_GRAY, t);
    return 1;
}

command:bailar(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;
    if (GetTickCount() - g_SpeakCd[playerid] < 3000) return 1;
    g_SpeakCd[playerid] = GetTickCount();
    PlayAnimation(playerid, "DANCE_01", "DANCE", 3.0, 1, 1, 1, 1, 1, 1);
    return 1;
}

command:sentado(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;
    PlayAnimation(playerid, "SIT_V", "SIT", 6.0, 1, 1, 1, 1, 1, 1);
    return 1;
}

command:cigarro(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;
    if (GetTickCount() - g_SpeakCd[playerid] < 3000) return 1;
    g_SpeakCd[playerid] = GetTickCount();
    PlayAnimation(playerid, "SMOKE", "SMOKE", 2.5, 1, 1, 1, 1, 1, 1);
    return 1;
}

command:comida(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;
    if (GetTickCount() - g_SpeakCd[playerid] < 3000) return 1;
    g_SpeakCd[playerid] = GetTickCount();
    PlayAnimation(playerid, "EAT_01", "EAT", 3.0, 1, 1, 1, 1, 1, 1);
    return 1;
}

// ---------------------------------------------------------------------------
//  REPORTE A STAFF
// ---------------------------------------------------------------------------
command:reporte(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;
    if (strlen(params) < 5)
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /reporte [razon del reporte]");
        return 1;
    }
    new esc[160];
    mysql_escape_string(params, esc, sizeof(esc));
    new q[256];
    format(q, sizeof(q), "INSERT INTO tickets (player_id, player_name, reason, created_at, closed) VALUES (%d, '%s', '%s', %d, 0)",
        g_PlayerId[playerid], esc, esc, time());
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c != MYSQL_INVALID_CACHE) cache_delete(c);
    SendClientMessage(playerid, COLOR_GREEN, "[AP] Reporte enviado al equipo de staff.");
    NotifyStaff(ADMIN_HELPER, "[REPORTE] Nuevo reporte recibido.");
    return 1;
}

// ---------------------------------------------------------------------------
//  ZONAS DEL MAPA (mapeo)
// ---------------------------------------------------------------------------
command:zonas(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;
    new poi_names[][32] =
    {
        "Hospital", "Policia", "Banco", "Bomberos",
        "Concesionario Alta Motors", "Concesionario Previa Motors", "Concesionario Bucaneero",
        "Mercado Negro", "Gasolinera", "Puerto de Pesca",
        "Granja", "Oficina de Taxis", "Almacen de Camiones",
        "Taller Mecanico", "Servicio de Gruas", "Servicio de Basura"
    };
    SendClientMessage(playerid, COLOR_AP, "=========== ZONAS DEL MAPA ===========");
    for (new i = 0; i < sizeof(g_POI); i++)
    {
        new t[96];
        format(t, sizeof(t), "{7DF9FF}%-24s {FFFFFF}(%d, %d)", poi_names[i], floatround(g_POI[i][px]), floatround(g_POI[i][py]));
        SendClientMessage(playerid, -1, t);
    }
    return 1;
}

// ---------------------------------------------------------------------------
//  RADIO DE TRABAJO (habla solo para tu faccion)
// ---------------------------------------------------------------------------
command:radio(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;
    if (g_Faction[playerid] <= 0)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Necesitas un trabajo para usar la radio.");
        return 1;
    }
    if (strlen(params) < 2)
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /radio [mensaje]");
        return 1;
    }
    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        if (!g_Connected[i] || !g_LoggedIn[i]) continue;
        if (g_Faction[i] != g_Faction[playerid]) continue;
        new t[192];
        format(t, sizeof(t), "{7DF9FF}[RADIO] {FFFFFF}%s: {FFFFFF}%s", g_PlayerName[playerid], params);
        SendClientMessage(i, -1, t);
    }
    return 1;
}

