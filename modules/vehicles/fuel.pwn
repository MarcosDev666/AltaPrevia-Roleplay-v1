/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/vehicles/fuel.pwn
 Sistema de gasolina SIN BUGS:
  - El combustible se guarda por vehiculo (0.0 a 100.0) y persiste en MySQL.
  - El consumo depende de la velocidad (a tope ~15 min, en ralentí casi nada).
  - Sin gasolina: el motor se apaga (SetVehicleParams) y no puede arrancar
    hasta repostar en una gasolinera.
  - Clamp estricto: el nivel nunca baja de 0 ni sube de 100.
=============================================================================*/

#if defined _includes_fuel
    #endinput
#endif
#define _includes_fuel

#define GAS_PRICE 25000


// ---------------------------------------------------------------------------
//  CONSUMO (cada 1000 ms)
// ---------------------------------------------------------------------------
public FuelTick()
{
    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        if (!g_Connected[i] || !g_LoggedIn[i]) continue;
        if (GetPlayerState(i, PLAYER_STATE_DRIVER) == 0) continue;

        new veh = GetVehicleId(i);
        if (veh < 0 || veh >= VEH_POOL) continue;
        if (g_VehModel[veh] <= 0) continue;

        if (g_VehFuel[veh] <= 0.0)
        {
            // sin combustible: motor apagado
            SetVehicleParams(veh, 0);
            if (!g_FuelWarned[veh])
            {
                g_FuelWarned[veh] = 1;
                GameTextDrawForPlayer(i, "~n~h~h~n~n~h~h~n~n{FF6666}SIN GASOLINA~n{FFFFFF}Busca una gasolinera y usa /gasolina", 5000, COLOR_BLACK, COLOR_YELLOW);
            }
            continue;
        }

        g_FuelWarned[veh] = 0;

        // consumo: base (ralenti) + proporcional a la velocidad
        new Float:spd = GetPlayerSpeed(i);
        new Float:drain = 0.015;
        if (spd > 0.5)
            drain += (spd / 45.0) * 0.10;

        g_VehFuel[veh] -= drain;
        if (g_VehFuel[veh] <= 0.0)
        {
            g_VehFuel[veh] = 0.0;
            SetVehicleParams(veh, 0);
        }
    }

    // guardado periodico del combustible (1 vez cada 60 ticks)
    g_FuelSaveCounter++;
    if (g_FuelSaveCounter >= 60)
    {
        g_FuelSaveCounter = 0;
        for (new veh = 0; veh < VEH_POOL; veh++)
        {
            if (g_VehModel[veh] > 0 && g_VehDBId[veh] > 0)
            {
                new q[96];
                format(q, sizeof(q), "UPDATE vehicles SET fuel = %d WHERE id = %d", floatround(g_VehFuel[veh]), g_VehDBId[veh]);
                new Cache:c = mysql_query(MYSQL_DEFAULT_HANDLE, q);
                if (c != MYSQL_INVALID_CACHE) cache_delete(c);
            }
        }
    }
}

// ---------------------------------------------------------------------------
//  REPOSTAR
// ---------------------------------------------------------------------------
command:gasolina(playerid, params[])
{
    if (!IsLoggedIn(playerid)) return 1;
    new veh = GetVehicleId(playerid);
    if (veh == -1)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Tienes que estar en un vehiculo para repostar.");
        return 1;
    }
    if (veh < 0 || veh >= VEH_POOL || g_VehModel[veh] <= 0)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Este vehiculo no gestiona combustible.");
        return 1;
    }

    // ¿cerca de una gasolinera?
    new near = false;
    for (new g = 0; g < sizeof(g_GasStations); g++)
    {
        if (PlayerNearPoint(playerid, g_GasStations[g][gx], g_GasStations[g][gy], g_GasStations[g][gz], 20.0))
        {
            near = true;
            break;
        }
    }
    if (!near)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] Tienes que estar en una gasolinera (busca el icono en el mapa).");
        return 1;
    }

    new fuel = floatround(g_VehFuel[veh]);
    new s[48], cap[160];
    FormatMoney(GAS_PRICE, s, sizeof(s));
    format(cap, sizeof(cap), "{7DF9FF}GASOLINERA ALTA PREVIA\n\nCombustible actual: {FFFFFF}%d%%\nPrecio deposito completo: {00CC00}%s\n\nElegir deposito:", fuel, s);
    ShowDialog(playerid, DLG_GASOLINA, DIALOG_STYLE_LIST, cap, "Deposito completo (100%%)");
    return 1;
}

public HandleGasoline(playerid, bool:confirm)
{
    if (!confirm) return;
    new veh = GetVehicleId(playerid);
    if (veh < 0 || veh >= VEH_POOL) return;
    if (g_VehModel[veh] <= 0) return;
    if (g_VehFuel[veh] >= 100.0)
    {
        SendClientMessage(playerid, COLOR_YELLOW, "[AP] El deposito ya esta lleno.");
        return;
    }
    if (g_Money[playerid] < GAS_PRICE)
    {
        SendClientMessage(playerid, COLOR_RED, "[AP] No tienes dinero suficiente para la gasolina.");
        return;
    }
    TakeMoney(playerid, GAS_PRICE, "Gasolina");
    g_VehFuel[veh] = 100.0;
    g_FuelWarned[veh] = 0;
    SetVehicleParams(veh, 1);
    SendClientMessage(playerid, COLOR_GREEN, "[AP] Depósito lleno. ¡Buen viaje!");
    return;
}

