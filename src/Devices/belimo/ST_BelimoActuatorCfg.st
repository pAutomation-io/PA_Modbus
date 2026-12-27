// Konfiguration Luft-/Wasserantrieb ..24A-MOD (Vorgabe = Werkseinstellung laut Belimo-Doku).
// Alle Register liegen im nichtfluechtigen Speicher, geschrieben wird nur mit Flanke xWriteConfig.
TYPE ST_BelimoActuatorCfg :
STRUCT
    rMin            : REAL := 0.0;          // Reg. 106 Min in %, muss <= Max - 20 % sein
    rMax            : REAL := 100.0;        // Reg. 107 Max in %, muss >= Min + 20 % sein
    eSensorType     : E_BelimoSensorType := E_BelimoSensorType.NONE;      // Reg. 108
    eBusFailPos     : E_BelimoBusFailPos := E_BelimoBusFailPos.NONE;      // Reg. 109
    uiWatchdog      : UINT := 0;            // Reg. 110 Bus-Watchdog in s (0..3600, 0 = aus)
    eSetpointSource : E_BelimoSetpointSource := E_BelimoSetpointSource.BUS; // Reg. 119
    xFailSafe       : BOOL := FALSE;        // TRUE nur bei elektronischen Fail-Safe-Antrieben (..F24A): Reg. 190/191 mitschreiben
    uiFsBridging    : UINT := 0;            // Reg. 190 Ueberbrueckungszeit bei Netzausfall in s (0..10)
    rFsPosition     : REAL := 0.0;          // Reg. 191 Fail-Safe-Stellung in % (Drehknopf auf "Tool")
END_STRUCT
END_TYPE
