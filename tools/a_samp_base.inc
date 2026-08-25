/*=============================================================================
 SOLAMENTE PARA COMPILACION LOCAL (no se usa en el servidor real).
 Replica los natives/forward/constants del SA-MP 0.3.7 que usa este
 gamemode, para poder validar la sintaxis con el compilador PAWN.
=============================================================================*/

#if defined _samp_base_included
    #endinput
#endif
#define _samp_base_included

// includes del propio compilador PAWN (builtins de string/float/time)
#include <core>
#include <string>
#include <float>
#include <time>

// builtins que el compilador SA-MP provee automaticamente
native format(dest[], len, const s[], {Float,_}:...);
native print(const string[]);
native printf(const s[], {Float,_}:...);
native copy(dest[], const src[]);
native GetTickCount();
native time();
// alias: el fork llama strfloat/floatsqroot; SA-MP usa floatstr/floatsqrt
native Float:floatstr(const string[]) = strfloat;
native Float:floatsqrt(Float:value) = floatsqroot;
native Float:Float(value) = float;

// --- types ---
enum PlayerInfo {}
enum Text {}
enum Timer {}
enum Font {}
enum PickupID {}
enum Query {}

// --- constants ---
#define INVALID_PLAYER_ID -1

#define PLAYER_STATE_ONFOOT     0
#define PLAYER_STATE_DRIVER     1
#define PLAYER_STATE_PASSENGER  2

#define DIALOG_STYLE_MSGBOX     0
#define DIALOG_STYLE_INFO       1
#define DIALOG_STYLE_INPUT      2
#define DIALOG_STYLE_LIST       3
#define DIALOG_STYLE_DBOX       4
#define DIALOG_STYLE_SLIDER     5
#define DIALOG_STYLE_YESNO      6

// --- player natives ---
native GetPlayerName(player, name[], len);
native bool:IsPlayerConnected(player);
native GetPlayerIp(player, ip[], len);
native CountPlayers();
native GetPlayerPoolSize();
native GetPlayerPos(player, &Float:x, &Float:y, &Float:z);
native SetPlayerPos(player, Float:x, Float:y, Float:z);
native Float:GetPlayerFacingAngle(player);
native SetPlayerFacingAngle(player, Float:angle);
native GetPlayerInterior(player);
native SetPlayerInterior(player, interior);
native Float:GetPlayerHealth(player);
native SetPlayerHealth(player, Float:health);
native Float:GetPlayerArmour(player);
native SetPlayerArmour(player, Float:armour);
native SetPlayerSkin(player, skin);
native GetPlayerMoney(player);
native SetPlayerMoney(player, money);
native bool:GivePlayerMoney(player, amount);
native GetPlayerState(player, pstate);
native bool:IsPlayerInAnyVehicle(player);
native bool:IsPlayerInVehicle(player, vehicleid);
native PutPlayerInVehicle(player, vehicleid, seat);
native RemovePlayerFromVehicle(player);
native GetVehicleId(player);
native Float:GetPlayerSpeed(player);
native GetPlayerVirtualWorld(player);
native SetPlayerVirtualWorld(player, vworld);
native TogglePlayerControllable(player, bool:toggle);
native SetPlayerGravity(player, Float:gravity);
native SetPlayerScore(player, score);
native GetPlayerScore(player);
native Kick(player);
native Ban(player);
native SetPlayerNameTagColor(player, color);
native SetPlayerShopName(player, const shopname[]);
native SetCameraParams(player, Float:distance, Float:zoom, Float:angle_of_attack, Float:angle_of_banking, Float:angle_of_yaw);
native SetCameraPos(player, Float:camX, Float:camY, Float:camZ, Float:roll, Float:pitch, Float:yaw);
native SetCameraLookAt(player, Float:camX, Float:camY, Float:camZ, Float:roll, Float:pitch, Float:yaw);
native GivePlayerWeapon(player, weaponid, ammo);
native RemovePlayerWeapon(player, weaponid);
native bool:GetPlayerWeaponData(player, weaponid, &ammo);
native GivePlayerInventoryItem(player, invitem);
native GetPlayerInventoryItem(player, invitem);
native bool:RemovePlayerInventoryItem(player, invitem);
native SendClientMessage(player, color, const str[]);
native SendClientMessageToAll(color, const str[]);
native GameTextDrawForPlayer(player, const str[], duration, color1, color2);
native ShowDialog(player, dialogid, style, const caption[], const info[]);
native ShowPlayerMarkers(player, showtype);
native SetPlayerCheckpoint(player, Float:x, Float:y, Float:z, Float:size);
native SetPlayerCheckpointSize(player, Float:size);
native ClearPlayerCheckpoint(player);
native bool:IsPlayerInCheckpoint(player);
native TogglePlayerControllable2(player, bool:toggle) = TogglePlayerControllable;
native ApplyAnimation(player, const animlib[], const animname[], Float:time, bool:loop, bool:lockx, bool:locky, bool:lockz, bool:freeze, Float:delta, bool:sync);
native ClearAnimations(player);
native DisjointAnim(player, const animlib1[], const animname1[], const animlib2[], const animname2[], Float:delta);
native bool:SetPlayerTime(player, hour, minute);
native GetPlayerTime(player, &hour, &minute);
native SetPlayerWeather(player, weather);
native TogglePlayerSpectating(player, bool:toggle);
native PlayerSpectatePlayer(player, target);
native PlayerSpectateVehicle(player, vehicleid);

