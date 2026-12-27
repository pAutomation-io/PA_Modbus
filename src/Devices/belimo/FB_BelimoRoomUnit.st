FUNCTION_BLOCK FB_BelimoRoomUnit EXTENDS FB_BelimoBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_Belimo (Namespace PAMBB), benoetigt PA_Modbus (PAMB)
Baustein:		FB_BelimoRoomUnit
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Belimo Raumbediengeraet P-22RT..-1U00A-2(B) (virtuelles Display) und P-22RT..-1U00D-2
(ePaper-Touchdisplay) mit Modbus RTU.
Grundlage: Belimo Modbus Interface Description "Room Operating Unit", Firmware 2.02.
Messwerte Register 1..8, Sollwerte und Betriebsart Register 11/12, 22/23 und 31..36.
Die Sollwerte werden bei Aenderung geschrieben (Register < 100, nicht im EEPROM).
Am Geraet verstellte Werte zeigen die ...Actual-Ausgaenge.
Raumtemperatur und Feuchte lassen sich ueber stSig... aufbereiten (Kennlinie, Offset, Grenzwert, Filter, Softwarehand).

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung
1.1.0			27.12.2026		Jens Pasch (pAutomation.io)						Signalaufbereitung ergaenzt (ab PA_Modbus 1.1.0.0)

####################################################################################################################*)
VAR_INPUT
    xWriteEnable   : BOOL := TRUE;        // FALSE: nur lesen, keine Sollwerte schreiben
    rTempSetpoint  : REAL := 21.0;        // Reg. 22 Raumsollwert in Grad C (10..45)
    rTempShift     : REAL := 0.0;         // Reg. 36 Sollwertverschiebung in K (-5..5)
    rVentStage     : REAL := 0.0;         // Reg. 23 Lueftungsstufe in % (0..100)
    eOpMode        : E_BelimoRoomOpMode := E_BelimoRoomOpMode.COMFORT;  // Reg. 31
    xVentAuto      : BOOL;                // Reg. 32 Lueftungsstufen automatisch (nur bei Hybridbetrieb Reg. 150)
    uiHeatCool     : UINT;                // Reg. 33 Symbol: 0 keins, 1 Heizen, 2 Kuehlen
    xLocalAdjust   : BOOL := TRUE;        // Reg. 34 Verstellung am Geraet erlaubt
    xWarningIcon   : BOOL;                // Reg. 11 Warnsymbol (wenn Reg. 136 = 1)
    xWindowIcon    : BOOL;                // Reg. 12 Fenstersymbol (wenn Reg. 137 = 1)
    xRewrite       : BOOL;                // Flanke: alle Sollwerte erneut senden
    stConfig       : ST_BelimoRoomUnitCfg;  // schreiben mit Flanke xWriteConfig
    stSigRoomTemp : PAMB.ST_MbAnaCfg;   // Aufbereitung Raumtemperatur
    stSigHumidity : PAMB.ST_MbAnaCfg;   // Aufbereitung relative Feuchte
END_VAR
VAR_OUTPUT
    rRoomTemp       : REAL;               // Raumtemperatur in Grad C
    rHumidity       : REAL;               // relative Feuchte in %
    uiCo2           : UINT;               // CO2 in ppm (65535 = kein CO2-Fuehler)
    rDewPoint       : REAL;               // Taupunkt in Grad C
    uiAirQuality    : UINT;               // 0 aus, 1 gut, 2 maessig, 3 schlecht
    xDigitalInput   : BOOL;               // Kontakt geschlossen
    rSetpointActual : REAL;               // Raumsollwert im Geraet in Grad C
    rVentActual     : REAL;               // Lueftungsstufe im Geraet in %
    eOpModeActual   : E_BelimoRoomOpMode; // Betriebsart im Geraet
    rShiftActual    : REAL;               // Sollwertverschiebung im Geraet in K
    stConfigActual  : ST_BelimoRoomUnitCfg;
    xLimRoomTemp    : BOOL;   // Grenzwert verletzt: Raumtemperatur
    xLimHumidity    : BOOL;   // Grenzwert verletzt: relative Feuchte
    xOverrideActive : BOOL;   // mindestens ein Signal auf Softwarehand
