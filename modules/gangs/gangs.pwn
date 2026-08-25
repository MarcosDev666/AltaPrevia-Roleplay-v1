/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/gangs/gangs.pwn
 Sistema de bandas: crear, invitar, expulsar, salir, color, territorio,
 guerra y lista de miembros. Persistencia en MySQL.
=============================================================================*/

#if defined _includes_gangs
    #endinput
#endif
#define _includes_gangs

#define GANG_CREATE_COST 500000
#define GANG_MAX_MEMBERS 10

// ---------------------------------------------------------------------------
public LoadGangs()
{
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, "SELECT id, name, tag, color, leader_id FROM gangs ORDER BY id");
    if (c == MYSQL_INVALID_CACHE)
    {
        print("[BANDAS] Error al cargar la tabla gangs.");
        return;
    }
    new rc;
    cache_get_row_count(rc);
    new loaded = 0;
    for (new i = 0; i < rc && i < MAX_GANGS; i++)
    {
        new id;
        cache_get_value_name_int(i, "id", id);
        if (id < 1 || id >= MAX_GANGS) continue;
        g_GangId[i] = id;
        cache_get_value_name(i, "name", g_GangName[id], 32);
        cache_get_value_name(i, "tag", g_GangTag[id], 8);
        cache_get_value_name_int(i, "color", g_GangColor[id]);
        cache_get_value_name_int(i, "leader_id", g_GangLeader[id]);
        loaded++;
    }
    cache_delete(c);

    // miembros
    c = mysql_query(MYSQL_DEFAULT_HANDLE, "SELECT gang_id, player_id, player_name, rank FROM gang_members ORDER BY id");
    if (c != MYSQL_INVALID_CACHE)
    {
        cache_get_row_count(rc);
        for (new i = 0; i < rc; i++)
        {
            new gid, pid, rank;
            cache_get_value_name_int(i, "gang_id", gid);
            cache_get_value_name_int(i, "player_id", pid);
            cache_get_value_name_int(i, "rank", rank);
            if (gid < 1 || gid >= MAX_GANGS) continue;
            if (g_GangMemberCount[gid] >= GANG_MAX_MEMBERS) continue;
            g_GangMembers[gid][g_GangMemberCount[gid]] = pid;
            g_GangMemberCount[gid]++;
        }
        cache_delete(c);
    }
    print("[BANDAS] Cargadas %d bandas.", loaded);
}

stock GangCountMembers(gid)
{
    return g_GangMemberCount[gid];
}

stock bool:GangIsMember(gid, dbid)
{
    for (new i = 0; i < g_GangMemberCount[gid]; i++)
        if (g_GangMembers[gid][i] == dbid) return true;
    return false;
}

stock GangFindByName(const name[])
{
    for (new i = 0; i < MAX_GANGS; i++)
    {
        if (g_GangName[i][0] == '\0') continue;
        if (!strcmp(g_GangName[i], name, true)) return i;
    }
    return -1;
}

// ---------------------------------------------------------------------------
command:banda(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;

    // subcomando opcional (solo info si no hay params)
    new sub[24];
    if (GetParam(params, 0, sub, sizeof(sub)))
    {
        if (!strcmp(sub, "info", true))
        {
            GangShowInfo(playerid);
            return 1;
        }
        if (!strcmp(sub, "crear", true))
        {
            new name[32];
            if (!GetParam(params, 1, name, sizeof(name)))
            {
                SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /banda crear [nombre]");
                return 1;
            }
            GangCreate(playerid, name);
            return 1;
        }
        if (!strcmp(sub, "invitar", true))
        {
            new target;
            if (!GetParamInt(params, 1, target))
            {
                SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /banda invitar [id]");
                return 1;
            }
            GangInvite(playerid, target);
            return 1;
        }
        if (!strcmp(sub, "expulsar", true))
        {
            new target;
            if (!GetParamInt(params, 1, target))
            {
                SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /banda expulsar [id]");
                return 1;
            }
            GangKick(playerid, target);
            return 1;
        }
        if (!strcmp(sub, "salir", true))
        {
            GangLeave(playerid);
            return 1;
        }
        if (!strcmp(sub, "color", true))
        {
            SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /banda color [id]  (ej: /banda color 1  -> rojo, 2 -> verde, 5 -> azul)");
            return 1;
        }
        if (!strcmp(sub, "territorio", true))
        {
            new terr[32];
            if (!GetParam(params, 1, terr, sizeof(terr)))
            {
                SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /banda territorio [nombre]");
                return 1;
            }
            GangSetTerritory(playerid, terr);
            return 1;
        }
        if (!strcmp(sub, "guerra", true))
        {
            new name[32];
            if (!GetParam(params, 1, name, sizeof(name)))
            {
                SendClientMessage(playerid, COLOR_AP, "[AP] Uso: /banda guerra [nombre]");
                return 1;
            }
            GangWar(playerid, name);
            return 1;
        }
    }

    GangShowInfo(playerid);
    return 1;
}