// --- vehicle natives ---
native CreateVehicle(modelid, Float:x, Float:y, Float:z, Float:rotation, color1, color2, respawn_delay);
native AddStaticVehicle(modelid, Float:x, Float:y, Float:z, Float:rotation, color1, color2);
native DestroyVehicle(vehicleid);
native bool:IsVehicleStreamed(vehicleid);
native Float:GetVehicleHealth(vehicleid);
native SetVehicleHealth(vehicleid, Float:health);
native SetVehiclePosition(vehicleid, Float:x, Float:y, Float:z, Float:rotation);
native GetVehiclePos(vehicleid, &Float:x, &Float:y, &Float:z);
native Float:GetVehicleZAngle(vehicleid);
native SetVehicleZAngle(vehicleid, Float:z);
native GetVehicleModel(vehicleid);
native GetVehicleColor(vehicleid, &color1, &color2);
native SetVehicleColor(vehicleid, color1, color2);
native SetVehicleNameTag(vehicleid, const name[]);
native SetVehicleInterior(vehicleid, interior);
native GetVehicleInterior(vehicleid);
native SetVehicleParams(vehicleid, params);
native SetVehicleParamsCarDoors(vehicleid, params);
native SetVehicleParamsCarWindows(vehicleid, params);
native SetVehicleParamsCarObject(vehicleid, objectid);
native AddVehicleComponent(vehicleid, componentid);
native RemoveVehicleComponent(vehicleid, componentid);
native GetVehicleComponent(vehicleid, componentid);
native SetVehicleVirtualWorld(vehicleid, vworld);
native bool:IsVehicleInVirtualWorld(vehicleid, vworld);
native GetVehicleVirtualWorld(vehicleid);
native LinkVehicleToInterior(vehicleid, interior);
native UnlinkVehicleFromInterior(vehicleid);
native SetVehicleSpawn(modelid, Float:x, Float:y, Float:z, Float:rotation, color1, color2, respawn_delay, response_time);

// --- markers ---
native ShowPlayMarker(player, Float:x, Float:y, Float:z, color, icon, model, Float:size, virtualworld);
native HidePlayMarkerForPlayer(player);
native ShowGameMapToPlayer(player, bool:show);

// --- textdraw ---
native Text:TextDrawCreate(Float:x, Float:y, const str[]);
native TextDrawDestroy(Text:text);
native TextDrawShowForPlayer(player, Text:textdraw);
native TextDrawHideForPlayer(player, Text:textdraw);
native TextDrawSetText(player, Text:textdraw, const str[]);
native TextDrawSetString(Text:textdraw, const str2[]);
native TextDrawFont(Text:textdraw, Font:font);
native TextDrawSize(Text:textdraw, Float:x, Float:y);
native TextDrawColor(Text:textdraw, color);
native TextDrawBackgroundColor(Text:textdraw, color);
native TextDrawAlignment(Text:textdraw, alignment);
native TextDrawLetterSpace(Text:text, letterspacing);
native TextDrawSetShadow(Text:textdraw, shadow);
native TextDrawSetOutline(Text:textdraw, outline);
native TextDrawWordWrap(Text:textdraw, Float:wrapx, Float:wrapy);

// --- world ---
native SetGameModeText(const gamemodetext[]);
native SetWeather(weather);
native GetWeather();
native SetTime(hour, minute);
native GetTime(&hour, &minute);
native CreateExplosion(Float:x, Float:y, Float:z, type);
native CreatePickup(modelid, type, Float:x, Float:y, Float:z, virtualworld = -1, visible_to_player = -1, invisible_to_player);
native DestroyPickup(pickup);
native SendDeathMessage(killerid, victimid, weapon, bodypart);
native PlayAnimation(player, const anim_lib[], const anim_name[], time, bool:freeze, bool:loop, bool:force, bool:invisible, Float:delta, bool:anim_sync);
native SetTimer(const TimerName[], interval, repeating);
native SetTimerEx(const TimerName[], interval, repeating, const format[], {Float,_}:...);
native KillTimer(Timer:timerid);
native bool:IsTimer(Timer:timerid);
native ConnectPlugin(const name[], const args[] = "");
native CallLocalFunction(const funcname[], const format[], {Float,_}:...);
native GetConsoleTag(tag[], len);
native SetConsoleTag(const tag[]);
native GetServerVar(varname[], dest[], len);
native GetServerTickCount();
native bool:IsPlayerAdmin(player);
native GetPlayerAdminLevel(player);
native SendRconCommand(const command[]);
native AddChatLog(const name[]);
native bool:SetChatLog(const name[]);
native SetStreamDensityDistance(Float:distance);

