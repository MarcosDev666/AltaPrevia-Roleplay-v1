/*=============================================================================
 ALTA PREVIA RP - v1.0.0
 -----------------------------------------------------------------------------
 modulos/core/defines.pwn
 Definiciones globales, configuracion y limites del servidor.
=============================================================================*/

#if defined _includes_defines
    #endinput
#endif
#define _includes_defines

// ---------------------------------------------------------------------------
//  DATOS DEL SERVIDOR (EDITA AQUI)
// ---------------------------------------------------------------------------
#define SERVER_NAME      "Alta Previa RP"
#define SERVER_TAG       "{7DF9FF}[{FFFFFF}AP{7DF9FF}]{FFFFFF} "
#define SERVER_VERSION   "1.0.0"
#define DISCORD_INVITE   "https://discord.gg/altaprevia"
#define WEB_SITE         "https://altaprevia-rp.com"

//  Base de datos MySQL  (usa mysql.ini si prefieres)
#define DB_USE_INI_FILE  1
#define DB_HOST          "127.0.0.1"
#define DB_USER          "root"
#define DB_PASS          "root"
#define DB_NAME          "altaprevia_rp"

// ---------------------------------------------------------------------------
//  LIMITES
// ---------------------------------------------------------------------------
#define MAX_PLAYERS      1000
#define MAX_VEHICLES     1500   // maximo de vehiculos que gestionamos
#define VEH_POOL         3000  // limite de vehiculos del motor (tamanio de los arrays)
#define MAX_FACTIONS     16
#define MAX_GANGS        32
#define MAX_INTERIORS    8
#define MAX_POI          24
#define MAX_DEALERS      3
#define MAX_DEALER_CARS  12
#define MAX_PARKSLOTS    6
#define MAX_GASSTATIONS  6
#define MAX_FISHPOTS     6
#define MAX_FARMSPOTS    6
#define MAX_DUMPSTERS    8
#define MAX_FIRESPOTS    6
#define MAX_PATROLPTS    8
#define MAX_DELIVERYPTS  8
#define MAX_BLACKITEMS   16
#define MAX_LOGS         64

// ---------------------------------------------------------------------------
//  TRABAJOS (jobs)
// ---------------------------------------------------------------------------
#define JOB_CIVIL       0
#define JOB_POLICIA     1
#define JOB_EMS         2
#define JOB_MECANICO    3
#define JOB_REMOLQUE    4
#define JOB_BOMBERO     5
#define JOB_TAXI        6
#define JOB_CAMIONERO   7
#define JOB_PESCADOR    8
#define JOB_GRANJERO    9
#define JOB_BASURERO    10
#define JOB_COUNT       11

// ---------------------------------------------------------------------------
//  NIVELES DE ADMINISTRADOR
// ---------------------------------------------------------------------------
#define ADMIN_NONE      0
#define ADMIN_HELPER    1
#define ADMIN_MODERADOR 2
#define ADMIN_ADMIN     3
#define ADMIN_SUPER     4
#define ADMIN_FUNDADOR  5

#define START_MONEY     50000

// ---------------------------------------------------------------------------
//  COLORES
// ---------------------------------------------------------------------------
#define COLOR_WHITE     0xFFFFFFFF
#define COLOR_BLACK     0xFF000000
#define COLOR_RED       0xFFCC0000
#define COLOR_GREEN     0xFF00CC00
#define COLOR_BLUE      0xFF0066FF
#define COLOR_YELLOW    0xFFFFCC00
#define COLOR_ORANGE    0xFFFF8800
#define COLOR_PURPLE    0xFFAA00FF
#define COLOR_GRAY      0xFF999999
#define COLOR_AP        0xFF7DF9FF   // color de marca del servidor

// ---------------------------------------------------------------------------
//  IDs DE DIALOGO (unicos en todo el servidor)
// ---------------------------------------------------------------------------
#define DLG_LOGIN               100
#define DLG_LOGIN_PASS          101
#define DLG_REG_GENDER          102
#define DLG_REG_SKIN            103
#define DLG_REG_PASS            104
#define DLG_REG_REF             105
#define DLG_MENU                200
#define DLG_BANCO               201
#define DLG_BANCO_DEP           202
#define DLG_BANCO_RET           203
#define DLG_TRABAJOS            300
#define DLG_TRABAJO_INFO        301
#define DLG_TRABAJO_CONFIRM     302
#define DLG_GASOLINA            400
#define DLG_CONCESIONARIO       500
#define DLG_CON_CARS            501
#define DLG_CON_CONFIRM         502
#define DLG_GARAJE              503
#define DLG_GARAJE_SACAR        504
#define DLG_VENDER_VEH          505
#define DLG_MERCADO             600
#define DLG_MERCADO_ARMA        601
#define DLG_MERCADO_VENDER      602
#define DLG_MERCADO_CONFIRM     603
#define DLG_BANDA               700
#define DLG_BANDA_NOMBRE        701
#define DLG_DISCORD             800
#define DLG_DISCORD_ID          801
#define DLG_POLICIA             900
#define DLG_EMS                 901
#define DLG_BOMBERO             902
#define DLG_TAXI                903
#define DLG_CAMIONERO           904
#define DLG_PESCADOR            905
#define DLG_GRANJERO            906
#define DLG_BASURERO            907
#define DLG_MECANICO            908
#define DLG_REMOLQUE            909
#define DLG_AYUDA               950
#define DLG_ADMIN_HELP          951
#define DLG_FACTION_LIST        960

// ---------------------------------------------------------------------------
//  ESTADOS INTERNOS DE JUEGO
// ---------------------------------------------------------------------------
#define STATE_NONE      0
#define STATE_FISHING   1
#define STATE_FARMING   2
#define STATE_TAXI      3
#define STATE_DELIVERY  4
#define STATE_FIRING    5
#define STATE_GARBAGE   6

//  Tipos de POI (puntos de interes / mapeo)
#define POI_HOSPITAL    0
#define POI_POLICE      1
#define POI_BANK        2
#define POI_FIRE        3
#define POI_DEALER1     4
#define POI_DEALER2     5
#define POI_DEALER3     6
#define POI_MARKET      7
#define POI_GAS         8
#define POI_FISH        9
#define POI_FARM        10
#define POI_TAXI        11
#define POI_WAREHOUSE   12
#define POI_MECANICO    13
#define POI_REMOLQUE    14
#define POI_BASURERO    15

//  Interior IDs
#define INT_HOSPITAL    2
#define INT_POLICE      3
#define INT_BANK        4
#define INT_FIRE        5

