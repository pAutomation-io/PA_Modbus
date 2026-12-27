FUNCTION_BLOCK FB_SsThermasgard EXTENDS FB_SsBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_SplusS (Namespace PAMBS), benoetigt PA_Modbus (PAMB)
Baustein:		FB_SsThermasgard
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
THERMASGARD xx-Modbus-SD / xx-Modbus-T3 / Modbus (Temperaturmessumformer, S+S Regeltechnik)
Gilt fuer ALTM 1, ALTM 2, ATM 2, HFTM, MWTM, RPTM 1, RPTM 2, TM 65 (gleiche Registerbelegung).
Nach S+S-Anleitungen 44700 (xx-Modbus-SD), 36000 (xx-Modbus-T3), 31200 (THERMASGARD MODBUS).
  FC 04  3x0001..3x0003  Temperatur ohne Filter / 1 s / 10 s, Signed 16 Bit, 0,1 Grad
  FC 02  1x0001..1x0002  Fuehlerbruch / Fuehlerkurzschluss
  FC 05  0x0002          Einheitensystem 0 = SI (Grad C), 1 = imperial (Grad F)
Im Fehlerfall liefert der Fuehler 999,9 (Bruch) bzw. -99,9 (Kurzschluss).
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
    eUnits : E_SsSwitch := E_SsSwitch.OFF;   // OFF = SI (Grad C, Default), ON = imperial (Grad F), KEEP = nicht schreiben
    stSigTemp : PAMB.ST_MbAnaCfg;   // Aufbereitung Temperatur
END_VAR
VAR_OUTPUT
    rTemp        : REAL;    // Temperatur ohne Filterung
    rTemp1s      : REAL;    // Temperatur, Filter 1 s
    rTemp10s     : REAL;    // Temperatur, Filter 10 s
    xSensorBreak : BOOL;    // Fuehlerbruch
    xSensorShort : BOOL;    // Fuehlerkurzschluss
    aiRaw        : ARRAY[1..3] OF INT;   // Rohwerte 3x0001..3x0003
    xLimTemp        : BOOL;   // Grenzwert verletzt: Temperatur
    xOverrideActive : BOOL;   // mindestens ein Signal auf Softwarehand
END_VAR
VAR
    fbIr    : PAMB.FB_MbValue;
    fbDi    : PAMB.FB_MbValue;
    fbUnits : PAMB.FB_MbValue;
    trUnits : FB_SsTrigger;
    axDi    : ARRAY[1..2] OF BOOL;
    xUnits  : BOOL;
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

// Rohwerte skalieren und auf die Ausgaenge legen
rTemp    := Scale(aiRaw[1], 0.1);
rTemp1s  := Scale(aiRaw[2], 0.1);
rTemp10s := Scale(aiRaw[3], 0.1);
xSensorBreak := axDi[1];
xSensorShort := axDi[2];

// Fehler aller Wert-Bausteine einsammeln, Online-Status aus der Hauptabfrage, Ausgaenge setzen
Track(fbDi);
Track(fbUnits);
SetOnline(fbIr);

// Messwerte aufbereiten (Vorgabe: unveraendert)
fbSigTemp(
    rIn         := rTemp,
    xValid      := xBaseOnline,
    stCfg       := stSigTemp,
    rOut        => rTemp,
    xLimitAlarm => xLimTemp);
xOverrideActive := fbSigTemp.xManualActive;

// Status auf die Ausgaenge legen
xOnline := xBaseOnline; xError := xBaseError; eError := eBaseError;
END_FUNCTION_BLOCK
