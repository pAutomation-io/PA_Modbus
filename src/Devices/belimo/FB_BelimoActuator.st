FUNCTION_BLOCK FB_BelimoActuator EXTENDS FB_BelimoActuatorBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_Belimo (Namespace PAMBB), benoetigt PA_Modbus (PAMB)
Baustein:		FB_BelimoActuator
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Belimo Luft-/Wasserantriebe mit Modbus RTU: ..M(C)24A-MOD, ..R24A-MOD, ..V(K)24A-MOD,
..F24A-MOD, ..RF24A-MOD, ..H24A-MOD (z. B. LM24A-MOD, NM24A-MOD, SF24A-MOD, GR24A-MOD,
LR24A-MOD, NR24A-MOD, NV24A-MOD).
Grundlage: Belimo Modbus Interface Description "Air/water actuators", V3.08.
Antriebstyp Register 4 = 1 (Air/water).
Sollwert und Messwerte lassen sich ueber stSig... aufbereiten (Kennlinie, Offset, Grenzwert, Filter, Softwarehand).

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung
1.1.0			27.12.2026		Jens Pasch (pAutomation.io)						Signalaufbereitung ergaenzt (ab PA_Modbus 1.1.0.0)

####################################################################################################################*)
VAR_INPUT
    stConfig : ST_BelimoActuatorCfg;      // schreiben mit Flanke xWriteConfig
    stSigSensor1 : PAMB.ST_MbAnaCfg;   // Aufbereitung Sensor 1
END_VAR
VAR_OUTPUT
    rSensor1       : REAL;                // Sensor 1 skaliert nach Fuehlertyp (Ist-Konfiguration)
    stConfigActual : ST_BelimoActuatorCfg;  // im Antrieb gelesene Konfiguration
    xLimSensor1 : BOOL;   // Grenzwert verletzt: Sensor 1
END_VAR
VAR
    uiFsReg : UINT;
    fbSigSensor1 : PAMB.FB_MbAnaSignal;
    rRawSensor1  : REAL;   // Sensor 1 vor der Aufbereitung
END_VAR

// Geraeteparameter fuer die Basis (Typpruefung, Befehl, Stoermaske, Zwangssteuerung)
eTypeA := E_BelimoActuatorType.AIR_WATER;
eTypeB := E_BelimoActuatorType.AIR_WATER;

// Konfigurationsliste: Index, Registernummer, Sollwert. Geschrieben wird nur auf Flanke xWriteConfig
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

// Basis aufrufen (Service-Register, Konfigurationsablauf, gemeinsame Schreib- und Lesezugriffe)
SUPER^();

// Gelesene Ist-Konfiguration in Anwendereinheiten zurueckrechnen
stConfigActual.rMin            := UINT_TO_REAL(CfgAct(1)) * 0.01;
stConfigActual.rMax            := UINT_TO_REAL(CfgAct(2)) * 0.01;
stConfigActual.eSensorType     := UINT_TO_INT(CfgAct(3));
stConfigActual.eBusFailPos     := UINT_TO_INT(CfgAct(4));
stConfigActual.uiWatchdog      := CfgAct(5);
stConfigActual.eSetpointSource := UINT_TO_INT(CfgAct(6));
stConfigActual.xFailSafe       := stConfig.xFailSafe;
stConfigActual.uiFsBridging    := CfgAct(7);
stConfigActual.rFsPosition     := UINT_TO_REAL(CfgAct(8)) * 0.01;

// Sensor 1 nach eingestelltem Fuehlertyp umrechnen
rRawSensor1 := SensorValue(wRaw := wSensor1Raw, eType := stConfigActual.eSensorType);
// Messwerte aufbereiten (Vorgabe: unveraendert)
fbSigSensor1(
    rIn         := rRawSensor1,
    xValid      := xOnline AND wSensor1Raw <> 16#FFFF,
    stCfg       := stSigSensor1,
    rOut        => rSensor1,
    xLimitAlarm => xLimSensor1);
xOverrideActive := xOverrideActive
                   OR fbSigSensor1.xManualActive;


METHOD GetData : ST_BelimoActuatorData
// Prozessdaten fuer eine GVL
GetData.stStatus      := GetStatus();
GetData.rSetpoint     := rSetpoint;
GetData.eOverride     := eOverride;
GetData.rRelPosition  := rRelPosition;
GetData.rSensor1      := rSensor1;
GetData.stMalfunction := stMalfunction;
END_METHOD
END_FUNCTION_BLOCK
