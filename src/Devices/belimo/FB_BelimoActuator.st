// Belimo Luft-/Wasserantriebe mit Modbus RTU: ..M(C)24A-MOD, ..R24A-MOD, ..V(K)24A-MOD,
// ..F24A-MOD, ..RF24A-MOD, ..H24A-MOD (z. B. LM24A-MOD, NM24A-MOD, SF24A-MOD, GR24A-MOD,
// LR24A-MOD, NR24A-MOD, NV24A-MOD).
// Grundlage: Belimo Modbus Interface Description "Air/water actuators", V3.08.
// Antriebstyp Register 4 = 1 (Air/water).
FUNCTION_BLOCK FB_BelimoActuator EXTENDS FB_BelimoActuatorBase
VAR_INPUT
    stConfig : ST_BelimoActuatorCfg;      // schreiben mit Flanke xWriteConfig
END_VAR
VAR_OUTPUT
    rSensor1       : REAL;                // Sensor 1 skaliert nach Fuehlertyp (Ist-Konfiguration)
    stConfigActual : ST_BelimoActuatorCfg;  // im Antrieb gelesene Konfiguration
END_VAR
VAR
    uiFsReg : UINT;
END_VAR
eTypeA := E_BelimoActuatorType.AIR_WATER;
eTypeB := E_BelimoActuatorType.AIR_WATER;
CfgSet(1, 106, PctToReg(stConfig.rMin));
CfgSet(2, 107, PctToReg(stConfig.rMax));
CfgSet(3, 108, INT_TO_UINT(stConfig.eSensorType));
CfgSet(4, 109, INT_TO_UINT(stConfig.eBusFailPos));
CfgSet(5, 110, MIN(stConfig.uiWatchdog, 3600));
CfgSet(6, 119, INT_TO_UINT(stConfig.eSetpointSource));
uiFsReg := SEL(stConfig.xFailSafe, 0, 190);
CfgSet(7, uiFsReg, MIN(stConfig.uiFsBridging, 10));
uiFsReg := SEL(stConfig.xFailSafe, 0, 191);
CfgSet(8, uiFsReg, PctToReg(stConfig.rFsPosition));
SUPER^();

stConfigActual.rMin            := UINT_TO_REAL(CfgAct(1)) * 0.01;
stConfigActual.rMax            := UINT_TO_REAL(CfgAct(2)) * 0.01;
stConfigActual.eSensorType     := UINT_TO_INT(CfgAct(3));
stConfigActual.eBusFailPos     := UINT_TO_INT(CfgAct(4));
stConfigActual.uiWatchdog      := CfgAct(5);
stConfigActual.eSetpointSource := UINT_TO_INT(CfgAct(6));
stConfigActual.xFailSafe       := stConfig.xFailSafe;
stConfigActual.uiFsBridging    := CfgAct(7);
stConfigActual.rFsPosition     := UINT_TO_REAL(CfgAct(8)) * 0.01;

rSensor1 := SensorValue(wRaw := wSensor1Raw, eType := stConfigActual.eSensorType);

// Prozessdaten fuer eine GVL
METHOD GetData : ST_BelimoActuatorData
GetData.stStatus      := GetStatus();
GetData.rSetpoint     := rSetpoint;
GetData.eOverride     := eOverride;
GetData.rRelPosition  := rRelPosition;
GetData.rSensor1      := rSensor1;
GetData.stMalfunction := stMalfunction;
END_METHOD
END_FUNCTION_BLOCK
