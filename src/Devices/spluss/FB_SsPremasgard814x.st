FUNCTION_BLOCK FB_SsPremasgard814x EXTENDS FB_SsBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_SplusS (Namespace PAMBS), benoetigt PA_Modbus (PAMB)
Baustein:		FB_SsPremasgard814x
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
PREMASGARD 8147-Modbus / 8148-Modbus (LCD) (Kanalfuehler Feuchte, Temperatur, Differenzdruck, Volumenstrom, S+S Regeltechnik)
8147 = +-7000 Pa, 8148 = +-500 Pa. Nach S+S-Anleitung 35200.
  FC 04  3x0001..3x0003 Differenzdruck ohne Filter / 1 s / 10 s, 3x0004/05 Temperatur 4 s / 32 s,
         3x0006/07 rel. Feuchte 4 s / 32 s, 3x0010/11 Volumenstrom (High * 10000 + Low),
         3x0012 Taupunkt, 3x0013 abs. Feuchte, 3x0014 Mischungsverhaeltnis, 3x0015 Enthalpie (je 0,1),
         3x0016 Luftdichte (0,001 kg/m3 | 0,1 lb/ft3)
  FC 05  0x0001 Autozero, 0x0002 Einheitensystem
  FC 06/16 4x0023 k-Faktor, 4x0024 Funktionstyp, 4x0025 Autozero-Zeit, 4x0026 Hoehe ueber NN (fluechtig)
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
    eRange        : E_SsDpRange := E_SsDpRange.PA_500;   // 8148 = PA_500, 8147 = PA_7000
    eUnits        : E_SsSwitch := E_SsSwitch.OFF;        // OFF = SI (Default), ON = imperial, KEEP = nicht schreiben
    xAutozero     : BOOL;                                // Flanke: Nullpunktabgleich
    xWriteFlowCfg : BOOL;                                // Volumenstrom-Parameter schreiben
    uiKFactor     : UINT := 2000;                        // 1..2000 (4x0023)
    uiFunctionType: UINT := 1;                           // 1..3 (4x0024)
    uiAutozeroTime: UINT := 15;                          // 15..1440 min (4x0025)
    iAltitude     : INT := 0;                            // -500..5000 m (4x0026)
    stSigDp       : PAMB.ST_MbAnaCfg;   // Aufbereitung Differenzdruck
    stSigTemp     : PAMB.ST_MbAnaCfg;   // Aufbereitung Temperatur
    stSigHumidity : PAMB.ST_MbAnaCfg;   // Aufbereitung relative Feuchte
END_VAR
VAR_OUTPUT
    rDp          : REAL;    // Differenzdruck ohne Filterung [Pa | inWC]
    rDp1s        : REAL;
    rDp10s       : REAL;
    rTemp        : REAL;    // Temperatur, Abtastung 4 s
    rTemp32s     : REAL;
    rHumidity    : REAL;    // rel. Feuchte, Abtastung 4 s
    rHumidity32s : REAL;
    udiVolume    : UDINT;   // Volumenstrom [m3/h | CFM]
    rDewPoint    : REAL;
    rAbsHumidity : REAL;
    rMixingRatio : REAL;
    rEnthalpy    : REAL;
    rAirDensity  : REAL;    // Luftdichte [kg/m3 | lb/ft3]
    aiRaw        : ARRAY[1..16] OF INT;   // Rohwerte 3x0001..3x0016
    xLimDp          : BOOL;   // Grenzwert verletzt: Differenzdruck
    xLimTemp        : BOOL;   // Grenzwert verletzt: Temperatur
    xLimHumidity    : BOOL;   // Grenzwert verletzt: relative Feuchte
    xOverrideActive : BOOL;   // mindestens ein Signal auf Softwarehand
END_VAR
VAR
    fbIr     : PAMB.FB_MbValue;
    fbUnits  : PAMB.FB_MbValue;
    trUnits  : FB_SsTrigger;
    fbAz     : PAMB.FB_MbValue;
    fbFlow   : PAMB.FB_MbValue;
    trFlow   : FB_SsTrigger;
    aiFlow   : ARRAY[1..4] OF INT;
    xUnits   : BOOL;
    fbSigDp       : PAMB.FB_MbAnaSignal;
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
aiFlow[3] := UINT_TO_INT(LIMIT(15, uiAutozeroTime, 1440));
aiFlow[4] := LIMIT(-500, iAltitude, 5000);
trFlow(xRequest := xResend, xBusy := fbFlow.xBusy);
fbFlow(itfMaster := itfMaster, xEnable := xEnable AND xWriteFlowCfg, anyValue := aiFlow, byUnitId := byUnitId,
       eArea := PAMB.E_MbArea.HOLDING_REGISTER, uiAddress := RegAdr(23), eDataType := PAMB.E_MbDataType.INT_,
       eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := trFlow.xExecute);

// Rohwerte skalieren und auf die Ausgaenge legen
rDp          := FC_SsDpScale(aiRaw[1], eRange, xUnits);
rDp1s        := FC_SsDpScale(aiRaw[2], eRange, xUnits);
rDp10s       := FC_SsDpScale(aiRaw[3], eRange, xUnits);
rTemp        := Scale(aiRaw[4], 0.1);
rTemp32s     := Scale(aiRaw[5], 0.1);
rHumidity    := Scale(aiRaw[6], 0.1);
rHumidity32s := Scale(aiRaw[7], 0.1);
udiVolume    := UINT_TO_UDINT(INT_TO_UINT(aiRaw[10])) * 10000 + UINT_TO_UDINT(INT_TO_UINT(aiRaw[11]));
rDewPoint    := Scale(aiRaw[12], 0.1);
rAbsHumidity := Scale(aiRaw[13], 0.1);
rMixingRatio := Scale(aiRaw[14], 0.1);
rEnthalpy    := Scale(aiRaw[15], 0.1);
IF xUnits THEN
    rAirDensity := Scale(aiRaw[16], 0.1);     // lb/ft3 (Anleitung: 312..998 = 31,2..99,8)
ELSE
    rAirDensity := Scale(aiRaw[16], 0.001);   // kg/m3 (500..1600 = 0,500..1,600)
END_IF

// Fehler aller Wert-Bausteine einsammeln, Online-Status aus der Hauptabfrage, Ausgaenge setzen
Track(fbUnits);
Track(fbAz);
Track(fbFlow);
SetOnline(fbIr);

// Messwerte aufbereiten (Vorgabe: unveraendert)
fbSigDp(
    rIn         := rDp,
    xValid      := xBaseOnline,
    stCfg       := stSigDp,
    rOut        => rDp,
    xLimitAlarm => xLimDp);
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
xOverrideActive := fbSigDp.xManualActive
                   OR fbSigTemp.xManualActive
                   OR fbSigHumidity.xManualActive;

// Status auf die Ausgaenge legen
xOnline := xBaseOnline; xError := xBaseError; eError := eBaseError;
END_FUNCTION_BLOCK
