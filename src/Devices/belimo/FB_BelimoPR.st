FUNCTION_BLOCK FB_BelimoPR EXTENDS FB_BelimoActuatorBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_Belimo (Namespace PAMBB), benoetigt PA_Modbus (PAMB)
Baustein:		FB_BelimoPR
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Belimo Drosselklappenantriebe PR..A-BAC-.. (z. B. PRCA-BAC-S2-T) im Modbus-RTU-Betrieb.
Grundlage: Belimo Modbus Interface Description "PR actuator", V3.08.
Unterschiede zu den Luft-/Wasserantrieben: kein Min (Sollwert 0..Max), keine Adaption,
zweiter Sensoreingang (Register 10, Typ Register 115).

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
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

// Geraeteparameter fuer die Basis (Typpruefung, Befehl, Stoermaske, Zwangssteuerung)
eTypeA := E_BelimoActuatorType.AIR_WATER;
eTypeB := E_BelimoActuatorType.AIR_WATER;

// Konfigurationsliste: Index, Registernummer, Sollwert. Geschrieben wird nur auf Flanke xWriteConfig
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

// Basis aufrufen (Service-Register, Konfigurationsablauf, gemeinsame Schreib- und Lesezugriffe)
SUPER^();

// Gelesene Ist-Konfiguration in Anwendereinheiten zurueckrechnen
stConfigActual.rMax            := UINT_TO_REAL(CfgAct(1)) * 0.01;
stConfigActual.eSensorType1    := UINT_TO_INT(CfgAct(2));
stConfigActual.eSensorType2    := UINT_TO_INT(CfgAct(3));
stConfigActual.eBusFailPos     := UINT_TO_INT(CfgAct(4));
stConfigActual.uiWatchdog      := CfgAct(5);
stConfigActual.eSetpointSource := UINT_TO_INT(CfgAct(6));
stConfigActual.xFailSafe       := stConfig.xFailSafe;
stConfigActual.uiFsBridging    := CfgAct(7);
stConfigActual.rFsPosition     := UINT_TO_REAL(CfgAct(8)) * 0.01;

// Sensor 2 steht in Register 10 des Prozessblocks
IF fbOp.udiOkCount > 0 THEN
    wSensor2Raw := awOp[10];               // Register 10 kommt mit dem Block 1..13
END_IF

// Sensoren nach eingestelltem Fuehlertyp umrechnen
rSensor1 := SensorValue(wRaw := wSensor1Raw, eType := stConfigActual.eSensorType1);
rSensor2 := SensorValue(wRaw := wSensor2Raw, eType := stConfigActual.eSensorType2);

METHOD GetData : ST_BelimoActuatorData
// Prozessdaten fuer eine GVL (Sensor 2 separat ueber rSensor2)
GetData.stStatus      := GetStatus();
GetData.rSetpoint     := rSetpoint;
GetData.eOverride     := eOverride;
GetData.rRelPosition  := rRelPosition;
GetData.rSensor1      := rSensor1;
GetData.stMalfunction := stMalfunction;
END_METHOD
END_FUNCTION_BLOCK
