FUNCTION_BLOCK FB_SsPremasgard724x EXTENDS FB_SsBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_SplusS (Namespace PAMBS), benoetigt PA_Modbus (PAMB)
Baustein:		FB_SsPremasgard724x
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
PREMASGARD 7245 / 7247 / 7249 (-T, -Q, LCD) - Modbus (Doppel-Drucksensor, 2 Messkanaele, S+S Regeltechnik)
Nach S+S-Anleitung 39000.
  FC 02  1x0001 / 1x0002 Fuehlerbruch / Fuehlerkurzschluss (externer Pt1000, Typ T)
  FC 04  3x0001..3x0003  Differenzdruck Kanal 1 ohne Filter / 1 s / 10 s
         3x0004..3x0006  Differenzdruck Kanal 2 ohne Filter / 1 s / 10 s
         3x0007 / 3x0008 Temperatur Typ T ohne Filter / 10 s (0,1 Grad)
         3x0009 / 3x0010 Volumenstrom Kanal 1 = 3x0009 * 10000 + 3x0010 [m3/h | CFM]
  FC 05  0x0001 Autozero, 0x0002 Einheitensystem
  FC 06/16 4x0023 k-Faktor (1..2000, fluechtig), 4x0024 Funktionstyp (1..3)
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
    eType         : E_SsPrem724xType := E_SsPrem724xType.T7245;
    eUnits        : E_SsSwitch := E_SsSwitch.OFF;   // OFF = SI (Default), ON = imperial, KEEP = nicht schreiben
    xAutozero     : BOOL;                           // Flanke: Nullpunktabgleich
    xWriteFlowCfg : BOOL;                           // k-Faktor und Funktionstyp schreiben
    uiKFactor     : UINT := 2000;                   // 4x0023, im Geraet fluechtig
    uiFunctionType: UINT := 1;                      // 4x0024: 1 Rosenberg/Comefri/Gebhardt/Nicotra, 2 Ziehl-Abegg/EBM, 3 Flaekt Woods
    stSigDp1  : PAMB.ST_MbAnaCfg;   // Aufbereitung Differenzdruck 1
    stSigDp2  : PAMB.ST_MbAnaCfg;   // Aufbereitung Differenzdruck 2
    stSigTemp : PAMB.ST_MbAnaCfg;   // Aufbereitung Temperatur
END_VAR
VAR_OUTPUT
    rDp1         : REAL;    // Kanal 1 ohne Filterung [Pa | inWC]
    rDp1_1s      : REAL;
    rDp1_10s     : REAL;
    rDp2         : REAL;    // Kanal 2 ohne Filterung [Pa | inWC]
    rDp2_1s      : REAL;
    rDp2_10s     : REAL;
    rTemp        : REAL;    // Temperatur externer Pt1000 (Typ T), ohne Filterung
    rTemp10s     : REAL;    // Temperatur, Filter 10 s
    udiVolume    : UDINT;   // Volumenstrom Kanal 1 [m3/h | CFM]
    xSensorBreak : BOOL;    // Fuehlerbruch Pt1000
    xSensorShort : BOOL;    // Fuehlerkurzschluss Pt1000
    aiRaw        : ARRAY[1..10] OF INT;   // Rohwerte 3x0001..3x0010
    xLimDp1         : BOOL;   // Grenzwert verletzt: Differenzdruck 1
    xLimDp2         : BOOL;   // Grenzwert verletzt: Differenzdruck 2
    xLimTemp        : BOOL;   // Grenzwert verletzt: Temperatur
    xOverrideActive : BOOL;   // mindestens ein Signal auf Softwarehand
END_VAR
VAR
    fbIr     : PAMB.FB_MbValue;
    fbDi     : PAMB.FB_MbValue;
    fbUnits  : PAMB.FB_MbValue;
    trUnits  : FB_SsTrigger;
    fbAz     : PAMB.FB_MbValue;
    fbFlow   : PAMB.FB_MbValue;
    trFlow   : FB_SsTrigger;
    axDi     : ARRAY[1..2] OF BOOL;
    aiFlow   : ARRAY[1..2] OF INT;
    eRange1  : E_SsDpRange;
    eRange2  : E_SsDpRange;
    xUnits   : BOOL;
    fbSigDp1  : PAMB.FB_MbAnaSignal;
    fbSigDp2  : PAMB.FB_MbAnaSignal;
    fbSigTemp : PAMB.FB_MbAnaSignal;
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

