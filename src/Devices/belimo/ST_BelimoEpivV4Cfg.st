// Konfiguration 2-Weg-EPIV EP..R2+BAC / EP..R2+KBAC, Firmware 4.x.
// Werkseinstellung laut Doku: Sollwertquelle analog. Vorgabe hier BUS, weil der Baustein ueber
// Modbus ansteuert. Uebrige Vorgaben = Werkseinstellung.
TYPE ST_BelimoEpivV4Cfg :
STRUCT
    rVmin           : REAL := 0.0;          // Reg. 106 V'min in % von V'nom
    rVmax           : REAL := 100.0;        // Reg. 107 V'max in % (25..100)
    eBusFail        : E_BelimoValveBusFail := E_BelimoValveBusFail.NONE;   // Reg. 109
    uiWatchdog      : UINT := 120;          // Reg. 110 Bus-Watchdog in s (5..3600)
    eControlMode    : E_BelimoControlMode := E_BelimoControlMode.FLOW;    // Reg. 117 (POSITION, FLOW)
    eSetpointSource : E_BelimoSetpointSource := E_BelimoSetpointSource.BUS; // Reg. 119
    uiSensor1Type   : UINT := 0;            // Reg. 121: 0 keiner, 1 aktiv (mV), 4 Schalter
    eFlowUnit       : E_BelimoFlowUnit := E_BelimoFlowUnit.L_H;            // Reg. 148
    eVolumeUnit     : E_BelimoVolumeUnit := E_BelimoVolumeUnit.M3;         // Reg. 150
END_STRUCT
END_TYPE
