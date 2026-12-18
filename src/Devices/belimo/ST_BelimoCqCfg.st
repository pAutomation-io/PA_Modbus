// Konfiguration Zonenventil-Antrieb CQ24A-BAC / CV24A-BAC (Vorgabe = Werkseinstellung)
TYPE ST_BelimoCqCfg :
STRUCT
    rMax        : REAL := 100.0;    // Reg. 107 Max in % (30..100), Sollwert wirkt auf 0..Max
    rBusFailPos : REAL := 0.0;      // Reg. 109 Stellung bei Busausfall in %
    uiWatchdog  : UINT := 0;        // Reg. 110 Bus-Watchdog in s (0..3600, 0 = aus)
END_STRUCT
END_TYPE
