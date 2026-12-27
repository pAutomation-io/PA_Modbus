FUNCTION_BLOCK FB_BelimoVavCompact EXTENDS FB_BelimoActuatorBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_Belimo (Namespace PAMBB), benoetigt PA_Modbus (PAMB)
Baustein:		FB_BelimoVavCompact
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Belimo VAV-Compact mit Modbus RTU: ..MV-D3-MOD (z. B. LMV-D3-MOD), ..HV24A-MOD.
Grundlage: Belimo Modbus Interface Description "VAV-Compact", V3.08.
Antriebstyp Register 4 = 2 (VAV/EPIV). Der Sollwert (Register 1) bezieht sich je nach
Regelart auf die Stellung oder auf den Volumenstrom zwischen Vmin und Vmax.
Sollwert und Messwerte lassen sich ueber stSig... aufbereiten (Kennlinie, Offset, Grenzwert, Filter, Softwarehand).

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung
1.1.0			27.12.2026		Jens Pasch (pAutomation.io)						Signalaufbereitung ergaenzt (ab PA_Modbus 1.1.0.0)

####################################################################################################################*)
VAR_INPUT
    stConfig : ST_BelimoVavCfg;           // schreiben mit Flanke xWriteConfig
    stSigFlow    : PAMB.ST_MbAnaCfg;   // Aufbereitung Volumenstrom (gewaehlte Einheit)
    stSigSensor1 : PAMB.ST_MbAnaCfg;   // Aufbereitung Sensor 1
END_VAR
VAR_OUTPUT
    rRelFlow       : REAL;                // Volumenstrom in % von Vnom (Register 7)
    uiAbsFlowM3h   : UINT;                // Volumenstrom in m3/h (Register 8)
    rAbsFlow       : REAL;                // Volumenstrom in der gewaehlten Einheit (Register 11/12)
    uiNomFlowM3h   : UINT;                // Nennvolumenstrom Vnom in m3/h (Register 111)
    rNomFlow       : REAL;                // Vnom in der gewaehlten Einheit (Register 113/114)
    rSensor1       : REAL;                // Sensor 1 (mV oder 0/1)
    stConfigActual : ST_BelimoVavCfg;
    xLimFlow    : BOOL;   // Grenzwert verletzt: Volumenstrom (gewaehlte Einheit)
    xLimSensor1 : BOOL;   // Grenzwert verletzt: Sensor 1
END_VAR
VAR
    fbNom  : PAMB.FB_MbValue;
    awNom  : ARRAY[0..3] OF WORD;         // Register 111..114
    fbSigFlow    : PAMB.FB_MbAnaSignal;
    fbSigSensor1 : PAMB.FB_MbAnaSignal;
    rRawFlow     : REAL;   // Volumenstrom (gewaehlte Einheit) vor der Aufbereitung
    rRawSensor1  : REAL;   // Sensor 1 vor der Aufbereitung
END_VAR

// Geraeteparameter fuer die Basis (Typpruefung, Befehl, Stoermaske, Zwangssteuerung)
eTypeA := E_BelimoActuatorType.VAV_EPIV;
eTypeB := E_BelimoActuatorType.VAV_EPIV;

// Konfigurationsliste: Index, Registernummer, Sollwert. Geschrieben wird nur auf Flanke xWriteConfig
CfgSet(1, 106, PctToReg(stConfig.rVmin));
CfgSet(2, 107, PctToReg(stConfig.rVmax));
CfgSet(3, 108, INT_TO_UINT(stConfig.eSensorType));
CfgSet(4, 109, INT_TO_UINT(stConfig.eBusFailPos));
CfgSet(5, 110, MIN(stConfig.uiWatchdog, 3600));
CfgSet(6, 117, INT_TO_UINT(stConfig.eControlMode));
CfgSet(7, 118, INT_TO_UINT(stConfig.eFlowUnit));
CfgSet(8, 119, INT_TO_UINT(stConfig.eSetpointSource));

// Basis aufrufen (Service-Register, Konfigurationsablauf, gemeinsame Schreib- und Lesezugriffe)
SUPER^();

// Gelesene Ist-Konfiguration in Anwendereinheiten zurueckrechnen
stConfigActual.rVmin           := UINT_TO_REAL(CfgAct(1)) * 0.01;
stConfigActual.rVmax           := UINT_TO_REAL(CfgAct(2)) * 0.01;
stConfigActual.eSensorType     := UINT_TO_INT(CfgAct(3));
stConfigActual.eBusFailPos     := UINT_TO_INT(CfgAct(4));
stConfigActual.uiWatchdog      := CfgAct(5);
stConfigActual.eControlMode    := UINT_TO_INT(CfgAct(6));
stConfigActual.eFlowUnit       := UINT_TO_INT(CfgAct(7));
stConfigActual.eSetpointSource := UINT_TO_INT(CfgAct(8));

// Rohwerte uebernehmen und skalieren
IF fbOp.udiOkCount > 0 THEN
    rRelFlow     := RegToPct(awOp[7]);
    uiAbsFlowM3h := WORD_TO_UINT(awOp[8]);
    rRawFlow     := Flow32(wLow := awOp[11], wHigh := awOp[12]);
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
    uiNomFlowM3h := WORD_TO_UINT(awNom[0]);
    rNomFlow     := Flow32(wLow := awNom[2], wHigh := awNom[3]);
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
