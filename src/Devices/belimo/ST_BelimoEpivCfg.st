// Konfiguration 2-Weg-EPIV EP..R+MOD / EP..F+MOD (Firmware 3.x, Vorgabe = Werkseinstellung).
TYPE ST_BelimoEpivCfg :
STRUCT
    rMax            : REAL := 100.0;        // Reg. 107 Max in %, Sollwert wirkt auf 0..Max
    eSensorType     : E_BelimoSensorType := E_BelimoSensorType.NONE;      // Reg. 108 (NONE, ACTIVE, SWITCH)
    eBusFailPos     : E_BelimoBusFailPos := E_BelimoBusFailPos.NONE;      // Reg. 109
    uiWatchdog      : UINT := 0;            // Reg. 110 Bus-Watchdog in s (0..3600, 0 = aus)
    xWriteFlowCfg   : BOOL := FALSE;        // TRUE: Reg. 117/118 mitschreiben
    uiControlMode   : UINT := 0;            // Reg. 117 Regelart, Werte laut Belimo-Doku 2-Weg-EPIV
    uiFlowUnit      : UINT := 0;            // Reg. 118 Einheit Durchfluss, Werte laut Belimo-Doku 2-Weg-EPIV
    eSetpointSource : E_BelimoSetpointSource := E_BelimoSetpointSource.BUS; // Reg. 119
    xFailSafe       : BOOL := FALSE;        // TRUE nur bei EP..F+MOD: Reg. 190/191 mitschreiben
    uiFsBridging    : UINT := 0;            // Reg. 190 Ueberbrueckungszeit in s
    rFsPosition     : REAL := 0.0;          // Reg. 191 Fail-Safe-Stellung in %
END_STRUCT
END_TYPE
