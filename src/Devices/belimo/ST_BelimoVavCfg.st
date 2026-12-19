// Konfiguration VAV-Compact ..MV-D3-MOD / ..HV24A-MOD (Vorgabe = Werkseinstellung laut Belimo-Doku).
TYPE ST_BelimoVavCfg :
STRUCT
    rVmin           : REAL := 0.0;          // Reg. 106 Vmin in % von Vnom, <= Vmax
    rVmax           : REAL := 100.0;        // Reg. 107 Vmax in % von Vnom, >= Vmin und > 20 %
    eSensorType     : E_BelimoSensorType := E_BelimoSensorType.NONE;      // Reg. 108 (nur NONE, ACTIVE, SWITCH)
    eBusFailPos     : E_BelimoBusFailPos := E_BelimoBusFailPos.NONE;      // Reg. 109
    uiWatchdog      : UINT := 0;            // Reg. 110 Bus-Watchdog in s (0..3600, 0 = aus)
    eControlMode    : E_BelimoControlMode := E_BelimoControlMode.POSITION; // Reg. 117
    eFlowUnit       : E_BelimoFlowUnit := E_BelimoFlowUnit.M3_H;          // Reg. 118
    eSetpointSource : E_BelimoSetpointSource := E_BelimoSetpointSource.BUS; // Reg. 119
END_STRUCT
END_TYPE