END_VAR
VAR
    fbMeas   : PAMB.FB_MbValue;
    awMeas   : ARRAY[1..8] OF WORD;       // Register 1..8
    fbSetRd  : PAMB.FB_MbValue;
    awSetRd  : ARRAY[22..23] OF WORD;     // Register 22..23
    fbModeRd : PAMB.FB_MbValue;
    awModeRd : ARRAY[31..36] OF WORD;     // Register 31..36

    fbWrSet  : PAMB.FB_MbValue;
    fbWrVent : PAMB.FB_MbValue;
    fbWrMode : PAMB.FB_MbValue;
    fbWrVAut : PAMB.FB_MbValue;
    fbWrHC   : PAMB.FB_MbValue;
    fbWrLoc  : PAMB.FB_MbValue;
    fbWrShft : PAMB.FB_MbValue;
    fbWrWarn : PAMB.FB_MbValue;
    fbWrWin  : PAMB.FB_MbValue;
    iSet     : INT;
    uiVent   : UINT;
    uiMode   : UINT;
    uiVAut   : UINT;
    uiHC     : UINT;
    uiLoc    : UINT;
    iShift   : INT;
    uiWarn   : UINT;
    uiWin    : UINT;
    xWr      : BOOL;
    fbSigRoomTemp : PAMB.FB_MbAnaSignal;
    fbSigHumidity : PAMB.FB_MbAnaSignal;
    rRawRoomTemp  : REAL;   // Raumtemperatur vor der Aufbereitung
    rRawHumidity  : REAL;   // relative Feuchte vor der Aufbereitung
END_VAR

// Konfigurationsliste: Index, Registernummer, Sollwert. Geschrieben wird nur auf Flanke xWriteConfig
CfgSet(1,  111, INT_TO_UINT(REAL_TO_INT(LIMIT(-15.0, stConfig.rTempOffset, 15.0) * 100.0)));
CfgSet(2,  112, INT_TO_UINT(REAL_TO_INT(LIMIT(-20.0, stConfig.rHumOffset, 20.0) * 100.0)));
CfgSet(3,  113, INT_TO_UINT(LIMIT(-500, stConfig.iCo2Offset, 500)));
CfgSet(4,  116, LIMIT(600, stConfig.uiCo2LimitGood, 1249));
CfgSet(5,  117, LIMIT(1250, stConfig.uiCo2LimitMedium, 2000));
CfgSet(6,  118, BOOL_TO_UINT(stConfig.xAirQualityLed));
CfgSet(7,  131, stConfig.uiDisplayDark);
CfgSet(8,  132, BOOL_TO_UINT(stConfig.xShowTemp));
CfgSet(9,  133, BOOL_TO_UINT(stConfig.xShowHumidity));
CfgSet(10, 134, BOOL_TO_UINT(stConfig.xShowCo2));
CfgSet(11, 135, BOOL_TO_UINT(stConfig.xShowHeatCool));
CfgSet(12, 136, stConfig.uiWarningIconFn);
CfgSet(13, 137, stConfig.uiWindowIconFn);
CfgSet(14, 138, stConfig.uiBigTempMode);
CfgSet(15, 139, BOOL_TO_UINT(stConfig.xShowVentStages));
CfgSet(16, 140, stConfig.uiEcoButton);
CfgSet(17, 141, BOOL_TO_UINT(stConfig.xBoostButton));
CfgSet(18, 142, stConfig.uiOnOffButton);
CfgSet(19, 143, LIMIT(60, stConfig.uiBoostDuration, 3600));
CfgSet(20, 146, stConfig.uiSetpointType);
CfgSet(21, 147, REAL_TO_UINT(LIMIT(15.0, stConfig.rDefaultSetpoint, 35.0) * 100.0));
CfgSet(22, 148, MIN(stConfig.uiAdjustRange, 10));
CfgSet(23, 149, stConfig.uiVentStages);
CfgSet(24, 150, stConfig.uiVentCtrlMode);

// Basis aufrufen (Service-Register, Konfigurationsablauf, gemeinsame Schreib- und Lesezugriffe)
SUPER^();

