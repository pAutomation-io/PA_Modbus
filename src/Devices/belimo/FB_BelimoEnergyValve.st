FUNCTION_BLOCK FB_BelimoEnergyValve EXTENDS FB_BelimoCtrlBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_Belimo (Namespace PAMBB), benoetigt PA_Modbus (PAMB)
Baustein:		FB_BelimoEnergyValve
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Belimo Energy Valve (Thermal Energy Meter mit druckunabhaengigem Regelventil), Modbus RTU,
Firmware 4.x: EV..R2+BAC, EV..R2+KBAC.
Grundlage: Belimo Modbus Interface description "Energy Valve", V4.2.1.
Geraetetyp Register 4 = 4 (Energy Valve / Flow Sensor).
Sollwert 0..100 % je nach Regelart (Register 117): Stellung, Durchfluss, Leistung oder Differenzdruck.
Register 105 = Bits 0..15 von Register 158/159 (Error State, dwErrorState mit Bits 16..18):
0 keine Kommunikation zum Antrieb, 1 Getriebeausrastung, 2 Antrieb blockiert, 3 Rueckfluss,
4 Durchflusssollwert nicht erreicht, 5 Durchfluss bei geschlossenem Ventil, 6 Durchfluss > V'nom,
7 Messfehler Durchfluss, 8 Fehler Fuehler extern, 9 Fehler Fuehler Ventilkoerper,
10 Kommunikation Sensor, 11 Frostwarnung, 12 Glykol erkannt, 13 Leistungssollwert nicht erreicht,
14 Lebensdauerende Sensor, 15 Bus-Watchdog, 16 kein Differenzdruck, 17 dP-Sollwert nicht erreicht,
18 Mindeststellung aktiv.
Als Stoerung (xFaultActive) gelten die Bits 0, 2, 7, 8, 9, 10, 14 und 15.
Sollwert und Messwerte lassen sich ueber stSig... aufbereiten (Kennlinie, Offset, Grenzwert, Filter, Softwarehand).

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung
1.1.0			27.12.2026		Jens Pasch (pAutomation.io)						Signalaufbereitung ergaenzt (ab PA_Modbus 1.1.0.0)

####################################################################################################################*)
VAR_INPUT
    eOverride       : E_BelimoValveOverride := E_BelimoValveOverride.NONE;
    eCommand        : E_BelimoValveCommand := E_BelimoValveCommand.NONE;
    xWriteDeltaT    : BOOL := FALSE;      // TRUE: rSetpointDeltaT bei Aenderung schreiben (Register 40)
    rSetpointDeltaT : REAL;               // Sollwert Spreizung in K (0..55), fuer den dT-Manager
    stConfig        : ST_BelimoEnergyValveCfg;   // schreiben mit Flanke xWriteConfig
    stSigFlow         : PAMB.ST_MbAnaCfg;   // Aufbereitung Durchfluss (gewaehlte Einheit)
    stSigTempRemote   : PAMB.ST_MbAnaCfg;   // Aufbereitung Temperatur 1 (externer Fuehler)
    stSigTempFlowBody : PAMB.ST_MbAnaCfg;   // Aufbereitung Temperatur 2 (Ventilkoerper)
