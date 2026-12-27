FUNCTION_BLOCK FB_BelimoEpivV4 EXTENDS FB_BelimoCtrlBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_Belimo (Namespace PAMBB), benoetigt PA_Modbus (PAMB)
Baustein:		FB_BelimoEpivV4
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Belimo 2-Weg-EPIV (elektronisch druckunabhaengiges Ventil) mit Modbus RTU, Firmware 4.x:
EP..R2+BAC, EP..R2+KBAC.
Grundlage: Belimo Modbus Interface Description "2-way EPIV", V4.2.
Geraetetyp Register 4 = 2 (VAV/EPIV). Sollwert 0..100 % bezogen auf V'min..V'max bzw. Stellung.
Register 105 Bitbelegung: 0 keine Kommunikation zum Antrieb, 1 Getriebeausrastung,
2 Antrieb blockiert, 3 Rueckfluss, 4 Sollwert nicht erreicht, 5 Durchfluss bei geschlossenem Ventil,
6 Durchfluss > V'nom, 7 Messfehler Durchfluss, 9 Temperaturfuehler Ventilkoerper,
10 Kommunikation Sensor, 11 Frostwarnung, 12 Glykol erkannt, 15 Bus-Watchdog ausgeloest.
Als Stoerung (xFaultActive) gelten die Bits 0, 2, 7, 9, 10 und 15.
Sollwert und Messwerte lassen sich ueber stSig... aufbereiten (Kennlinie, Offset, Grenzwert, Filter, Softwarehand).

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung
1.1.0			27.12.2026		Jens Pasch (pAutomation.io)						Signalaufbereitung ergaenzt (ab PA_Modbus 1.1.0.0)

####################################################################################################################*)
VAR_INPUT
    eOverride : E_BelimoValveOverride := E_BelimoValveOverride.NONE;
    eCommand  : E_BelimoValveCommand := E_BelimoValveCommand.NONE;
    stConfig  : ST_BelimoEpivV4Cfg;       // schreiben mit Flanke xWriteConfig
    stSigFlow        : PAMB.ST_MbAnaCfg;   // Aufbereitung Durchfluss (gewaehlte Einheit)
    stSigTemperature : PAMB.ST_MbAnaCfg;   // Aufbereitung Temperatur Ventilkoerper
END_VAR
VAR_OUTPUT
    rRelPosition    : REAL;               // Stellung 0..100 % (Register 5)
    rAbsPosition    : REAL;               // Stellung in Grad (Register 6)
    rRelFlow        : REAL;               // Durchfluss in % von V'nom (Register 7)
    rAbsFlowLs      : REAL;               // Durchfluss in l/s (Register 8)
    rAbsFlow        : REAL;               // Durchfluss in der gewaehlten Einheit (Register 10/11)
    rAnalogSetpoint : REAL;               // analoger Sollwert in % (Register 12)
    uiSensor1       : UINT;               // Sensor 1 in mV bzw. 0/1 (Register 13)
    rSetpointFlowLs : REAL;               // Sollwert Durchfluss in l/s (Register 16)
    rSetpointFlow   : REAL;               // Sollwert Durchfluss, gewaehlte Einheit (Register 18/19)
    rTemperature    : REAL;               // Temperatur Ventilkoerper in Grad C (Register 22)
    rGlycol         : REAL;               // Glykolanteil in % (Register 26)
    rVolumeM3       : REAL;               // Volumenzaehler in m3 (Register 60/61)
    rVolume         : REAL;               // Volumenzaehler, gewaehlte Einheit (Register 64/65)
    rNomFlowLs      : REAL;               // V'nom in l/s (Register 111)
    rNomFlow        : REAL;               // V'nom, gewaehlte Einheit (Register 113/114)
    stConfigActual  : ST_BelimoEpivV4Cfg;
    xLimFlow        : BOOL;   // Grenzwert verletzt: Durchfluss (gewaehlte Einheit)
    xLimTemperature : BOOL;   // Grenzwert verletzt: Temperatur Ventilkoerper
END_VAR
VAR
    fbOp  : PAMB.FB_MbValue;
    awOp  : ARRAY[1..26] OF WORD;         // Register 1..26
    fbVol : PAMB.FB_MbValue;
    awVol : ARRAY[60..65] OF WORD;        // Register 60..65
    fbNom : PAMB.FB_MbValue;
    awNom : ARRAY[111..114] OF WORD;      // Register 111..114
    fbSigFlow        : PAMB.FB_MbAnaSignal;
    fbSigTemperature : PAMB.FB_MbAnaSignal;
    rRawFlow         : REAL;   // Durchfluss (gewaehlte Einheit) vor der Aufbereitung
    rRawTemperature  : REAL;   // Temperatur Ventilkoerper vor der Aufbereitung
END_VAR

