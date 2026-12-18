// Belimo Drosselklappenantriebe PR..A-BAC-.. (z. B. PRCA-BAC-S2-T) im Modbus-RTU-Betrieb.
// Grundlage: Belimo Modbus Interface Description "PR actuator", V3.08.
// Unterschiede zu den Luft-/Wasserantrieben: kein Min (Sollwert 0..Max), keine Adaption,
// zweiter Sensoreingang (Register 10, Typ Register 115).
FUNCTION_BLOCK FB_BelimoPR EXTENDS FB_BelimoActuatorBase
VAR_INPUT
    stConfig : ST_BelimoPRCfg;            // schreiben mit Flanke xWriteConfig
END_VAR
VAR_OUTPUT
    rSensor1       : REAL;                // Sensor 1 skaliert nach Fuehlertyp
    rSensor2       : REAL;                // Sensor 2 skaliert nach Fuehlertyp
    wSensor2Raw    : WORD;                // Rohwert Register 10
    stConfigActual : ST_BelimoPRCfg;
END_VAR
VAR
    uiFsReg : UINT;
END_VAR
eTypeA := E_BelimoActuatorType.AIR_WATER;
eTypeB := E_BelimoActuatorType.AIR_WATER;
CfgSet(1, 107, PctToReg(stConfig.rMax));
CfgSet(2, 108, INT_TO_UINT(stConfig.eSensorType1));
CfgSet(3, 115, INT_TO_UINT(stConfig.eSensorType2));
CfgSet(4, 109, INT_TO_UINT(stConfig.eBusFailPos));
CfgSet(5, 110, MIN(stConfig.uiWatchdog, 3600));
CfgSet(6, 119, INT_TO_UINT(stConfig.eSetpointSource));
uiFsReg := SEL(stConfig.xFailSafe, 0, 190);
CfgSet(7, uiFsReg, MIN(stConfig.uiFsBridging, 10));
uiFsReg := SEL(stConfig.xFailSafe, 0, 191);
CfgSet(8, uiFsReg, PctToReg(stConfig.rFsPosition));
SUPER^();

stConfigActual.rMax            := UINT_TO_REAL(CfgAct(1)) * 0.01;
stConfigActual.eSensorType1    := UINT_TO_INT(CfgAct(2));
stConfigActual.eSensorType2    := UINT_TO_INT(CfgAct(3));
stConfigActual.eBusFailPos     := UINT_TO_INT(CfgAct(4));
stConfigActual.uiWatchdog      := CfgAct(5);
stConfigActual.eSetpointSource := UINT_TO_INT(CfgAct(6));
stConfigActual.xFailSafe       := stConfig.xFailSafe;
stConfigActual.uiFsBridging    := CfgAct(7);
stConfigActual.rFsPosition     := UINT_TO_REAL(CfgAct(8)) * 0.01;

IF fbOp.udiOkCount > 0 THEN
    wSensor2Raw := awOp[10];               // Register 10 kommt mit dem Block 1..13
END_IF
rSensor1 := SensorValue(wRaw := wSensor1Raw, eType := stConfigActual.eSensorType1);
rSensor2 := SensorValue(wRaw := wSensor2Raw, eType := stConfigActual.eSensorType2);

// Prozessdaten fuer eine GVL (Sensor 2 separat ueber rSensor2)
METHOD GetData : ST_BelimoActuatorData
GetData.stStatus      := GetStatus();
GetData.rSetpoint     := rSetpoint;
GetData.eOverride     := eOverride;
GetData.rRelPosition  := rRelPosition;
GetData.rSensor1      := rSensor1;
GetData.stMalfunction := stMalfunction;
END_METHOD
END_FUNCTION_BLOCK
