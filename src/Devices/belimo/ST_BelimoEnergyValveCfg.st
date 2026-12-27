// Konfiguration Belimo Energy Valve, Firmware 4.2.
// Werkseinstellung laut Doku: Sollwertquelle analog. Vorgabe hier BUS, weil der Baustein ueber
// Modbus ansteuert. Uebrige Vorgaben = Werkseinstellung.
TYPE ST_BelimoEnergyValveCfg :
STRUCT
    rVmin           : REAL := 0.0;          // Reg. 106 V'min in % von V'nom
    rVmax           : REAL := 100.0;        // Reg. 107 V'max in % (25..100)
    eBusFail        : E_BelimoValveBusFail := E_BelimoValveBusFail.NONE;   // Reg. 109 (STOP nicht zulaessig)
    uiWatchdog      : UINT := 120;          // Reg. 110 Bus-Watchdog in s (5..3600)
    eControlMode    : E_BelimoControlMode := E_BelimoControlMode.FLOW;    // Reg. 117, Aenderung loest Reset aus
    eSetpointSource : E_BelimoSetpointSource := E_BelimoSetpointSource.BUS; // Reg. 119
    uiSensor1Type   : UINT := 0;            // Reg. 121: 0 keiner, 1 aktiv, 3 passiv, 4 Schalter
    uiSensor1Passive: UINT := 0;            // Reg. 122: 0 keiner, 1 Pt1000, 2 Ni1000, 7 NTC10k2, 8 NTC10k3
    eFlowUnit       : E_BelimoFlowUnit := E_BelimoFlowUnit.L_H;            // Reg. 148
    uiPowerUnit     : UINT := 1;            // Reg. 149: 0 W, 1 kW, 2 MW, 3 BTU/h, 4 kBTU/h, 5 ton
    eVolumeUnit     : E_BelimoVolumeUnit := E_BelimoVolumeUnit.M3;         // Reg. 150
    uiEnergyUnit    : UINT := 5;            // Reg. 151: 0 J ... 4 Wh, 5 kWh, 6 MWh, 7 BTU, 8 kBTU, 9 ton
    uiPressureUnit  : UINT := 1;            // Reg. 152: 0 Pa, 1 bar, 2 psi, 3 mbar, 4 kPa
    rPmax           : REAL := 100.0;        // Reg. 166 P'max in % (0,5..100)
    uiDeltaTLimit   : UINT := 0;            // Reg. 180: 0 aus, 1 dT-Manager, 2 dT-Manager mit Skalierung
END_STRUCT
END_TYPE
