FUNCTION_BLOCK FB_SsPremasgard232x EXTENDS FB_SsBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_SplusS (Namespace PAMBS), benoetigt PA_Modbus (PAMB)
Baustein:		FB_SsPremasgard232x
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
PREMASGARD 2327-Modbus / 2328-Modbus (-T3, LCD) (Druck- und Differenzdruckmessumformer, S+S Regeltechnik)
2327 = +-7000 Pa, 2328 = +-500 Pa. Nach S+S-Anleitung 35800 (232x-Modbus-T3).
  FC 04  3x0001..3x0003  Differenzdruck ohne Filter / 1 s / 10 s (Signed 16 Bit, Aufloesung je Messbereich)
  FC 05  0x0001 Autozero, 0x0002 Einheitensystem 0 = SI (Pa), 1 = imperial (inWC)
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
    eRange    : E_SsDpRange := E_SsDpRange.PA_500;   // 2328 = PA_500, 2327 = PA_7000
    eUnits    : E_SsSwitch := E_SsSwitch.OFF;        // OFF = SI (Default), ON = imperial, KEEP = nicht schreiben
    xAutozero : BOOL;                                // Flanke: Nullpunktabgleich (Schlaeuche vorher abziehen!)
    stSigDp : PAMB.ST_MbAnaCfg;   // Aufbereitung Differenzdruck
END_VAR
VAR_OUTPUT
    rDp    : REAL;   // Differenzdruck ohne Filterung [Pa | inWC]
    rDp1s  : REAL;   // Differenzdruck, Filter 1 s
    rDp10s : REAL;   // Differenzdruck, Filter 10 s
    aiRaw  : ARRAY[1..3] OF INT;
    xLimDp          : BOOL;   // Grenzwert verletzt: Differenzdruck
    xOverrideActive : BOOL;   // mindestens ein Signal auf Softwarehand
END_VAR
VAR
    fbIr    : PAMB.FB_MbValue;
    fbUnits : PAMB.FB_MbValue;
    trUnits : FB_SsTrigger;
    fbAz    : PAMB.FB_MbValue;
    xUnits  : BOOL;
    fbSigDp : PAMB.FB_MbAnaSignal;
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

// Rohwerte skalieren und auf die Ausgaenge legen
rDp    := FC_SsDpScale(aiRaw[1], eRange, xUnits);
rDp1s  := FC_SsDpScale(aiRaw[2], eRange, xUnits);
rDp10s := FC_SsDpScale(aiRaw[3], eRange, xUnits);

// Fehler aller Wert-Bausteine einsammeln, Online-Status aus der Hauptabfrage, Ausgaenge setzen
Track(fbUnits);
Track(fbAz);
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