// Einheitensystem schreiben (Coil, nur wenn nicht KEEP), neu bei Wiederkehr des Geraets
xUnits := eUnits = E_SsSwitch.ON;
trUnits(xRequest := xResend, xBusy := fbUnits.xBusy);
fbUnits(itfMaster := itfMaster, xEnable := xEnable AND eUnits <> E_SsSwitch.KEEP, anyValue := xUnits, byUnitId := byUnitId,
        eArea := PAMB.E_MbArea.COIL, uiAddress := RegAdr(2), eDataType := PAMB.E_MbDataType.BOOL_,
        eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := trUnits.xExecute);

// Befehl: Nullpunktabgleich (Autozero) auf steigende Flanke
fbAz(itfMaster := itfMaster, xEnable := xEnable, anyValue := xTrue, byUnitId := byUnitId,
     eArea := PAMB.E_MbArea.COIL, uiAddress := RegAdr(1), eDataType := PAMB.E_MbDataType.BOOL_,
     eMode := PAMB.E_MbMode.WRITE_TRIGGER, xExecute := xAutozero);

// Volumenstrom-Parameter begrenzen und schreiben (im Geraet fluechtig, daher Neusenden bei Wiederkehr)
aiFlow[1] := UINT_TO_INT(LIMIT(1, uiKFactor, 2000));
aiFlow[2] := UINT_TO_INT(LIMIT(1, uiFunctionType, 3));
trFlow(xRequest := xResend, xBusy := fbFlow.xBusy);
fbFlow(itfMaster := itfMaster, xEnable := xEnable AND xWriteFlowCfg, anyValue := aiFlow, byUnitId := byUnitId,
       eArea := PAMB.E_MbArea.HOLDING_REGISTER, uiAddress := RegAdr(23), eDataType := PAMB.E_MbDataType.INT_,
       eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := trFlow.xExecute);

// Messbereich je Kanal aus dem Geraetetyp
CASE eType OF
E_SsPrem724xType.T7247:
    eRange1 := E_SsDpRange.PA_7000; eRange2 := E_SsDpRange.PA_7000;
E_SsPrem724xType.T7249:
    eRange1 := E_SsDpRange.PA_500;  eRange2 := E_SsDpRange.PA_7000;
ELSE
    eRange1 := E_SsDpRange.PA_500;  eRange2 := E_SsDpRange.PA_500;
END_CASE

// Rohwerte skalieren und auf die Ausgaenge legen
rDp1     := FC_SsDpScale(aiRaw[1], eRange1, xUnits);
rDp1_1s  := FC_SsDpScale(aiRaw[2], eRange1, xUnits);
rDp1_10s := FC_SsDpScale(aiRaw[3], eRange1, xUnits);
rDp2     := FC_SsDpScale(aiRaw[4], eRange2, xUnits);
rDp2_1s  := FC_SsDpScale(aiRaw[5], eRange2, xUnits);
rDp2_10s := FC_SsDpScale(aiRaw[6], eRange2, xUnits);
rTemp    := Scale(aiRaw[7], 0.1);
rTemp10s := Scale(aiRaw[8], 0.1);
udiVolume := UINT_TO_UDINT(INT_TO_UINT(aiRaw[9])) * 10000 + UINT_TO_UDINT(INT_TO_UINT(aiRaw[10]));
xSensorBreak := axDi[1];
xSensorShort := axDi[2];

// Fehler aller Wert-Bausteine einsammeln, Online-Status aus der Hauptabfrage, Ausgaenge setzen
Track(fbDi);
Track(fbUnits);
Track(fbAz);
Track(fbFlow);
SetOnline(fbIr);

// Messwerte aufbereiten (Vorgabe: unveraendert)
fbSigDp1(
    rIn         := rDp1,
    xValid      := xBaseOnline,
    stCfg       := stSigDp1,
    rOut        => rDp1,
    xLimitAlarm => xLimDp1);
fbSigDp2(
    rIn         := rDp2,
    xValid      := xBaseOnline,
    stCfg       := stSigDp2,
    rOut        => rDp2,
    xLimitAlarm => xLimDp2);
fbSigTemp(
    rIn         := rTemp,
    xValid      := xBaseOnline,
    stCfg       := stSigTemp,
    rOut        => rTemp,
    xLimitAlarm => xLimTemp);
xOverrideActive := fbSigDp1.xManualActive
                   OR fbSigDp2.xManualActive
                   OR fbSigTemp.xManualActive;

// Status auf die Ausgaenge legen
xOnline := xBaseOnline; xError := xBaseError; eError := eBaseError;
END_FUNCTION_BLOCK
