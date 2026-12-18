// Konfiguration Drosselklappenantrieb PR..A-BAC-.. (Vorgabe = Werkseinstellung laut Belimo-Doku).
TYPE ST_BelimoPRCfg :
STRUCT
    rMax            : REAL := 100.0;        // Reg. 107 Max in %, Sollwert wirkt auf 0..Max
    eSensorType1    : E_BelimoSensorType := E_BelimoSensorType.NONE;      // Reg. 108
    eSensorType2    : E_BelimoSensorType := E_BelimoSensorType.NONE;      // Reg. 115
    eBusFailPos     : E_BelimoBusFailPos := E_BelimoBusFailPos.NONE;      // Reg. 109
    uiWatchdog      : UINT := 0;            // Reg. 110 Bus-Watchdog in s (0..3600, 0 = aus)
    eSetpointSource : E_BelimoSetpointSource := E_BelimoSetpointSource.BUS; // Reg. 119
    xFailSafe       : BOOL := FALSE;        // TRUE nur bei elektronischen Fail-Safe-Antrieben: Reg. 190/191 mitschreiben
    uiFsBridging    : UINT := 0;            // Reg. 190 Ueberbrueckungszeit in s (0..10)
    rFsPosition     : REAL := 0.0;          // Reg. 191 Fail-Safe-Stellung in %
END_STRUCT
END_TYPE