// ---------------------------------------------------------------------------
public GangShowInfo(playerid)
{
    if (g_Gang[playerid] < 1 || g_Gang[playerid] >= MAX_GANGS)
    {
        SendClientMessage(playerid, COLOR_YELLOW, "[AP] No estas en ninguna banda. Crea una: /banda crear [nombre] ($500,000)");
        return;
    }
    new gid = g_Gang[playerid];
    SendClientMessage(playerid, COLOR_AP, "=========== TU BANDA ===========");
    SendClientMessage(playerid, COLOR_WHITE, g_GangName[gid]);
    SendClientMessage(playerid, COLOR_WHITE, "[AP] Tag: ");
    SendClientMessage(playerid, COLOR_WHITE, g_GangTag[gid]);
    SendClientMessage(playerid, COLOR_WHITE, "[AP] Miembros: ");
    new t[16];
    format(t, sizeof(t), "%d / %d", g_GangMemberCount[gid], GANG_MAX_MEMBERS);
    SendClientMessage(playerid, COLOR_WHITE, t);
    new leadername[32];
    leadername[0] = '\0';
    for (new p = 0; p < MAX_PLAYERS; p++)
        if (g_Connected[p] && g_LoggedIn[p] && g_PlayerId[p] == g_GangLeader[gid])
        {
            copy(leadername,  g_PlayerName[p]);
            break;
        }
    SendClientMessage(playerid, COLOR_WHITE, "[AP] Lider: ");
    SendClientMessage(playerid, COLOR_WHITE, leadername);
    // lista de miembros
    new list[512];
    copy(list,  "");
    for (new i = 0; i < g_GangMemberCount[gid]; i++)
    {
        new found = false;
        for (new p = 0; p < MAX_PLAYERS; p++)
        {
            if (g_Connected[p] && g_LoggedIn[p] && g_PlayerId[p] == g_GangMembers[gid][i])
            {
                strcat(list, g_PlayerName[p]);
                found = true;
                break;
            }
        }
        if (!found) strcat(list, "(offline)");
        if (i < g_GangMemberCount[gid] - 1) strcat(list, ", ");
    }
    SendClientMessage(playerid, COLOR_GRAY, list);
}