END_VAR
VAR_OUTPUT
    rRelPosition    : REAL;               // Stellung 0..100 % (Register 5)
    rAbsPosition    : REAL;               // Stellung in Grad (Register 6)
    rRelFlow        : REAL;               // Durchfluss in % von V'nom (Register 7)
    rAbsFlowLs      : REAL;               // Durchfluss in l/s (Register 8)
    rAbsFlow        : REAL;               // Durchfluss, gewaehlte Einheit (Register 10/11)
    rAnalogSetpoint : REAL;               // analoger Sollwert in % (Register 12)
    uiSensor1       : UINT;               // Sensor 1 in mV, Ohm bzw. 0/1 (Register 13)
    rSensor1TempC   : REAL;               // Sensor 1 als Temperatur in Grad C (Register 14)
    rTempRemote     : REAL;               // Temperatur 1 (externer Fuehler) in Grad C (Register 20)
    rTempFlowBody   : REAL;               // Temperatur 2 (Ventilkoerper) in Grad C (Register 22)
    rDeltaT         : REAL;               // Spreizung in K (Register 24)
    rGlycol         : REAL;               // Glykolanteil in % (Register 26)
    rRelPower       : REAL;               // Leistung in % von P'max (Register 27)
    rPowerCoolingKW : REAL;               // Kuehlleistung in kW (Register 28/29)
    rPowerHeatingKW : REAL;               // Heizleistung in kW (Register 34/35)
    rPowerCooling   : REAL;               // Kuehlleistung, gewaehlte Einheit (Register 32/33)
    rPowerHeating   : REAL;               // Heizleistung, gewaehlte Einheit (Register 38/39)
    rDeltaTSetpointAct : REAL;            // gelesener Sollwert Spreizung in K (Register 40)
    rPressure       : REAL;               // Differenzdruck, gewaehlte Einheit (Register 48/49)
    rVolumeM3       : REAL;               // Volumenzaehler in m3 (Register 60/61)
    udiEnergyCoolingKWh : UDINT;          // Kaelteenergie in kWh (Register 66/67)
    udiEnergyHeatingKWh : UDINT;          // Waermeenergie in kWh (Register 72/73)
    rNomFlowLs      : REAL;               // V'nom in l/s (Register 111)
    rNomFlow        : REAL;               // V'nom, gewaehlte Einheit (Register 113/114)
    dwErrorState    : DWORD;              // Register 158/159
    uiDeltaTStatus  : UINT;               // Register 181: 0 nicht gewaehlt, 1 Standby, 2 aktiv, 3/4 Skalierung
    uiDpSensorStatus: UINT;               // Register 182: 0 OK, 1 kein Differenzdruck
    uiDpCtrlStatus  : UINT;               // Register 183: 0 OK, 2 Mindeststellung aktiv
    stConfigActual  : ST_BelimoEnergyValveCfg;
    xLimFlow         : BOOL;   // Grenzwert verletzt: Durchfluss (gewaehlte Einheit)
    xLimTempRemote   : BOOL;   // Grenzwert verletzt: Temperatur 1 (externer Fuehler)
    xLimTempFlowBody : BOOL;   // Grenzwert verletzt: Temperatur 2 (Ventilkoerper)
END_VAR
VAR
    fbOp   : PAMB.FB_MbValue;
    awOp   : ARRAY[1..39] OF WORD;        // Register 1..39
    fbMeter: PAMB.FB_MbValue;
    awMeter: ARRAY[40..77] OF WORD;       // Register 40..77
    fbNom  : PAMB.FB_MbValue;
    awNom  : ARRAY[111..114] OF WORD;     // Register 111..114
    fbErr  : PAMB.FB_MbValue;
    awErr  : ARRAY[158..159] OF WORD;     // Register 158/159
    fbSta  : PAMB.FB_MbValue;
    awSta  : ARRAY[181..183] OF WORD;     // Register 181..183
    fbDt   : PAMB.FB_MbValue;
    uiDtReg: UINT;
    fbSigFlow         : PAMB.FB_MbAnaSignal;
    fbSigTempRemote   : PAMB.FB_MbAnaSignal;
    fbSigTempFlowBody : PAMB.FB_MbAnaSignal;
    rRawFlow          : REAL;   // Durchfluss (gewaehlte Einheit) vor der Aufbereitung
    rRawTempRemote    : REAL;   // Temperatur 1 (externer Fuehler) vor der Aufbereitung
    rRawTempFlowBody  : REAL;   // Temperatur 2 (Ventilkoerper) vor der Aufbereitung
END_VAR

