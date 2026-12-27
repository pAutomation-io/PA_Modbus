FUNCTION_BLOCK FB_SsPremasgard714x EXTENDS FB_SsBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_SplusS (Namespace PAMBS), benoetigt PA_Modbus (PAMB)
Baustein:		FB_SsPremasgard714x
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
PREMASGARD 7147-Modbus / 7148-Modbus (LCD) (Differenzdruck und Volumenstrom, S+S Regeltechnik)
7147 = +-7000 Pa, 7148 = +-500 Pa. Nach S+S-Anleitung 39400.
  FC 04  3x0001..3x0003  Differenzdruck ohne Filter / 1 s / 10 s (Signed 16 Bit)
         3x0010 / 3x0011 Volumenstrom = 3x0010 * 10000 + 3x0011 [m3/h | CFM]
  FC 05  0x0001 Autozero, 0x0002 Einheitensystem
  FC 06/16 4x0023 k-Faktor (1..2000), 4x0024 Funktionstyp (1..3), 4x0025 Autozero-Zeit (15..1440 min),
           4x0026 Hoehe ueber NN (-500..5000 m). k-Faktor, Autozero-Zeit und Hoehe sind im Geraet fluechtig,
           der Baustein schreibt sie bei jeder Wiederkehr des Geraets neu (xWriteFlowCfg = TRUE).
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
    eRange        : E_SsDpRange := E_SsDpRange.PA_500;   // 7148 = PA_500, 7147 = PA_7000
    eUnits        : E_SsSwitch := E_SsSwitch.OFF;        // OFF = SI (Default), ON = imperial, KEEP = nicht schreiben
    xAutozero     : BOOL;                                // Flanke: Nullpunktabgleich
    xWriteFlowCfg : BOOL;                                // Volumenstrom-Parameter schreiben
    uiKFactor     : UINT := 2000;                        // k-Faktor des Ventilators 1..2000 (4x0023)
    uiFunctionType: UINT := 1;                           // 1 Rosenberg/Comefri/Gebhardt/Nicotra, 2 Ziehl-Abegg/EBM, 3 Flaekt Woods (4x0024)
    uiAutozeroTime: UINT := 15;                          // Autozero-Zeit 15..1440 min (4x0025)
    iAltitude     : INT := 0;                            // Hoehe ueber Meeresspiegel -500..5000 m (4x0026)
    stSigDp : PAMB.ST_MbAnaCfg;   // Aufbereitung Differenzdruck
END_VAR
VAR_OUTPUT
    rDp        : REAL;    // Differenzdruck ohne Filterung [Pa | inWC]
    rDp1s      : REAL;    // Differenzdruck, Filter 1 s
    rDp10s     : REAL;    // Differenzdruck, Filter 10 s
    udiVolume  : UDINT;   // Volumenstrom [m3/h | CFM]
    aiRaw      : ARRAY[1..3] OF INT;
    xLimDp          : BOOL;   // Grenzwert verletzt: Differenzdruck
    xOverrideActive : BOOL;   // mindestens ein Signal auf Softwarehand
END_VAR
VAR
    fbIr     : PAMB.FB_MbValue;
    fbVol    : PAMB.FB_MbValue;
    fbUnits  : PAMB.FB_MbValue;
    trUnits  : FB_SsTrigger;
    fbAz     : PAMB.FB_MbValue;
    fbFlow   : PAMB.FB_MbValue;
    trFlow   : FB_SsTrigger;
    auiVol   : ARRAY[1..2] OF UINT;
    aiFlow   : ARRAY[1..4] OF INT;
    xUnits   : BOOL;
    fbSigDp : PAMB.FB_MbAnaSignal;
END_VAR
// Anschluesse an die Basis uebergeben und Basis aufrufen (Neusenden bei Wiederkehr, Fehlersammlung)
CopyIn(xEnable := xEnable, iAddrOffset := iAddrOffset, tResend := tResend);
SUPER^();

// Messwerte zyklisch lesen (Input Register, FC 04)
fbIr(itfMaster := itfMaster, xEnable := xEnable, anyValue := aiRaw, byUnitId := byUnitId,
     eArea := PAMB.E_MbArea.INPUT_REGISTER, uiAddress := RegAdr(1), eDataType := PAMB.E_MbDataType.INT_,
     eMode := PAMB.E_MbMode.READ_CYCLIC, tInterval := tInterval);
fbVol(itfMaster := itfMaster, xEnable := xEnable, anyValue := auiVol, byUnitId := byUnitId,
      eArea := PAMB.E_MbArea.INPUT_REGISTER, uiAddress := RegAdr(10), eDataType := PAMB.E_MbDataType.UINT_,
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
rDp    := FC_SsDpScale(aiRaw[1], eRange, xUnits);
rDp1s  := FC_SsDpScale(aiRaw[2], eRange, xUnits);
rDp10s := FC_SsDpScale(aiRaw[3], eRange, xUnits);
udiVolume := UINT_TO_UDINT(auiVol[1]) * 10000 + UINT_TO_UDINT(auiVol[2]);

// Fehler aller Wert-Bausteine einsammeln, Online-Status aus der Hauptabfrage, Ausgaenge setzen
Track(fbVol);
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
xOverrideActive := fbSigDp.xManualActive;

// Status auf die Ausgaenge legen
xOnline := xBaseOnline; xError := xBaseError; eError := eBaseError;
END_FUNCTION_BLOCK