// ---------------------------------------------------------------------------
public GangCreate(playerid, const name[])
{
    if (g_Gang[playerid] > 0)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Ya estas en una banda. Sal primero: /banda salir");
        return;
    }
    new nlen = strlen(name);
    if (nlen < 3 || nlen > 14)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] El nombre debe tener entre 3 y 14 caracteres.");
        return;
    }
    for (new i = 0; i < nlen; i++)
    {
        new c = name[i];
        if (!((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == '_' || c == ' '))
        {
            SendClientMessage(playerid, COLOR_RED, "[AP] Nombres invalidos: solo letras, numeros, espacios y _");
            return;
        }
    }
    if (GangFindByName(name) != -1)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Ya existe una banda con ese nombre.");
        return;
    }
    if (g_Money[playerid] < GANG_CREATE_COST)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Necesitas $500,000 para crear una banda.");
        return;
    }

    // siguiente id libre
    new gid = 0;
    for (new i = 0; i < MAX_GANGS; i++)
        if (g_GangName[i][0] == '\0') { gid = i; break; }
    if (gid == 0 && g_GangName[0][0] != '\0')
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No hay huecos para bandas nuevas.");
        return;
    }

    TakeMoney(playerid, GANG_CREATE_COST, "Creacion de banda");
    g_GangId[gid] = gid;
    copy(g_GangName[gid],  name);
    copy(g_GangTag[gid],  name);
    g_GangTag[gid][3] = '\0'; // tag = 3 primeras letras
    g_GangColor[gid] = 1;
    g_GangLeader[gid] = g_PlayerId[playerid];
    g_GangMemberCount[gid] = 1;
    g_GangMembers[gid][0] = g_PlayerId[playerid];
    g_Gang[playerid] = gid;

    new esc[32];
    mysql_escape_string(name, esc, sizeof(esc));
    new q[256];
    format(q, sizeof(q), "INSERT INTO gangs (id, name, tag, color, leader_id, created_at) VALUES (%d, '%s', '%s', 1, %d, %d)",
        gid, esc, g_GangTag[gid], g_PlayerId[playerid], time());
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c != MYSQL_INVALID_CACHE) cache_delete(c);
    format(q, sizeof(q), "INSERT INTO gang_members (gang_id, player_id, player_name, rank, joined_at) VALUES (%d, %d, '%s', 3, %d)",
        gid, g_PlayerId[playerid], esc, time());
    c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c != MYSQL_INVALID_CACHE) cache_delete(c);

    Player_Save(playerid);
    SendClientMessage(playerid, COLOR_GREEN, "[AP] Banda creada: ");
    SendClientMessage(playerid, COLOR_GREEN, name);
    SendClientMessage(playerid, COLOR_YELLOW, "[AP] Invita miembros: /banda invitar [id]");
}

// ---------------------------------------------------------------------------
public GangInvite(playerid, target)
{
    if (g_Gang[playerid] < 1)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No estas en ninguna banda.");
        return;
    }
    new gid = g_Gang[playerid];
    if (g_GangLeader[gid] != g_PlayerId[playerid])
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Solo el lider puede invitar.");
        return;
    }
    if (!IsLoggedIn(target) || target == playerid)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Objetivo invalido.");
        return;
    }
    if (g_Gang[target] > 0)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Ese jugador ya pertenece a otra banda.");
        return;
    }
    if (g_GangMemberCount[gid] >= GANG_MAX_MEMBERS)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] La banda esta llena.");
        return;
    }
    g_GangMembers[gid][g_GangMemberCount[gid]] = g_PlayerId[target];
    g_GangMemberCount[gid]++;
    g_Gang[target] = gid;

    new esc[32];
    mysql_escape_string(g_PlayerName[target], esc, sizeof(esc));
    new q[160];
    format(q, sizeof(q), "INSERT INTO gang_members (gang_id, player_id, player_name, rank, joined_at) VALUES (%d, %d, '%s', 1, %d)",
        gid, g_PlayerId[target], esc, time());
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c != MYSQL_INVALID_CACHE) cache_delete(c);
    Player_Save(target);

    new t[96];
    format(t, sizeof(t), "[AP] %s te ha invitado a su banda %s.", g_PlayerName[playerid], g_GangName[gid]);
    SendClientMessage(target, COLOR_GREEN, t);
    SendClientMessage(playerid, COLOR_GREEN, "[AP] Miembro invitado correctamente.");
}

// ---------------------------------------------------------------------------
public GangKick(playerid, target)
{
    if (g_Gang[playerid] < 1) return;
    new gid = g_Gang[playerid];
    if (g_GangLeader[gid] != g_PlayerId[playerid])
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Solo el lider puede expulsar.");
        return;
    }
    if (g_Gang[target] != gid)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Ese jugador no es de tu banda.");
        return;
    }
    // quitar del array
    for (new i = 0; i < g_GangMemberCount[gid]; i++)
    {
        if (g_GangMembers[gid][i] == g_PlayerId[target])
        {
            g_GangMembers[gid][i] = g_GangMembers[gid][g_GangMemberCount[gid] - 1];
            g_GangMemberCount[gid]--;
            break;
        }
    }
    g_Gang[target] = 0;
    new esc[32];
    mysql_escape_string(g_PlayerName[target], esc, sizeof(esc));
    new q[96];
    format(q, sizeof(q), "DELETE FROM gang_members WHERE player_id = %d", g_PlayerId[target]);
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c != MYSQL_INVALID_CACHE) cache_delete(c);
    Player_Save(target);
    SendClientMessage(target, COLOR_YELLOW, "[AP] Has sido expulsado de tu banda.");
}