// Geraeteparameter fuer die Basis (Typpruefung, Befehl, Stoermaske, Zwangssteuerung)
eTypeA      := E_BelimoActuatorType.ENERGY_VALVE;
eTypeB      := E_BelimoActuatorType.ENERGY_VALVE;
xCheckType  := TRUE;
xHasCommand := TRUE;
wFaultMask  := 16#C795;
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
CfgSet(8, 122, stConfig.uiSensor1Passive);
CfgSet(9, 148, INT_TO_UINT(stConfig.eFlowUnit));
CfgSet(10, 149, stConfig.uiPowerUnit);
CfgSet(11, 150, INT_TO_UINT(stConfig.eVolumeUnit));
CfgSet(12, 151, stConfig.uiEnergyUnit);
CfgSet(13, 152, stConfig.uiPressureUnit);
CfgSet(14, 166, PctToReg(LIMIT(0.5, stConfig.rPmax, 100.0)));
CfgSet(15, 180, MIN(stConfig.uiDeltaTLimit, 2));

// Basis aufrufen (Service-Register, Konfigurationsablauf, gemeinsame Schreib- und Lesezugriffe)
SUPER^();

// Gelesene Ist-Konfiguration in Anwendereinheiten zurueckrechnen
stConfigActual.rVmin            := UINT_TO_REAL(CfgAct(1)) * 0.01;
stConfigActual.rVmax            := UINT_TO_REAL(CfgAct(2)) * 0.01;
stConfigActual.eBusFail         := UINT_TO_INT(CfgAct(3));
stConfigActual.uiWatchdog       := CfgAct(4);
stConfigActual.eControlMode     := UINT_TO_INT(CfgAct(5));
stConfigActual.eSetpointSource  := UINT_TO_INT(CfgAct(6));
stConfigActual.uiSensor1Type    := CfgAct(7);
stConfigActual.uiSensor1Passive := CfgAct(8);
stConfigActual.eFlowUnit        := UINT_TO_INT(CfgAct(9));
stConfigActual.uiPowerUnit      := CfgAct(10);
stConfigActual.eVolumeUnit      := UINT_TO_INT(CfgAct(11));
stConfigActual.uiEnergyUnit     := CfgAct(12);
stConfigActual.uiPressureUnit   := CfgAct(13);
stConfigActual.rPmax            := UINT_TO_REAL(CfgAct(14)) * 0.01;
stConfigActual.uiDeltaTLimit    := CfgAct(15);

// Register 1..39 lesen (zyklisch)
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
    rSensor1TempC   := RegS16(awOp[14], 0.01);
    rRawTempRemote     := RegS16(awOp[20], 0.01);
    rRawTempFlowBody   := RegS16(awOp[22], 0.01);
    rDeltaT         := RegU16(awOp[24], 0.01);
    rGlycol         := RegU16(awOp[26], 0.01);
    rRelPower       := RegU16(awOp[27], 0.01);
    rPowerCoolingKW := Reg32U(awOp[28], awOp[29], 0.001);
    rPowerCooling   := Reg32U(awOp[32], awOp[33], 0.1);
    rPowerHeatingKW := Reg32U(awOp[34], awOp[35], 0.001);
    rPowerHeating   := Reg32U(awOp[38], awOp[39], 0.1);
END_IF

