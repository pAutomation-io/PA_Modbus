FUNCTION_BLOCK FB_SsHygrasgard EXTENDS FB_SsBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_SplusS (Namespace PAMBS), benoetigt PA_Modbus (PAMB)
Baustein:		FB_SsHygrasgard
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
HYGRASGARD xx-Modbus-SD / xx-Modbus-T3 / Modbus (Feuchte- und Temperaturfuehler, S+S Regeltechnik)
Gilt fuer AFTF, KFTF, KFTF 20, RPFTF, RPFTF 20, TW, TW extern, VFTF (gleiche Registerbelegung).
Nach S+S-Anleitungen 44800 (xx-Modbus-SD), 35900 (xx-Modbus-T3), 31800 (HYGRASGARD MODBUS).
  FC 04  3x0001..3x0008  Temperatur 4 s / 32 s, rel. Feuchte 4 s / 32 s, Taupunkt, absolute Feuchte,
                         Mischungsverhaeltnis, Enthalpie (alle Signed 16 Bit, 0,1)
  FC 05  0x0002          Einheitensystem 0 = SI, 1 = imperial
TW (Taupunktwaechter): rHumidity ist die relative Feuchte am Fuehlerkopf (Betauung).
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
    eUnits : E_SsSwitch := E_SsSwitch.OFF;   // OFF = SI (Default), ON = imperial, KEEP = nicht schreiben
    stSigTemp     : PAMB.ST_MbAnaCfg;   // Aufbereitung Temperatur
    stSigHumidity : PAMB.ST_MbAnaCfg;   // Aufbereitung relative Feuchte
END_VAR
VAR_OUTPUT
    rTemp          : REAL;   // Temperatur, Abtastung 4 s         [Grad C | Grad F]
    rTemp32s       : REAL;   // Temperatur, Filter 32 s
    rHumidity      : REAL;   // relative Feuchte, Abtastung 4 s   [% rF]
    rHumidity32s   : REAL;   // relative Feuchte, Filter 32 s
    rDewPoint      : REAL;   // Taupunkt                          [Grad C | Grad F]
    rAbsHumidity   : REAL;   // absolute Feuchte                  [g/m3 | gr/ft3]
    rMixingRatio   : REAL;   // Mischungsverhaeltnis              [g/kg | gr/lb]
    rEnthalpy      : REAL;   // Enthalpie                         [kJ/kg | Btu/lb]
    aiRaw          : ARRAY[1..8] OF INT;    // Rohwerte 3x0001..3x0008
    xLimTemp        : BOOL;   // Grenzwert verletzt: Temperatur
    xLimHumidity    : BOOL;   // Grenzwert verletzt: relative Feuchte
    xOverrideActive : BOOL;   // mindestens ein Signal auf Softwarehand
END_VAR
VAR
    fbIr    : PAMB.FB_MbValue;
    fbUnits : PAMB.FB_MbValue;
    trUnits : FB_SsTrigger;
    xUnits  : BOOL;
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

// Rohwerte skalieren und auf die Ausgaenge legen
rTemp        := Scale(aiRaw[1], 0.1);
rTemp32s     := Scale(aiRaw[2], 0.1);
rHumidity    := Scale(aiRaw[3], 0.1);
rHumidity32s := Scale(aiRaw[4], 0.1);
rDewPoint    := Scale(aiRaw[5], 0.1);
rAbsHumidity := Scale(aiRaw[6], 0.1);
rMixingRatio := Scale(aiRaw[7], 0.1);
rEnthalpy    := Scale(aiRaw[8], 0.1);

// Fehler aller Wert-Bausteine einsammeln, Online-Status aus der Hauptabfrage, Ausgaenge setzen
Track(fbUnits);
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
