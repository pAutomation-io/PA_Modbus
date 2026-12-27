FUNCTION_BLOCK FB_BelimoEpiv6Way EXTENDS FB_BelimoCtrlBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_Belimo (Namespace PAMBB), benoetigt PA_Modbus (PAMB)
Baustein:		FB_BelimoEpiv6Way
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Belimo 6-Weg-EPIV (Umschalt- und Regelventil fuer Heiz-/Kuehldecken) mit Modbus RTU: EP..R-R6+BAC.
Grundlage: Belimo "6-way EPIV Modbus Register", 2024-01.
Geraetetyp Register 4 = 5 (6-way EPIV). Kein Register 3 (Befehl), kein Register 100,
kein Bus-Watchdog.
Sollwert 0..100 %: 0..33 % Sequenz 1, 34..66 % Totzone, 67..100 % Sequenz 2.
Register 105 Bitbelegung: 2 Fehler Durchflusssensor, 3 Antrieb blockiert, 4 Durchfluss bei
geschlossenem Ventil, 5 Luftblasen, 6 Durchfluss nicht erreicht, 9 Getriebeausrastung.
Als Stoerung (xFaultActive) gelten die Bits 2 und 3.
Sollwert und Messwerte lassen sich ueber stSig... aufbereiten (Kennlinie, Offset, Grenzwert, Filter, Softwarehand).

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung
1.1.0			27.12.2026		Jens Pasch (pAutomation.io)						Signalaufbereitung ergaenzt (ab PA_Modbus 1.1.0.0)

####################################################################################################################*)
VAR_INPUT
    eOverride : E_Belimo6WayOverride := E_Belimo6WayOverride.NONE;
    stConfig  : ST_BelimoEpiv6WayCfg;     // schreiben mit Flanke xWriteConfig
    stSigFlow : PAMB.ST_MbAnaCfg;   // Aufbereitung Durchfluss (gewaehlte Einheit)
END_VAR
VAR_OUTPUT
    rRelPosition     : REAL;              // Stellung 0..100 % (Register 5)
    rAbsPosition     : REAL;              // Stellung in Grad (Register 6)
    rRelFlow         : REAL;              // Durchfluss in % (Register 7)
    rAbsFlow         : REAL;              // Durchfluss, gewaehlte Einheit (Register 8/9)
    rAbsFlowLh       : REAL;              // Durchfluss in l/h (Register 10/11)
    rAbsFlowGpm      : REAL;              // Durchfluss in gpm (Register 12/13)
    rSetpointFlow    : REAL;              // Sollwert Durchfluss, gewaehlte Einheit (Register 14/15)
    rAnalogSetpointV : REAL;              // analoger Sollwert in V (Register 16)
    uiActiveSequence : UINT;              // Register 17: 0 Sequenz 1, 1 Sequenz 2, 2 Totzone
    rNomFlow         : REAL;              // V'nom, gewaehlte Einheit (Register 111/112)
    rNomFlowLh       : REAL;              // V'nom in l/h (Register 113/114)
    stConfigActual   : ST_BelimoEpiv6WayCfg;
    xLimFlow : BOOL;   // Grenzwert verletzt: Durchfluss (gewaehlte Einheit)
END_VAR
VAR
    fbOp  : PAMB.FB_MbValue;
    awOp  : ARRAY[1..17] OF WORD;         // Register 1..17
    fbNom : PAMB.FB_MbValue;
    awNom : ARRAY[111..116] OF WORD;      // Register 111..116
    fbSigFlow : PAMB.FB_MbAnaSignal;
    rRawFlow  : REAL;   // Durchfluss (gewaehlte Einheit) vor der Aufbereitung
END_VAR

// Geraeteparameter fuer die Basis (Typpruefung, Befehl, Stoermaske, Zwangssteuerung)
xSvcFrom100 := FALSE;
eTypeA      := E_BelimoActuatorType.EPIV_6WAY;
eTypeB      := E_BelimoActuatorType.EPIV_6WAY;
xCheckType  := TRUE;
xHasCommand := FALSE;
wFaultMask  := 16#000C;
uiOvrValue  := INT_TO_UINT(eOverride);
uiCmdValue  := 0;

// Konfigurationsliste: Index, Registernummer, Sollwert. Geschrieben wird nur auf Flanke xWriteConfig
CfgSet(1, 106, PctToReg(LIMIT(5.0, stConfig.rVmaxSeq1, 100.0)));
CfgSet(2, 107, PctToReg(LIMIT(5.0, stConfig.rVmaxSeq2, 100.0)));
CfgSet(3, 117, INT_TO_UINT(stConfig.eControlMode));
CfgSet(4, 118, INT_TO_UINT(stConfig.eFlowUnit));
CfgSet(5, 119, INT_TO_UINT(stConfig.eSetpointSource));

// Basis aufrufen (Service-Register, Konfigurationsablauf, gemeinsame Schreib- und Lesezugriffe)
SUPER^();

// Gelesene Ist-Konfiguration in Anwendereinheiten zurueckrechnen
stConfigActual.rVmaxSeq1       := UINT_TO_REAL(CfgAct(1)) * 0.01;
stConfigActual.rVmaxSeq2       := UINT_TO_REAL(CfgAct(2)) * 0.01;
stConfigActual.eControlMode    := UINT_TO_INT(CfgAct(3));
stConfigActual.eFlowUnit       := UINT_TO_INT(CfgAct(4));
stConfigActual.eSetpointSource := UINT_TO_INT(CfgAct(5));

// Register 1..17 lesen (zyklisch)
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
    rRelPosition     := RegToPct(awOp[5]);
    rAbsPosition     := RegU16(awOp[6], 0.01);
    rRelFlow         := RegToPct(awOp[7]);
    rRawFlow         := Reg32U(awOp[8], awOp[9], 0.001);
    rAbsFlowLh       := Reg32U(awOp[10], awOp[11], 0.001);
    rAbsFlowGpm      := Reg32U(awOp[12], awOp[13], 0.001);
    rSetpointFlow    := Reg32U(awOp[14], awOp[15], 0.001);
    rAnalogSetpointV := RegU16(awOp[16], 0.01);
    uiActiveSequence := WORD_TO_UINT(awOp[17]);
END_IF

// Register 111..116 lesen (zyklisch)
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
    rNomFlow   := Reg32U(awNom[111], awNom[112], 0.001);
    rNomFlowLh := Reg32U(awNom[113], awNom[114], 0.001);
END_IF

// Messwerte aufbereiten (Vorgabe: unveraendert)
fbSigFlow(
    rIn         := rRawFlow,
    xValid      := xOnline,
    stCfg       := stSigFlow,
    rOut        => rAbsFlow,
    xLimitAlarm => xLimFlow);
xOverrideActive := xOverrideActive
                   OR fbSigFlow.xManualActive;

// Sammelfehler: Kommunikationsfehler dieses Bausteins ergaenzen
xError := xError OR (xEnable AND (fbOp.xError OR fbNom.xError));

METHOD GetData : ST_BelimoValveData
// Prozessdaten fuer eine GVL
GetData := GetValveData();
GetData.uiOverride   := INT_TO_UINT(eOverride);
GetData.rRelPosition := rRelPosition;
GetData.rRelFlow     := rRelFlow;
GetData.rAbsFlow     := rAbsFlow;
END_METHOD
END_FUNCTION_BLOCK