// Geraeteparameter fuer die Basis (Typpruefung, Befehl, Stoermaske, Zwangssteuerung)
eTypeA      := E_BelimoActuatorType.VAV_EPIV;
eTypeB      := E_BelimoActuatorType.VAV_EPIV;
xCheckType  := TRUE;
xHasCommand := TRUE;
wFaultMask  := 16#8685;
uiOvrValue  := INT_TO_UINT(eOverride);
uiCmdValue  := INT_TO_UINT(eCommand);

// Konfigurationsliste: Index, Registernummer, Sollwert. Geschrieben wird nur auf Flanke xWriteConfig
CfgSet(1, 106, PctToReg(stConfig.rVmin));
CfgSet(2, 107, PctToReg(LIMIT(25.0, stConfig.rVmax, 100.0)));
CfgSet(3, 109, INT_TO_UINT(stConfig.eBusFail));
CfgSet(4, 110, LIMIT(5, stConfig.uiWatchdog, 3600));
CfgSet(5, 117, INT_TO_UINT(stConfig.eControlMode));
CfgSet(6, 119, INT_TO_UINT(stConfig.eSetpointSource));
CfgSet(7, 121, stConfig.uiSensor1Type);
CfgSet(8, 148, INT_TO_UINT(stConfig.eFlowUnit));
CfgSet(9, 150, INT_TO_UINT(stConfig.eVolumeUnit));

// Basis aufrufen (Service-Register, Konfigurationsablauf, gemeinsame Schreib- und Lesezugriffe)
SUPER^();

// Gelesene Ist-Konfiguration in Anwendereinheiten zurueckrechnen
stConfigActual.rVmin           := UINT_TO_REAL(CfgAct(1)) * 0.01;
stConfigActual.rVmax           := UINT_TO_REAL(CfgAct(2)) * 0.01;
stConfigActual.eBusFail        := UINT_TO_INT(CfgAct(3));
stConfigActual.uiWatchdog      := CfgAct(4);
stConfigActual.eControlMode    := UINT_TO_INT(CfgAct(5));
stConfigActual.eSetpointSource := UINT_TO_INT(CfgAct(6));
stConfigActual.uiSensor1Type   := CfgAct(7);
stConfigActual.eFlowUnit       := UINT_TO_INT(CfgAct(8));
stConfigActual.eVolumeUnit     := UINT_TO_INT(CfgAct(9));

// Register 1..26 lesen (zyklisch)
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
    rAbsFlowLs      := RegU16(awOp[8], 0.01);
    rRawFlow        := Reg32U(awOp[10], awOp[11], 0.001);
    rAnalogSetpoint := RegToPct(awOp[12]);
    uiSensor1       := WORD_TO_UINT(awOp[13]);
    rSetpointFlowLs := RegU16(awOp[16], 0.01);
    rSetpointFlow   := Reg32U(awOp[18], awOp[19], 0.001);
    rRawTemperature    := RegS16(awOp[22], 0.01);
    rGlycol         := RegU16(awOp[26], 0.01);
END_IF

// Register 60..65 lesen (zyklisch)
fbVol(
    itfMaster := itfMaster,
    xEnable   := xEnable AND xTypeOk,
    anyValue  := awVol,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(60),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := T#10S);

// Rohwerte uebernehmen und skalieren
IF fbVol.udiOkCount > 0 THEN
    rVolumeM3 := Reg32U(awVol[60], awVol[61], 0.01);
    rVolume   := Reg32U(awVol[64], awVol[65], 1.0);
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
    rNomFlowLs := RegU16(awNom[111], 0.01);
    rNomFlow   := Reg32U(awNom[113], awNom[114], 0.001);
END_IF

// Messwerte aufbereiten (Vorgabe: unveraendert)
fbSigFlow(
    rIn         := rRawFlow,
    xValid      := xOnline,
    stCfg       := stSigFlow,
    rOut        => rAbsFlow,
    xLimitAlarm => xLimFlow);
fbSigTemperature(
    rIn         := rRawTemperature,
    xValid      := xOnline AND awOp[22] <> 16#FFFF,
    stCfg       := stSigTemperature,
    rOut        => rTemperature,
    xLimitAlarm => xLimTemperature);
xOverrideActive := xOverrideActive
                   OR fbSigFlow.xManualActive
                   OR fbSigTemperature.xManualActive;

// Sammelfehler: Kommunikationsfehler dieses Bausteins ergaenzen
xError := xError OR (xEnable AND (fbOp.xError OR fbVol.xError OR fbNom.xError));

METHOD GetData : ST_BelimoValveData
// Prozessdaten fuer eine GVL
GetData := GetValveData();
GetData.uiOverride   := INT_TO_UINT(eOverride);
GetData.rRelPosition := rRelPosition;
GetData.rRelFlow     := rRelFlow;
GetData.rAbsFlow     := rAbsFlow;
END_METHOD
END_FUNCTION_BLOCK
