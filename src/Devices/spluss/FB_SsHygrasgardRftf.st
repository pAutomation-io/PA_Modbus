FUNCTION_BLOCK FB_SsHygrasgardRftf EXTENDS FB_SsBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_SplusS (Namespace PAMBS), benoetigt PA_Modbus (PAMB)
Baustein:		FB_SsHygrasgardRftf
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
HYGRASGARD RFTF-Modbus (Raumbedien-Feuchte/Temperaturfuehler mit Praesenztaster, LEDs, Drehschalter, S+S Regeltechnik)
Varianten: RFTF-Modbus, -P (Potentiometer), -T (Taster), -5L (5 LEDs), -D5 (Drehschalter), LCD.
Nach S+S-Anleitung 32800.
  FC 02  1x0001  Praesenztaster gedrueckt / LED-Status gesetzt (gespeichert)
         1x0002  Praesenztaster freigegeben
         1x0003  Praesenztaster aktueller Zustand
  FC 04  3x0001..3x0010  Temperatur 4 s / 32 s, Feuchte 4 s / 32 s, Sollwert-Poti, Taupunkt, abs. Feuchte,
                         Mischungsverhaeltnis, Enthalpie (Signed 16 Bit, 0,1), Drehschalter (0..4 = Stellung 1..5)
  FC 05  0x0001..0x0005 LED 1..5, 0x0006 LED-Taster-Status setzen/loeschen, 0x0007 LCD-Beleuchtung, 0x0008 Einheitensystem
  FC 06/16 4x0013 Bargraph-Wert (0..1000 = 0..100 %), 4x0014 Bargraph-Modus, 4x0015..4x0019 LED-Modus,
           4x0020..4x0024 LED-Farbe, 4x0040 Helligkeit LCD-Beleuchtung (0..63)
Messwerte lassen sich ueber stSig... aufbereiten (Kennlinie, Offset, Grenzwert, Filter, Softwarehand).
Die im Geraet gefilterten Werte (...1s, ...10s, ...32s) bleiben unveraendert.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung
1.1.0			27.12.2026		Jens Pasch (pAutomation.io)						Signalaufbereitung ergaenzt (ab PA_Modbus 1.1.0.0)

####################################################################################################################*)
VAR_INPUT
    itfMaster   : PAMB.I_MbMaster;     // Kopf (RTU oder TCP-Gateway)
    xEnable     : BOOL := TRUE;
    byUnitId    : BYTE := 1;           // Adresse am DIP-Schalter bzw. im Menue (1..247)
    tInterval   : TIME := T#2S;        // Abfragezyklus der Messwerte
    iAddrOffset : INT := 0;            // Korrektur, falls Werte um ein Register verschoben ankommen (+1 / -1)
    tResend     : TIME := T#10M;       // Schreibwerte zyklisch neu senden, T#0S = nur bei Wiederkehr
END_VAR
VAR_OUTPUT
    xOnline : BOOL;                    // Geraet antwortet auf die zyklische Abfrage
    xError  : BOOL;                    // Fehler bei Lesen oder Schreiben
    eError  : PAMB.E_MbError;          // letzter Fehler
END_VAR
VAR_INPUT
    eUnits       : E_SsSwitch := E_SsSwitch.OFF;    // OFF = SI (Default), ON = imperial, KEEP = nicht schreiben
    xWriteLeds   : BOOL;                            // LEDs, Bargraph, LED-Modus und -Farbe vom Baustein vorgeben
    axLed        : ARRAY[1..5] OF BOOL;             // LED 1..5 ein (0x0001..0x0005)
    uiBarValue   : UINT;                            // Bargraph-Wert 0..1000 = 0..100 % (4x0013)
    uiBarMode    : UINT;                            // Bargraph-Modus 0..4 (4x0014), 0 = LEDs einzeln
    auiLedMode   : ARRAY[1..5] OF UINT;             // LED-Modus 0..5 (4x0015..19): 0 Dauerlicht, 1..4 Blinken, 5 Wechsel mit Taster
    auiLedColor  : ARRAY[1..5] OF UINT;             // LED-Farbe 0..100 (4x0020..24), siehe S+S-Anleitung
    eBacklight   : E_SsSwitch := E_SsSwitch.KEEP;   // LCD-Hintergrundbeleuchtung (0x0007)
    uiBrightness : UINT := 63;                      // Helligkeit 0..63 (4x0040), geschrieben bei eBacklight = ON
    xClearButton : BOOL;                            // Flanke: gespeicherten Taster-/LED-Status loeschen (0x0006 = 0)
    stSigTemp     : PAMB.ST_MbAnaCfg;   // Aufbereitung Temperatur
    stSigHumidity : PAMB.ST_MbAnaCfg;   // Aufbereitung relative Feuchte
