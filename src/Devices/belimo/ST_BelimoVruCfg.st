// Konfiguration VAV-Universal VRU-D3-BAC / VRU-M1-BAC / VRU-M1R-BAC (Vorgabe = Werkseinstellung).
// Regelart (117), Anwendung (125) und Nennwerte stellt der Klappenhersteller ein, sie sind nur lesbar.
TYPE ST_BelimoVruCfg :
STRUCT
    rMin            : REAL := 0.0;          // Reg. 106 Min in %
    rMax            : REAL := 100.0;        // Reg. 107 Max in % (20..100)
    uiSensor1Type   : UINT := 0;            // Reg. 108: 0 keiner, 1 aktiv, 2 passiv, 4 Schalter
    rBusFailPos     : REAL := 0.0;          // Reg. 109 Stellung bei Busausfall in %
    uiWatchdog      : UINT := 0;            // Reg. 110 Bus-Watchdog in s (0..3600, 0 = aus)
    eFlowUnit       : E_BelimoFlowUnit := E_BelimoFlowUnit.M3_H;           // Reg. 118 (M3_H, L_S, CFM)
    eSetpointSource : E_BelimoSetpointSource := E_BelimoSetpointSource.BUS; // Reg. 119
    xWriteOpMode    : BOOL := FALSE;        // TRUE nur bei VRU-M1R-BAC: Reg. 120 mitschreiben
    uiOpMode        : UINT := 1;            // Reg. 120: 0 Unterdruck, 1 Ueberdruck
    uiAltitude      : UINT := 0;            // Reg. 126 Aufstellhoehe in m ue. NN (0..3000)
    uiPressureUnit  : UINT := 0;            // Reg. 146: 0 Pa, 2 inH2O
END_STRUCT
END_TYPE
