/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/vehicles/speedometer.pwn
 Velocimetro + indicador de gasolina en TextDraw (se actualiza a 4 fps).
=============================================================================*/

#if defined _includes_speedometer
    #endinput
#endif
#define _includes_speedometer

// ---------------------------------------------------------------------------
public CreateSpeedometer(playerid)
{
    DestroySpeedometer(playerid);

    g_TDSpeed[playerid] = TextDrawCreate(0.60, 0.12, "0");
    TextDrawFont(g_TDSpeed[playerid], 1);
    TextDrawSize(g_TDSpeed[playerid], 2.00, 1.80);
    TextDrawColor(g_TDSpeed[playerid], 0xFF00FF66);
    TextDrawBackgroundColor(g_TDSpeed[playerid], 0x55000000);
    TextDrawAlignment(g_TDSpeed[playerid], 2);
    TextDrawSetShadow(g_TDSpeed[playerid], 2);

    g_TDFuel[playerid] = TextDrawCreate(0.60, 0.20, "km/h  |  FUEL 100%");
    TextDrawFont(g_TDFuel[playerid], 2);
    TextDrawSize(g_TDFuel[playerid], 1.60, 0.42);
    TextDrawColor(g_TDFuel[playerid], 0xFFDDDDDD);
    TextDrawBackgroundColor(g_TDFuel[playerid], 0x55000000);
    TextDrawAlignment(g_TDFuel[playerid], 2);
    TextDrawSetShadow(g_TDFuel[playerid], 1);
}

public DestroySpeedometer(playerid)
{
    if (g_TDSpeed[playerid] != Text:0) TextDrawDestroy(g_TDSpeed[playerid]);
    if (g_TDFuel[playerid] != Text:0) TextDrawDestroy(g_TDFuel[playerid]);
    g_TDSpeed[playerid] = Text:0;
    g_TDFuel[playerid] = Text:0;
}

// ---------------------------------------------------------------------------
//  ACTUALIZACION PERIODICA (cada 250 ms)
// ---------------------------------------------------------------------------
public SpeedoTick()
{
    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        if (!g_Connected[i] || !g_LoggedIn[i]) continue;
        if (g_TDSpeed[i] == Text:0) continue;

        new pstate = GetPlayerState(i, PLAYER_STATE_DRIVER);
        if (pstate == 0)
        {
            TextDrawHideForPlayer(i, g_TDSpeed[i]);
            TextDrawHideForPlayer(i, g_TDFuel[i]);
            continue;
        }

        new veh = GetVehicleId(i);
        if (veh < 0 || veh >= VEH_POOL || g_VehModel[veh] <= 0)
        {
            TextDrawHideForPlayer(i, g_TDSpeed[i]);
            TextDrawHideForPlayer(i, g_TDFuel[i]);
            continue;
        }

        TextDrawShowForPlayer(i, g_TDSpeed[i]);
        TextDrawShowForPlayer(i, g_TDFuel[i]);

        new Float:spd = GetPlayerSpeed(i);
        new kmh = floatround(spd * 3.6);

        // color segun velocidad
        new col;
        if (kmh < 40) col = 0xFF00FF66;
        else if (kmh < 90) col = 0xFFFFFF00;
        else col = 0xFFFF3333;

        new s[16];
        format(s, sizeof(s), "%d", kmh);
        TextDrawSetString(g_TDSpeed[i], s);
        TextDrawColor(g_TDSpeed[i], col);

        new fuel = floatround(g_VehFuel[veh]);
        if (fuel < 0) fuel = 0;
        if (fuel > 100) fuel = 100;
        new fs[96];
        format(fs, sizeof(fs), "km/h  |  FUEL %d%%", fuel);
        TextDrawSetString(g_TDFuel[i], fs);
    }
}