END_VAR
VAR_OUTPUT
    rTemp         : REAL;   // Temperatur, Abtastung 4 s
    rTemp32s      : REAL;   // Temperatur, Filter 32 s
    rHumidity     : REAL;   // rel. Feuchte, Abtastung 4 s
    rHumidity32s  : REAL;   // rel. Feuchte, Filter 32 s
    rSetpointPot  : REAL;   // Sollwert-Potentiometer 0..100 %
    rDewPoint     : REAL;   // Taupunkt
    rAbsHumidity  : REAL;   // absolute Feuchte
    rMixingRatio  : REAL;   // Mischungsverhaeltnis
    rEnthalpy     : REAL;   // Enthalpie
    uiRotarySwitch: UINT;   // Drehschalter Stellung 1..5 (0 = nicht gelesen)
    xButtonLatched: BOOL;   // Praesenztaster gedrueckt (gespeichert) bzw. LED-Status gesetzt
    xButtonReleased: BOOL;  // Praesenztaster freigegeben
    xButton       : BOOL;   // Praesenztaster aktuell
    aiRaw         : ARRAY[1..10] OF INT;   // Rohwerte 3x0001..3x0010
    xLimTemp        : BOOL;   // Grenzwert verletzt: Temperatur
    xLimHumidity    : BOOL;   // Grenzwert verletzt: relative Feuchte
    xOverrideActive : BOOL;   // mindestens ein Signal auf Softwarehand
END_VAR
VAR
    fbIr      : PAMB.FB_MbValue;
    fbDi      : PAMB.FB_MbValue;
    fbUnits   : PAMB.FB_MbValue;
    trUnits   : FB_SsTrigger;
    afbLed    : ARRAY[1..5] OF PAMB.FB_MbValue;
    atrLed    : ARRAY[1..5] OF FB_SsTrigger;
    fbBar     : PAMB.FB_MbValue;
    trBar     : FB_SsTrigger;
    fbLedCfg  : PAMB.FB_MbValue;
    trLedCfg  : FB_SsTrigger;
    fbBlOn    : PAMB.FB_MbValue;
    trBlOn    : FB_SsTrigger;
    fbBright  : PAMB.FB_MbValue;
    trBright  : FB_SsTrigger;
    fbClear   : PAMB.FB_MbValue;
    axDi      : ARRAY[1..3] OF BOOL;
    auiBar    : ARRAY[1..2] OF UINT;
    auiLedCfg : ARRAY[1..10] OF UINT;
    xUnits    : BOOL;
    xBlOn     : BOOL;
    xFalse    : BOOL;
    i         : INT;
    fbSigTemp     : PAMB.FB_MbAnaSignal;
    fbSigHumidity : PAMB.FB_MbAnaSignal;
END_VAR
// Anschluesse an die Basis uebergeben und Basis aufrufen (Neusenden bei Wiederkehr, Fehlersammlung)
CopyIn(xEnable := xEnable, iAddrOffset := iAddrOffset, tResend := tResend);
SUPER^();

// Messwerte zyklisch lesen (Input Register, FC 04)
fbIr(itfMaster := itfMaster, xEnable := xEnable, anyValue := aiRaw, byUnitId := byUnitId,
     eArea := PAMB.E_MbArea.INPUT_REGISTER, uiAddress := RegAdr(1), eDataType := PAMB.E_MbDataType.INT_,
     eMode := PAMB.E_MbMode.READ_CYCLIC, tInterval := tInterval);

// Zustaende zyklisch lesen (Discrete Inputs, FC 02)
fbDi(itfMaster := itfMaster, xEnable := xEnable, anyValue := axDi, byUnitId := byUnitId,
     eArea := PAMB.E_MbArea.DISCRETE_INPUT, uiAddress := RegAdr(1), eDataType := PAMB.E_MbDataType.BOOL_,
     eMode := PAMB.E_MbMode.READ_CYCLIC, tInterval := tInterval);

// Einheitensystem 0x0008
xUnits := eUnits = E_SsSwitch.ON;
trUnits(xRequest := xResend, xBusy := fbUnits.xBusy);
fbUnits(itfMaster := itfMaster, xEnable := xEnable AND eUnits <> E_SsSwitch.KEEP, anyValue := xUnits, byUnitId := byUnitId,
        eArea := PAMB.E_MbArea.COIL, uiAddress := RegAdr(8), eDataType := PAMB.E_MbDataType.BOOL_,
        eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := trUnits.xExecute);

// LEDs 0x0001..0x0005 (je Coil ein Telegramm FC 05)
FOR i := 1 TO 5 DO
    atrLed[i](xRequest := xResend, xBusy := afbLed[i].xBusy);
    afbLed[i](itfMaster := itfMaster, xEnable := xEnable AND xWriteLeds, anyValue := axLed[i], byUnitId := byUnitId,
              eArea := PAMB.E_MbArea.COIL, uiAddress := RegAdr(INT_TO_UINT(i)), eDataType := PAMB.E_MbDataType.BOOL_,
              eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := atrLed[i].xExecute);
