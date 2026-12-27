// Konfiguration 6-Weg-EPIV EP..R-R6+BAC.
// Werkseinstellung laut Doku: Sollwertquelle analog. Vorgabe hier BUS, weil der Baustein ueber
// Modbus ansteuert. Uebrige Vorgaben = Werkseinstellung.
TYPE ST_BelimoEpiv6WayCfg :
STRUCT
    rVmaxSeq1       : REAL := 100.0;        // Reg. 106 Vmax Sequenz 1 in % (5..100)
    rVmaxSeq2       : REAL := 100.0;        // Reg. 107 Vmax Sequenz 2 in % (5..100)
    eControlMode    : E_BelimoControlMode := E_BelimoControlMode.FLOW;    // Reg. 117 (POSITION, FLOW)
    eFlowUnit       : E_BelimoFlowUnit := E_BelimoFlowUnit.L_H;            // Reg. 118
    eSetpointSource : E_BelimoSetpointSource := E_BelimoSetpointSource.BUS; // Reg. 119
END_STRUCT
END_TYPE
