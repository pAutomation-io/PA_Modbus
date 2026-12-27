FUNCTION_BLOCK FB_BelimoVru EXTENDS FB_BelimoCtrlBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_Belimo (Namespace PAMBB), benoetigt PA_Modbus (PAMB)
Baustein:		FB_BelimoVru
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Belimo VAV-Universal-Regler mit Modbus RTU: VRU-D3-BAC, VRU-M1-BAC, VRU-M1R-BAC.
Grundlage: Belimo Interface description "VRU..-..BAC / VAV-Universal", V1.4.
Je nach Anwendung (Register 125: 0 Volumenstrom, 1 Druck, 2 Raumdruck, 3 nur Messung) sind
einzelne Register inaktiv (65535), sie werden dann als 0 ausgegeben.
Register 4 kann ohne lokalen Antrieb inaktiv sein, deshalb ohne Typpruefung.
Register 105 Bitbelegung: 4 Fehler dP-Sensor, 6 Volumenstrom nicht erreicht, 8 interne Aktivitaet,
9 Getriebeausrastung, 10 Bus-Watchdog, 11 Antrieb passt nicht zur Anwendung,
12 Drucksensor falsch angeschlossen, 13 Drucksollwert nicht erreicht, 14 dP ausserhalb Messbereich.
Als Stoerung (xFaultActive) gelten die Bits 4, 10, 11, 12 und 14.
Sollwert und Messwerte lassen sich ueber stSig... aufbereiten (Kennlinie, Offset, Grenzwert, Filter, Softwarehand).

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung
1.1.0			27.12.2026		Jens Pasch (pAutomation.io)						Signalaufbereitung ergaenzt (ab PA_Modbus 1.1.0.0)

####################################################################################################################*)
VAR_INPUT
    eOverride : E_BelimoVruOverride := E_BelimoVruOverride.NONE;
    eCommand  : E_BelimoCommand := E_BelimoCommand.NONE;    // ADAPTION, TEST, SYNC
    stConfig  : ST_BelimoVruCfg;          // schreiben mit Flanke xWriteConfig
    stSigFlow     : PAMB.ST_MbAnaCfg;   // Aufbereitung Volumenstrom (gewaehlte Einheit)
    stSigPressure : PAMB.ST_MbAnaCfg;   // Aufbereitung Differenzdruck (gewaehlte Einheit)
END_VAR
VAR_OUTPUT
    rRelPosition    : REAL;               // Stellung 0..100 % (Register 5)
    rAbsPosition    : REAL;               // Stellung in Grad (Register 6)
    rRelFlow        : REAL;               // Volumenstrom in % von V'nom (Register 7)
    uiAbsFlowM3h    : UINT;               // Volumenstrom in m3/h (Register 8)
    uiSensor1       : UINT;               // Sensor 1 in mV, Ohm bzw. 0/1 (Register 9)
    rAbsFlow        : REAL;               // Volumenstrom, gewaehlte Einheit (Register 11/12)
    rAnalogSetpoint : REAL;               // analoger Sollwert in % (Register 13)
    rRelPressure    : REAL;               // Differenzdruck in % vom Nenndruck (Register 51)
    rAbsPressurePa  : REAL;               // Differenzdruck in Pa (Register 52)
    rAbsPressure    : REAL;               // Differenzdruck, gewaehlte Einheit (Register 54/55)
    uiNomFlowM3h    : UINT;               // V'nom in m3/h (Register 111)
    rNomFlow        : REAL;               // V'nom, gewaehlte Einheit (Register 113/114)
    uiControlMode   : UINT;               // Register 117: 0 Stellung, 1 Volumenstrom
    uiCascade       : UINT;               // Register 124 Raumdruckkaskade: 0 aus, 1 ein, 2 schnell
    uiApplication   : UINT;               // Register 125: 0 Volumenstrom, 1 Druck, 2 Raumdruck, 3 Messung
    rNomPressurePa  : REAL;               // Nenn-Differenzdruck in Pa (Register 129)
    stConfigActual  : ST_BelimoVruCfg;
    xLimFlow     : BOOL;   // Grenzwert verletzt: Volumenstrom (gewaehlte Einheit)
    xLimPressure : BOOL;   // Grenzwert verletzt: Differenzdruck (gewaehlte Einheit)
END_VAR
VAR
    fbOp  : PAMB.FB_MbValue;
    awOp  : ARRAY[1..13] OF WORD;         // Register 1..13
    fbDp  : PAMB.FB_MbValue;
    awDp  : ARRAY[51..55] OF WORD;        // Register 51..55
    fbNom : PAMB.FB_MbValue;
    awNom : ARRAY[111..129] OF WORD;      // Register 111..129
    uiReg : UINT;
    fbSigFlow     : PAMB.FB_MbAnaSignal;
    fbSigPressure : PAMB.FB_MbAnaSignal;
    rRawFlow      : REAL;   // Volumenstrom (gewaehlte Einheit) vor der Aufbereitung
    rRawPressure  : REAL;   // Differenzdruck (gewaehlte Einheit) vor der Aufbereitung
END_VAR

// Geraeteparameter fuer die Basis (Typpruefung, Befehl, Stoermaske, Zwangssteuerung)
xCheckType  := FALSE;
xHasCommand := TRUE;
wFaultMask  := 16#5C10;
uiOvrValue  := INT_TO_UINT(eOverride);
uiCmdValue  := INT_TO_UINT(eCommand);