// Register 40..77 lesen (zyklisch)
fbMeter(
    itfMaster := itfMaster,
    xEnable   := xEnable AND xTypeOk,
    anyValue  := awMeter,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(40),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := T#10S);

// Rohwerte uebernehmen und skalieren
IF fbMeter.udiOkCount > 0 THEN
    rDeltaTSetpointAct  := RegU16(awMeter[40], 0.01);
    rPressure           := Reg32U(awMeter[48], awMeter[49], 0.01);
    rVolumeM3           := Reg32U(awMeter[60], awMeter[61], 0.01);
    udiEnergyCoolingKWh := SHL(WORD_TO_UDINT(awMeter[67]), 16) OR WORD_TO_UDINT(awMeter[66]);
    udiEnergyHeatingKWh := SHL(WORD_TO_UDINT(awMeter[73]), 16) OR WORD_TO_UDINT(awMeter[72]);
END_IF

// Sollwert Spreizung fuer den dT-Manager (Register 40, 0,01 K), nur mit xWriteDeltaT
uiDtReg := REAL_TO_UINT(LIMIT(0.0, rSetpointDeltaT, 55.0) * 100.0);

// Sollwert Spreizung Register 40 schreiben (bei Aenderung)
fbDt(
    itfMaster := itfMaster,
    xEnable   := xEnable AND xTypeOk AND xWriteDeltaT,
    anyValue  := uiDtReg,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(40),
    eDataType := PAMB.E_MbDataType.UINT_,
    eMode     := PAMB.E_MbMode.WRITE_ON_CHANGE,
    xExecute  := xRewrite);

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

// Register 158/159 lesen (zyklisch)
fbErr(
    itfMaster := itfMaster,
    xEnable   := xEnable AND xTypeOk,
    anyValue  := awErr,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(158),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := T#2S);

// Error State 158/159 als 32-Bit-Wert (Bits 16..18 nur hier)
IF fbErr.udiOkCount > 0 AND NOT (awErr[158] = 16#FFFF AND awErr[159] = 16#FFFF) THEN
    dwErrorState := SHL(WORD_TO_DWORD(awErr[159]), 16) OR WORD_TO_DWORD(awErr[158]);
END_IF

// Register 181..183 lesen (zyklisch)
fbSta(
    itfMaster := itfMaster,
    xEnable   := xEnable AND xTypeOk,
    anyValue  := awSta,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(181),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := T#10S);

// Rohwerte uebernehmen und skalieren
IF fbSta.udiOkCount > 0 THEN
    uiDeltaTStatus   := WORD_TO_UINT(awSta[181]);
    uiDpSensorStatus := WORD_TO_UINT(awSta[182]);
    uiDpCtrlStatus   := WORD_TO_UINT(awSta[183]);
END_IF

// Messwerte aufbereiten (Vorgabe: unveraendert)
fbSigFlow(
    rIn         := rRawFlow,
    xValid      := xOnline,
    stCfg       := stSigFlow,
    rOut        => rAbsFlow,
    xLimitAlarm => xLimFlow);
fbSigTempRemote(
    rIn         := rRawTempRemote,
    xValid      := xOnline AND awOp[20] <> 16#FFFF,
    stCfg       := stSigTempRemote,
    rOut        => rTempRemote,
    xLimitAlarm => xLimTempRemote);
fbSigTempFlowBody(
    rIn         := rRawTempFlowBody,
    xValid      := xOnline AND awOp[22] <> 16#FFFF,
    stCfg       := stSigTempFlowBody,
    rOut        => rTempFlowBody,
    xLimitAlarm => xLimTempFlowBody);
xOverrideActive := xOverrideActive
                   OR fbSigFlow.xManualActive
                   OR fbSigTempRemote.xManualActive
                   OR fbSigTempFlowBody.xManualActive;

// Sammelfehler: Kommunikationsfehler dieses Bausteins ergaenzen
xError := xError OR (xEnable AND (fbOp.xError OR fbMeter.xError OR fbNom.xError OR fbErr.xError
                     OR fbSta.xError OR (xWriteDeltaT AND fbDt.xError)));

METHOD GetData : ST_BelimoValveData
// Prozessdaten fuer eine GVL
GetData := GetValveData();
GetData.uiOverride   := INT_TO_UINT(eOverride);
GetData.rRelPosition := rRelPosition;
GetData.rRelFlow     := rRelFlow;
GetData.rAbsFlow     := rAbsFlow;
END_METHOD
END_FUNCTION_BLOCK