// ---------------------------------------------------------------------------
public GangLeave(playerid)
{
    if (g_Gang[playerid] < 1)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No estas en ninguna banda.");
        return;
    }
    new gid = g_Gang[playerid];
    for (new i = 0; i < g_GangMemberCount[gid]; i++)
    {
        if (g_GangMembers[gid][i] == g_PlayerId[playerid])
        {
            g_GangMembers[gid][i] = g_GangMembers[gid][g_GangMemberCount[gid] - 1];
            g_GangMemberCount[gid]--;
            break;
        }
    }
    // si era lider, pasa el liderazgo al siguiente
    if (g_GangLeader[gid] == g_PlayerId[playerid])
    {
        if (g_GangMemberCount[gid] > 0)
            g_GangLeader[gid] = g_GangMembers[gid][0];
        else
            g_GangLeader[gid] = 0;
    }
    g_Gang[playerid] = 0;
    new esc[32];
    mysql_escape_string(g_PlayerName[playerid], esc, sizeof(esc));
    new q[96];
    format(q, sizeof(q), "DELETE FROM gang_members WHERE player_id = %d", g_PlayerId[playerid]);
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c != MYSQL_INVALID_CACHE) cache_delete(c);
    Player_Save(playerid);
    SendClientMessage(playerid, COLOR_GREEN, "[AP] Has salido de tu banda.");
}

// ---------------------------------------------------------------------------
stock GangSetColor(playerid, color)
{
    if (g_Gang[playerid] < 1)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No estas en ninguna banda.");
        return;
    }
    new gid = g_Gang[playerid];
    if (g_GangLeader[gid] != g_PlayerId[playerid])
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Solo el lider puede cambiar el color.");
        return;
    }
    g_GangColor[gid] = color;
    new q[64];
    format(q, sizeof(q), "UPDATE gangs SET color = %d WHERE id = %d", color, gid);
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c != MYSQL_INVALID_CACHE) cache_delete(c);
    SendClientMessage(playerid, COLOR_GREEN, "[AP] Color de la banda actualizado.");
}

// ---------------------------------------------------------------------------
public GangSetTerritory(playerid, const terr[])
{
    if (g_Gang[playerid] < 1)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No estas en ninguna banda.");
        return;
    }
    new gid = g_Gang[playerid];
    if (g_GangLeader[gid] != g_PlayerId[playerid])
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Solo el lider puede cambiar el territorio.");
        return;
    }
    new esc[32];
    mysql_escape_string(terr, esc, sizeof(esc));
    new q[128];
    format(q, sizeof(q), "UPDATE gangs SET territory = '%s' WHERE id = %d", esc, gid);
    new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
    if (c != MYSQL_INVALID_CACHE) cache_delete(c);
    SendClientMessage(playerid, COLOR_GREEN, "[AP] Territorio actualizado.");
}

// ---------------------------------------------------------------------------
public GangWar(playerid, const target_name[])
{
    if (g_Gang[playerid] < 1)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No estas en ninguna banda.");
        return;
    }
    new gid = g_Gang[playerid];
    if (g_GangLeader[gid] != g_PlayerId[playerid])
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Solo el lider puede declarar la guerra.");
        return;
    }
    new tg = GangFindByName(target_name);
    if (tg == -1)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Esa banda no existe.");
        return;
    }
    if (tg == gid)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No puedes declarar la guerra a tu propia banda.");
        return;
    }
    new t[160];
    format(t, sizeof(t), "[GUERRA] %s ha declarado la guerra a %s!", g_GangName[gid], g_GangName[tg]);
    SendClientMessageToAll(COLOR_ORANGE, t);
    AddLog("BANDAS", g_GangName[gid], t);
}