END_FOR

// Bargraph 4x0013..4x0014
auiBar[1] := uiBarValue;
auiBar[2] := uiBarMode;
trBar(xRequest := xResend, xBusy := fbBar.xBusy);
fbBar(itfMaster := itfMaster, xEnable := xEnable AND xWriteLeds, anyValue := auiBar, byUnitId := byUnitId,
      eArea := PAMB.E_MbArea.HOLDING_REGISTER, uiAddress := RegAdr(13), eDataType := PAMB.E_MbDataType.UINT_,
      eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := trBar.xExecute);

// LED-Modus 4x0015..4x0019 und LED-Farbe 4x0020..4x0024
FOR i := 1 TO 5 DO
    auiLedCfg[i]     := auiLedMode[i];
    auiLedCfg[i + 5] := auiLedColor[i];
END_FOR
trLedCfg(xRequest := xResend, xBusy := fbLedCfg.xBusy);
fbLedCfg(itfMaster := itfMaster, xEnable := xEnable AND xWriteLeds, anyValue := auiLedCfg, byUnitId := byUnitId,
         eArea := PAMB.E_MbArea.HOLDING_REGISTER, uiAddress := RegAdr(15), eDataType := PAMB.E_MbDataType.UINT_,
         eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := trLedCfg.xExecute);

// LCD-Hintergrundbeleuchtung 0x0007 und Helligkeit 4x0040
xBlOn := eBacklight = E_SsSwitch.ON;
trBlOn(xRequest := xResend, xBusy := fbBlOn.xBusy);
fbBlOn(itfMaster := itfMaster, xEnable := xEnable AND eBacklight <> E_SsSwitch.KEEP, anyValue := xBlOn, byUnitId := byUnitId,
       eArea := PAMB.E_MbArea.COIL, uiAddress := RegAdr(7), eDataType := PAMB.E_MbDataType.BOOL_,
       eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := trBlOn.xExecute);
trBright(xRequest := xResend, xBusy := fbBright.xBusy);
fbBright(itfMaster := itfMaster, xEnable := xEnable AND eBacklight = E_SsSwitch.ON, anyValue := uiBrightness, byUnitId := byUnitId,
         eArea := PAMB.E_MbArea.HOLDING_REGISTER, uiAddress := RegAdr(40), eDataType := PAMB.E_MbDataType.UINT_,
         eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := trBright.xExecute);

// Taster-/LED-Status loeschen 0x0006 = 0 (CLEAR)
fbClear(itfMaster := itfMaster, xEnable := xEnable, anyValue := xFalse, byUnitId := byUnitId,
        eArea := PAMB.E_MbArea.COIL, uiAddress := RegAdr(6), eDataType := PAMB.E_MbDataType.BOOL_,
        eMode := PAMB.E_MbMode.WRITE_TRIGGER, xExecute := xClearButton);

// Rohwerte skalieren und auf die Ausgaenge legen
rTemp        := Scale(aiRaw[1], 0.1);
rTemp32s     := Scale(aiRaw[2], 0.1);
rHumidity    := Scale(aiRaw[3], 0.1);
rHumidity32s := Scale(aiRaw[4], 0.1);
rSetpointPot := Scale(aiRaw[5], 0.1);
rDewPoint    := Scale(aiRaw[6], 0.1);
rAbsHumidity := Scale(aiRaw[7], 0.1);
rMixingRatio := Scale(aiRaw[8], 0.1);
rEnthalpy    := Scale(aiRaw[9], 0.1);
IF fbIr.udiOkCount > 0 THEN
    uiRotarySwitch := INT_TO_UINT(aiRaw[10]) + 1;
END_IF
xButtonLatched  := axDi[1];
xButtonReleased := axDi[2];
xButton         := axDi[3];

// Fehler aller Wert-Bausteine einsammeln, Online-Status aus der Hauptabfrage, Ausgaenge setzen
Track(fbDi);
Track(fbUnits);
FOR i := 1 TO 5 DO
    Track(afbLed[i]);
END_FOR
Track(fbBar);
Track(fbLedCfg);
Track(fbBlOn);
Track(fbBright);
Track(fbClear);
SetOnline(fbIr);

// Messwerte aufbereiten (Vorgabe: unveraendert)
fbSigTemp(
    rIn         := rTemp,
    xValid      := xBaseOnline,
    stCfg       := stSigTemp,
    rOut        => rTemp,
    xLimitAlarm => xLimTemp);
fbSigHumidity(
    rIn         := rHumidity,
    xValid      := xBaseOnline,
    stCfg       := stSigHumidity,
    rOut        => rHumidity,
    xLimitAlarm => xLimHumidity);
xOverrideActive := fbSigTemp.xManualActive
                   OR fbSigHumidity.xManualActive;

// Status auf die Ausgaenge legen
xOnline := xBaseOnline; xError := xBaseError; eError := eBaseError;
END_FUNCTION_BLOCK