// Gelesene Ist-Konfiguration in Anwendereinheiten zurueckrechnen
stConfigActual.rTempOffset      := INT_TO_REAL(UINT_TO_INT(CfgAct(1))) * 0.01;
stConfigActual.rHumOffset       := INT_TO_REAL(UINT_TO_INT(CfgAct(2))) * 0.01;
stConfigActual.iCo2Offset       := UINT_TO_INT(CfgAct(3));
stConfigActual.uiCo2LimitGood   := CfgAct(4);
stConfigActual.uiCo2LimitMedium := CfgAct(5);
stConfigActual.xAirQualityLed   := CfgAct(6) = 1;
stConfigActual.uiDisplayDark    := CfgAct(7);
stConfigActual.xShowTemp        := CfgAct(8) = 1;
stConfigActual.xShowHumidity    := CfgAct(9) = 1;
stConfigActual.xShowCo2         := CfgAct(10) = 1;
stConfigActual.xShowHeatCool    := CfgAct(11) = 1;
stConfigActual.uiWarningIconFn  := CfgAct(12);
stConfigActual.uiWindowIconFn   := CfgAct(13);
stConfigActual.uiBigTempMode    := CfgAct(14);
stConfigActual.xShowVentStages  := CfgAct(15) = 1;
stConfigActual.uiEcoButton      := CfgAct(16);
stConfigActual.xBoostButton     := CfgAct(17) = 1;
stConfigActual.uiOnOffButton    := CfgAct(18);
stConfigActual.uiBoostDuration  := CfgAct(19);
stConfigActual.uiSetpointType   := CfgAct(20);
stConfigActual.rDefaultSetpoint := UINT_TO_REAL(CfgAct(21)) * 0.01;
stConfigActual.uiAdjustRange    := CfgAct(22);
stConfigActual.uiVentStages     := CfgAct(23);
stConfigActual.uiVentCtrlMode   := CfgAct(24);

// ---- Messwerte ----
fbMeas(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := awMeas,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(1),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := tInterval);

// Rohwerte uebernehmen und skalieren
IF fbMeas.udiOkCount > 0 THEN
    rRawRoomTemp     := INT_TO_REAL(WORD_TO_INT(awMeas[1])) * 0.01;
    rRawHumidity     := RegToPct(awMeas[3]);
    uiCo2         := WORD_TO_UINT(awMeas[4]);
    rDewPoint     := INT_TO_REAL(WORD_TO_INT(awMeas[5])) * 0.01;
    uiAirQuality  := WORD_TO_UINT(awMeas[7]);
    xDigitalInput := awMeas[8] = 1;
END_IF

// Register 22..23 lesen (zyklisch)
fbSetRd(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := awSetRd,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(22),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := tInterval);

// Rohwerte uebernehmen und skalieren
IF fbSetRd.udiOkCount > 0 THEN
    rSetpointActual := INT_TO_REAL(WORD_TO_INT(awSetRd[22])) * 0.01;
    rVentActual     := RegToPct(awSetRd[23]);
END_IF

// Register 31..36 lesen (zyklisch)
fbModeRd(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := awModeRd,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(31),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := tInterval);

// Rohwerte uebernehmen und skalieren
IF fbModeRd.udiOkCount > 0 THEN
    eOpModeActual := WORD_TO_INT(awModeRd[31]);
    rShiftActual  := INT_TO_REAL(WORD_TO_INT(awModeRd[36])) * 0.01;
END_IF

// ---- Sollwerte schreiben (bei Aenderung) ----
xWr := xEnable AND xWriteEnable AND xOnline;

// Sollwerte in Registerwerte umrechnen und begrenzen
iSet   := REAL_TO_INT(LIMIT(10.0, rTempSetpoint, 45.0) * 100.0);
uiVent := PctToReg(rVentStage);
uiMode := INT_TO_UINT(eOpMode);
uiVAut := BOOL_TO_UINT(xVentAuto);
uiHC   := MIN(uiHeatCool, 2);
uiLoc  := BOOL_TO_UINT(xLocalAdjust);
iShift := REAL_TO_INT(LIMIT(-5.0, rTempShift, 5.0) * 100.0);
uiWarn := BOOL_TO_UINT(xWarningIcon);
uiWin  := BOOL_TO_UINT(xWindowIcon);

// Raumsollwert Register 22 schreiben (bei Aenderung)
fbWrSet(
    itfMaster := itfMaster,
    xEnable   := xWr,
    anyValue  := iSet,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(22),
    eDataType := PAMB.E_MbDataType.INT_,
    eMode     := PAMB.E_MbMode.WRITE_ON_CHANGE,
    xExecute  := xRewrite);

// Lueftungsstufe Register 23 schreiben (bei Aenderung)
fbWrVent(
    itfMaster := itfMaster,
    xEnable   := xWr,
    anyValue  := uiVent,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(23),
    eDataType := PAMB.E_MbDataType.UINT_,
    eMode     := PAMB.E_MbMode.WRITE_ON_CHANGE,
    xExecute  := xRewrite);

