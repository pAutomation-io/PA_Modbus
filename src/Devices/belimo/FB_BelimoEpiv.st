FUNCTION_BLOCK FB_BelimoEpiv EXTENDS FB_BelimoActuatorBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_Belimo (Namespace PAMBB), benoetigt PA_Modbus (PAMB)
Baustein:		FB_BelimoEpiv
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Belimo 2-Weg-EPIV (elektronisch druckunabhaengiges Ventil) mit Modbus RTU, Firmware 3.x:
EP..R+MOD, EP..F+MOD.
Grundlage: Belimo Modbus Interface Description "2-way EPIV", V3.08.
Antriebstyp Register 4 = 2 (VAV/EPIV). Sollwert 0..Max, Durchfluss in l/min.
Fuer die Geraete mit Firmware 4.x (EP..R2+BAC) gilt eine andere Registerbeschreibung.
Sollwert und Messwerte lassen sich ueber stSig... aufbereiten (Kennlinie, Offset, Grenzwert, Filter, Softwarehand).

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung
1.1.0			27.12.2026		Jens Pasch (pAutomation.io)						Signalaufbereitung ergaenzt (ab PA_Modbus 1.1.0.0)

####################################################################################################################*)
VAR_INPUT
    stConfig : ST_BelimoEpivCfg;          // schreiben mit Flanke xWriteConfig
    stSigFlow    : PAMB.ST_MbAnaCfg;   // Aufbereitung Durchfluss (gewaehlte Einheit)
    stSigSensor1 : PAMB.ST_MbAnaCfg;   // Aufbereitung Sensor 1
END_VAR
VAR_OUTPUT
    rRelFlow       : REAL;                // Durchfluss in % von Vnom (Register 7)
    uiAbsFlowLmin  : UINT;                // Durchfluss in l/min (Register 8)
    rAbsFlow       : REAL;                // Durchfluss in der gewaehlten Einheit (Register 11/12)
    uiNomFlowLmin  : UINT;                // Nenndurchfluss Vnom in l/min (Register 111)
    rNomFlow       : REAL;                // Vnom in der gewaehlten Einheit (Register 113/114)
    rSensor1       : REAL;                // Sensor 1 (mV oder 0/1)
    stConfigActual : ST_BelimoEpivCfg;
    xLimFlow    : BOOL;   // Grenzwert verletzt: Durchfluss (gewaehlte Einheit)
    xLimSensor1 : BOOL;   // Grenzwert verletzt: Sensor 1
END_VAR
VAR
    fbNom   : PAMB.FB_MbValue;
    awNom   : ARRAY[0..3] OF WORD;        // Register 111..114
    uiReg   : UINT;
    fbSigFlow    : PAMB.FB_MbAnaSignal;
    fbSigSensor1 : PAMB.FB_MbAnaSignal;
    rRawFlow     : REAL;   // Durchfluss (gewaehlte Einheit) vor der Aufbereitung
    rRawSensor1  : REAL;   // Sensor 1 vor der Aufbereitung
END_VAR

// Geraeteparameter fuer die Basis (Typpruefung, Befehl, Stoermaske, Zwangssteuerung)
eTypeA := E_BelimoActuatorType.VAV_EPIV;
eTypeB := E_BelimoActuatorType.VAV_EPIV;

// Konfigurationsliste: Index, Registernummer, Sollwert. Geschrieben wird nur auf Flanke xWriteConfig
CfgSet(1, 107, PctToReg(stConfig.rMax));
CfgSet(2, 108, INT_TO_UINT(stConfig.eSensorType));
CfgSet(3, 109, INT_TO_UINT(stConfig.eBusFailPos));
CfgSet(4, 110, MIN(stConfig.uiWatchdog, 3600));
uiReg := SEL(stConfig.xWriteFlowCfg, 0, 117);
CfgSet(5, uiReg, stConfig.uiControlMode);
uiReg := SEL(stConfig.xWriteFlowCfg, 0, 118);
CfgSet(6, uiReg, stConfig.uiFlowUnit);
CfgSet(7, 119, INT_TO_UINT(stConfig.eSetpointSource));
uiReg := SEL(stConfig.xFailSafe, 0, 190);
CfgSet(8, uiReg, stConfig.uiFsBridging);
uiReg := SEL(stConfig.xFailSafe, 0, 191);
CfgSet(9, uiReg, PctToReg(stConfig.rFsPosition));

// Basis aufrufen (Service-Register, Konfigurationsablauf, gemeinsame Schreib- und Lesezugriffe)
SUPER^();

// Gelesene Ist-Konfiguration in Anwendereinheiten zurueckrechnen
stConfigActual.rMax            := UINT_TO_REAL(CfgAct(1)) * 0.01;
stConfigActual.eSensorType     := UINT_TO_INT(CfgAct(2));
stConfigActual.eBusFailPos     := UINT_TO_INT(CfgAct(3));
stConfigActual.uiWatchdog      := CfgAct(4);
stConfigActual.xWriteFlowCfg   := stConfig.xWriteFlowCfg;
stConfigActual.uiControlMode   := CfgAct(5);
stConfigActual.uiFlowUnit      := CfgAct(6);
stConfigActual.eSetpointSource := UINT_TO_INT(CfgAct(7));
stConfigActual.xFailSafe       := stConfig.xFailSafe;
stConfigActual.uiFsBridging    := CfgAct(8);
stConfigActual.rFsPosition     := UINT_TO_REAL(CfgAct(9)) * 0.01;

// Rohwerte uebernehmen und skalieren
IF fbOp.udiOkCount > 0 THEN
    rRelFlow      := RegToPct(awOp[7]);
    uiAbsFlowLmin := WORD_TO_UINT(awOp[8]);
    rRawFlow      := Flow32(wLow := awOp[11], wHigh := awOp[12]);
END_IF

// Register 111..114 lesen (zyklisch)
fbNom(
    itfMaster := itfMaster,
    xEnable   := xEnable AND xTypeOk,
    anyValue  := awNom,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(111),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := T#60S);

// Rohwerte uebernehmen und skalieren
IF fbNom.udiOkCount > 0 THEN
    uiNomFlowLmin := WORD_TO_UINT(awNom[0]);
    rNomFlow      := Flow32(wLow := awNom[2], wHigh := awNom[3]);
END_IF

// Sensor 1 nach eingestelltem Fuehlertyp umrechnen
rRawSensor1 := SensorValue(wRaw := wSensor1Raw, eType := stConfigActual.eSensorType);

// Messwerte aufbereiten (Vorgabe: unveraendert)
fbSigFlow(
    rIn         := rRawFlow,
    xValid      := xOnline,
    stCfg       := stSigFlow,
    rOut        => rAbsFlow,
    xLimitAlarm => xLimFlow);
fbSigSensor1(
    rIn         := rRawSensor1,
    xValid      := xOnline AND wSensor1Raw <> 16#FFFF,
    stCfg       := stSigSensor1,
    rOut        => rSensor1,
    xLimitAlarm => xLimSensor1);
xOverrideActive := xOverrideActive
                   OR fbSigFlow.xManualActive
                   OR fbSigSensor1.xManualActive;

// Sammelfehler: Kommunikationsfehler dieses Bausteins ergaenzen
xError := xError OR (xEnable AND fbNom.xError);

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
