/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/factions/factions.pwn
 Sistema de facciones: cada trabajo pertenece a una faccion (gobierno,
 policia, ems, bomberos, ...). Se cargan desde MySQL al iniciar.
=============================================================================*/

#if defined _includes_factions
    #endinput
#endif
#define _includes_factions

// ---------------------------------------------------------------------------
public LoadFactions()
{
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, "SELECT id, name, tag, color FROM factions ORDER BY id");
    if (c == MYSQL_INVALID_CACHE)
    {
        print("[FACCIONES] Error al cargar (usa la tabla factions del SQL).");
        return;
    }
    new rc;
    cache_get_row_count(rc);
    new loaded = 0;
    for (new i = 0; i < rc && i < MAX_FACTIONS; i++)
    {
        new id;
        cache_get_value_name_int(i, "id", id);
        if (id < 1 || id >= MAX_FACTIONS) continue;
        cache_get_value_name(i, "name", g_FactionName[id], 48);
        cache_get_value_name(i, "tag", g_FactionTag[id], 16);
        cache_get_value_name_int(i, "color", g_FactionColor[id]);
        loaded++;
    }
    cache_delete(c);
    print("[FACCIONES] Cargadas %d facciones.", loaded);
}

// ---------------------------------------------------------------------------
command:faccion(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;
    if (g_Faction[playerid] > 0)
    {
        SendClientMessage(playerid, COLOR_AP, "[AP] Tu faccion: ");
        SendClientMessage(playerid, COLOR_WHITE, g_FactionName[g_Faction[playerid]]);
    }
    else
    {
        SendClientMessage(playerid, COLOR_YELLOW, "[AP] No perteneces a ninguna faccion. Consigue un trabajo para unirse a una.");
    }

    // listar facciones con miembros online
    new list[1024];
    copy(list,  "");
    new any = 0;
    for (new f = 1; f < MAX_FACTIONS; f++)
    {
        if (g_FactionName[f][0] == '\0') continue;
        any = 1;
        new members = 0;
        for (new p = 0; p < MAX_PLAYERS; p++)
            if (g_Connected[p] && g_LoggedIn[p] && g_Faction[p] == f) members++;
        new ln[96];
        format(ln, sizeof(ln), "{FFFFFF}%s {7DF9FF}[%s] {FFFFFF}- {FFFFFF}%d en linea", g_FactionName[f], g_FactionTag[f], members);
        strcat(list, ln);
        strcat(list, "\n");
    }
    if (!any)
    {
        SendClientMessage(playerid, COLOR_GRAY, "[AP] No hay facciones cargadas.");
        return 1;
    }
    ShowDialog(playerid, DLG_FACTION_LIST, DIALOG_STYLE_LIST,
        "{7DF9FF}FACCIONES DE ALTA PREVIA", list);
    return 1;
}