// Betriebsart Register 31 schreiben (bei Aenderung)
fbWrMode(
    itfMaster := itfMaster,
    xEnable   := xWr,
    anyValue  := uiMode,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(31),
    eDataType := PAMB.E_MbDataType.UINT_,
    eMode     := PAMB.E_MbMode.WRITE_ON_CHANGE,
    xExecute  := xRewrite);

// Lueftung Automatik Register 32 schreiben (bei Aenderung)
fbWrVAut(
    itfMaster := itfMaster,
    xEnable   := xWr,
    anyValue  := uiVAut,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(32),
    eDataType := PAMB.E_MbDataType.UINT_,
    eMode     := PAMB.E_MbMode.WRITE_ON_CHANGE,
    xExecute  := xRewrite);

// Heizen/Kuehlen Register 33 schreiben (bei Aenderung)
fbWrHC(
    itfMaster := itfMaster,
    xEnable   := xWr,
    anyValue  := uiHC,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(33),
    eDataType := PAMB.E_MbDataType.UINT_,
    eMode     := PAMB.E_MbMode.WRITE_ON_CHANGE,
    xExecute  := xRewrite);

// Lokale Verstellung Register 34 schreiben (bei Aenderung)
fbWrLoc(
    itfMaster := itfMaster,
    xEnable   := xWr,
    anyValue  := uiLoc,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(34),
    eDataType := PAMB.E_MbDataType.UINT_,
    eMode     := PAMB.E_MbMode.WRITE_ON_CHANGE,
    xExecute  := xRewrite);

// Sollwertverschiebung Register 36 schreiben (bei Aenderung)
fbWrShft(
    itfMaster := itfMaster,
    xEnable   := xWr,
    anyValue  := iShift,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(36),
    eDataType := PAMB.E_MbDataType.INT_,
    eMode     := PAMB.E_MbMode.WRITE_ON_CHANGE,
    xExecute  := xRewrite);

// Warnsymbol Register 11 schreiben (bei Aenderung)
fbWrWarn(
    itfMaster := itfMaster,
    xEnable   := xWr,
    anyValue  := uiWarn,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(11),
    eDataType := PAMB.E_MbDataType.UINT_,
    eMode     := PAMB.E_MbMode.WRITE_ON_CHANGE,
    xExecute  := xRewrite);

// Fenstersymbol Register 12 schreiben (bei Aenderung)
fbWrWin(
    itfMaster := itfMaster,
    xEnable   := xWr,
    anyValue  := uiWin,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(12),
    eDataType := PAMB.E_MbDataType.UINT_,
    eMode     := PAMB.E_MbMode.WRITE_ON_CHANGE,
    xExecute  := xRewrite);

// Messwerte aufbereiten (Vorgabe: unveraendert)
fbSigRoomTemp(
    rIn         := rRawRoomTemp,
    xValid      := xOnline AND awMeas[1] <> 16#FFFF,
    stCfg       := stSigRoomTemp,
    rOut        => rRoomTemp,
    xLimitAlarm => xLimRoomTemp);
fbSigHumidity(
    rIn         := rRawHumidity,
    xValid      := xOnline AND awMeas[3] <> 16#FFFF,
    stCfg       := stSigHumidity,
    rOut        => rHumidity,
    xLimitAlarm => xLimHumidity);
xOverrideActive := fbSigRoomTemp.xManualActive
                   OR fbSigHumidity.xManualActive;

// Sammelfehler: Kommunikationsfehler dieses Bausteins ergaenzen
xError := xError OR (xEnable AND (fbMeas.xError OR fbSetRd.xError OR fbModeRd.xError
          OR fbWrSet.xError OR fbWrVent.xError OR fbWrMode.xError OR fbWrVAut.xError OR fbWrHC.xError
          OR fbWrLoc.xError OR fbWrShft.xError OR fbWrWarn.xError OR fbWrWin.xError));

METHOD GetData : ST_BelimoRoomUnitData
// Prozessdaten fuer eine GVL
GetData.stStatus        := GetStatus();
GetData.rRoomTemp       := rRoomTemp;
GetData.rHumidity       := rHumidity;
GetData.uiCo2           := uiCo2;
GetData.rDewPoint       := rDewPoint;
GetData.uiAirQuality    := uiAirQuality;
GetData.xDigitalInput   := xDigitalInput;
GetData.rSetpointActual := rSetpointActual;
GetData.rVentActual     := rVentActual;
GetData.eOpModeActual   := eOpModeActual;
END_METHOD
END_FUNCTION_BLOCK