// Konfigurationsliste: Index, Registernummer, Sollwert. Geschrieben wird nur auf Flanke xWriteConfig
CfgSet(1, 106, PctToReg(stConfig.rMin));
CfgSet(2, 107, PctToReg(LIMIT(20.0, stConfig.rMax, 100.0)));
CfgSet(3, 108, stConfig.uiSensor1Type);
CfgSet(4, 109, PctToReg(stConfig.rBusFailPos));
CfgSet(5, 110, MIN(stConfig.uiWatchdog, 3600));
CfgSet(6, 118, INT_TO_UINT(stConfig.eFlowUnit));
CfgSet(7, 119, INT_TO_UINT(stConfig.eSetpointSource));
uiReg := SEL(stConfig.xWriteOpMode, 0, 120);
CfgSet(8, uiReg, stConfig.uiOpMode);
CfgSet(9, 126, MIN(stConfig.uiAltitude, 3000));
CfgSet(10, 146, stConfig.uiPressureUnit);

// Basis aufrufen (Service-Register, Konfigurationsablauf, gemeinsame Schreib- und Lesezugriffe)
SUPER^();

// Gelesene Ist-Konfiguration in Anwendereinheiten zurueckrechnen
stConfigActual.rMin            := UINT_TO_REAL(CfgAct(1)) * 0.01;
stConfigActual.rMax            := UINT_TO_REAL(CfgAct(2)) * 0.01;
stConfigActual.uiSensor1Type   := CfgAct(3);
stConfigActual.rBusFailPos     := UINT_TO_REAL(CfgAct(4)) * 0.01;
stConfigActual.uiWatchdog      := CfgAct(5);
stConfigActual.eFlowUnit       := UINT_TO_INT(CfgAct(6));
stConfigActual.eSetpointSource := UINT_TO_INT(CfgAct(7));
stConfigActual.xWriteOpMode    := stConfig.xWriteOpMode;
stConfigActual.uiOpMode        := CfgAct(8);
stConfigActual.uiAltitude      := CfgAct(9);
stConfigActual.uiPressureUnit  := CfgAct(10);

// Register 1..13 lesen (zyklisch)
fbOp(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := awOp,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(1),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := tInterval);

// Rohwerte uebernehmen und skalieren
IF fbOp.udiOkCount > 0 THEN
    wTypeRaw := awOp[4]; xTypeRead := TRUE;
    rRelPosition    := RegToPct(awOp[5]);
    rAbsPosition    := RegU16(awOp[6], 0.01);
    rRelFlow        := RegToPct(awOp[7]);
    uiAbsFlowM3h    := SEL(awOp[8] = 16#FFFF, WORD_TO_UINT(awOp[8]), 0);
    uiSensor1       := WORD_TO_UINT(awOp[9]);
    rRawFlow        := Reg32U(awOp[11], awOp[12], 0.001);
    rAnalogSetpoint := RegToPct(awOp[13]);
END_IF

// Register 51..55 lesen (zyklisch)
fbDp(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := awDp,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(51),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := tInterval);

// Differenzdruck (vorzeichenbehaftet), inaktiv bei Volumenstromanwendung
IF fbDp.udiOkCount > 0 THEN
    rRelPressure   := RegS16(awDp[51], 0.01);
    rAbsPressurePa := RegS16(awDp[52], 0.1);
    IF awDp[54] = 16#FFFF AND awDp[55] = 16#FFFF THEN
        rRawPressure := 0.0;
    ELSE
        rRawPressure := Reg32S(awDp[54], awDp[55], 0.001);
    END_IF
END_IF

// Register 111..129 lesen (zyklisch)
fbNom(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := awNom,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(111),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := T#60S);

// Rohwerte uebernehmen und skalieren
IF fbNom.udiOkCount > 0 THEN
    uiNomFlowM3h   := SEL(awNom[111] = 16#FFFF, WORD_TO_UINT(awNom[111]), 0);
    rNomFlow       := Reg32U(awNom[113], awNom[114], 0.001);
    uiControlMode  := WORD_TO_UINT(awNom[117]);
    uiCascade      := WORD_TO_UINT(awNom[124]);
    uiApplication  := WORD_TO_UINT(awNom[125]);
    rNomPressurePa := RegU16(awNom[129], 0.1);
END_IF

// Messwerte aufbereiten (Vorgabe: unveraendert)
fbSigFlow(
    rIn         := rRawFlow,
    xValid      := xOnline,
    stCfg       := stSigFlow,
    rOut        => rAbsFlow,
    xLimitAlarm => xLimFlow);
fbSigPressure(
    rIn         := rRawPressure,
    xValid      := xOnline,
    stCfg       := stSigPressure,
    rOut        => rAbsPressure,
    xLimitAlarm => xLimPressure);
xOverrideActive := xOverrideActive
                   OR fbSigFlow.xManualActive
                   OR fbSigPressure.xManualActive;

// Sammelfehler: Kommunikationsfehler dieses Bausteins ergaenzen
xError := xError OR (xEnable AND (fbOp.xError OR fbDp.xError OR fbNom.xError));

METHOD GetData : ST_BelimoValveData
// Prozessdaten fuer eine GVL (rRelFlow = Druck in %, wenn Anwendung Druck oder Raumdruck)
GetData := GetValveData();
GetData.uiOverride   := INT_TO_UINT(eOverride);
GetData.rRelPosition := rRelPosition;
IF uiApplication = 1 OR uiApplication = 2 THEN
    GetData.rRelFlow := rRelPressure;
ELSE
    GetData.rRelFlow := rRelFlow;
END_IF
GetData.rAbsFlow := rAbsFlow;
END_METHOD
END_FUNCTION_BLOCK
