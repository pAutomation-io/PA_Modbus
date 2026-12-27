FUNCTION_BLOCK FB_SsAerasgard EXTENDS FB_SsBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_SplusS (Namespace PAMBS), benoetigt PA_Modbus (PAMB)
Baustein:		FB_SsAerasgard
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
AERASGARD ...-CO2-Modbus (CO2-, Luftqualitaets-, Feuchte- und Temperaturfuehler, S+S Regeltechnik)
Gilt fuer:
  eType = ROOM : RCO2, RLQ-CO2, RFTM-CO2, RFTM-CO2 P, RFTM-LQ-PS-CO2, RFTM-PS          (Anleitung 45800 / 37900)
  eType = DUCT : KCO2, KLQ-CO2, KFTM-LQ-CO2, ACO2, ALQ-CO2, AFTM-LQ-CO2               (Anleitungen 45900 / 39300, 46000 / 39200)
  eType = FSFTM: FSFTM-CO2, FSFTM-CO2 P                                                (Anleitung 35500)
  FC 04  3x0001/02 CO2 4 s / 32 s [ppm], 3x0003/04 VOC 4 s / 32 s [0,1 %], 3x0005/06 Temperatur [0,1 Grad],
         3x0007/08 rel. Feuchte [0,1 %], 3x0009/10 Luftdruck [hPa] (nur DUCT), 3x0011 Potentiometer [0,1 %] (nur Variante P),
         3x0012/13 VOC [ppb] (ROOM, DUCT), 3x0014/15 Feinstaub PM [ug/m3] (ROOM, Variante PS)
  FC 05  0x0001 Autozero CO2, 0x0002 Autozero VOC, 0x0003 automatische Kalibrierung CO2,
         0x0005..0x0007 VOC-Empfindlichkeit, 0x0008 LCD-Beleuchtung (ROOM), 0x0009 Einheitensystem,
         0x0010 Feinstaub-Partikelgroesse PM2,5 / PM10 (ROOM)
Messgroessen, die die jeweilige Variante nicht hat (z. B. VOC beim RCO2), liefern 0 oder einen festen Wert.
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
    eType           : E_SsAerasgardType := E_SsAerasgardType.ROOM;
    xPotentiometer  : BOOL;                              // Variante P: 3x0011 Potentiometer lesen
    eUnits          : E_SsSwitch := E_SsSwitch.KEEP;     // 0x0009: OFF = SI, ON = imperial (FSFTM: nicht vorhanden)
    eAutoCalCo2     : E_SsSwitch := E_SsSwitch.KEEP;     // 0x0003: automatische CO2-Kalibrierung
    uiVocSensitivity: UINT;                              // 0 = nicht schreiben, 1 = SLOW (0x0005), 2 = NORMAL (0x0006), 3 = FAST (0x0007)
    eBacklight      : E_SsSwitch := E_SsSwitch.KEEP;     // 0x0008 (ROOM mit LCD)
    ePm10           : E_SsSwitch := E_SsSwitch.KEEP;     // 0x0010 (ROOM, PS): OFF = PM2,5, ON = PM10
    xAutozeroCo2    : BOOL;                              // Flanke: Autozero CO2 (0x0001)
    xAutozeroVoc    : BOOL;                              // Flanke: Autozero VOC (0x0002)
    stSigCo2         : PAMB.ST_MbAnaCfg;   // Aufbereitung CO2
    stSigVoc         : PAMB.ST_MbAnaCfg;   // Aufbereitung VOC
    stSigTemp        : PAMB.ST_MbAnaCfg;   // Aufbereitung Temperatur
    stSigHumidity    : PAMB.ST_MbAnaCfg;   // Aufbereitung relative Feuchte
    stSigAirPressure : PAMB.ST_MbAnaCfg;   // Aufbereitung Luftdruck
    stSigPm          : PAMB.ST_MbAnaCfg;   // Aufbereitung Feinstaub
END_VAR
VAR_OUTPUT
    rCo2          : REAL;   // CO2, Abtastung 4 s [ppm]
    rCo2_32s      : REAL;   // CO2, Filter 32 s [ppm]
    rVoc          : REAL;   // VOC, Abtastung 4 s [%]
    rVoc32s       : REAL;   // VOC, Filter 32 s [%]
    rTemp         : REAL;   // Temperatur, Abtastung 4 s [Grad C | Grad F]
    rTemp32s      : REAL;   // Temperatur, Filter 32 s
    rHumidity     : REAL;   // rel. Feuchte, Abtastung 4 s [% rF]
    rHumidity32s  : REAL;   // rel. Feuchte, Filter 32 s
    rAirPressure  : REAL;   // atm. Luftdruck, Abtastung 4 s [hPa] (DUCT)
    rAirPressure32s: REAL;  // atm. Luftdruck, Filter 32 s [hPa] (DUCT)
    rSetpointPot  : REAL;   // Potentiometer 0..100 % (Variante P)
    uiVocPpb      : UINT;   // VOC, Abtastung 4 s [ppb]
    uiVocPpb32s   : UINT;   // VOC, Filter 32 s [ppb]
    rPm           : REAL;   // Feinstaub, Abtastung 4 s [ug/m3] (ROOM, PS)
    rPm32s        : REAL;   // Feinstaub, Filter 32 s [ug/m3]
    aiRaw         : ARRAY[1..15] OF INT;   // Rohwerte 3x0001..3x0015
    xLimCo2         : BOOL;   // Grenzwert verletzt: CO2
    xLimVoc         : BOOL;   // Grenzwert verletzt: VOC
    xLimTemp        : BOOL;   // Grenzwert verletzt: Temperatur
    xLimHumidity    : BOOL;   // Grenzwert verletzt: relative Feuchte
    xLimAirPressure : BOOL;   // Grenzwert verletzt: Luftdruck
    xLimPm          : BOOL;   // Grenzwert verletzt: Feinstaub
    xOverrideActive : BOOL;   // mindestens ein Signal auf Softwarehand
END_VAR
VAR
    fbIr      : PAMB.FB_MbValue;   // 3x0001..3x0008
    fbPress   : PAMB.FB_MbValue;   // 3x0009..3x0010
    fbPot     : PAMB.FB_MbValue;   // 3x0011
    fbVocPpb  : PAMB.FB_MbValue;   // 3x0012..3x0013
    fbPm      : PAMB.FB_MbValue;   // 3x0014..3x0015
    aiBase    : ARRAY[1..8] OF INT;
    aiPress   : ARRAY[1..2] OF INT;
    iPot      : INT;
    auiVoc    : ARRAY[1..2] OF UINT;
    aiPm      : ARRAY[1..2] OF INT;
    fbUnits   : PAMB.FB_MbValue;
    trUnits   : FB_SsTrigger;
    fbAbc     : PAMB.FB_MbValue;
    trAbc     : FB_SsTrigger;
    fbVocSens : PAMB.FB_MbValue;
    trVocSens : FB_SsTrigger;
    fbBl      : PAMB.FB_MbValue;
    trBl      : FB_SsTrigger;
    fbPm10    : PAMB.FB_MbValue;
    trPm10    : FB_SsTrigger;
    fbAzCo2   : PAMB.FB_MbValue;
    fbAzVoc   : PAMB.FB_MbValue;
    xUnits    : BOOL;
    xAbc      : BOOL;
    xBl       : BOOL;
    xPm10     : BOOL;
    xVocSensOk: BOOL;
    uiVocSensLast : UINT;
    i         : INT;
    fbSigCo2         : PAMB.FB_MbAnaSignal;
    fbSigVoc         : PAMB.FB_MbAnaSignal;
    fbSigTemp        : PAMB.FB_MbAnaSignal;
    fbSigHumidity    : PAMB.FB_MbAnaSignal;
    fbSigAirPressure : PAMB.FB_MbAnaSignal;
    fbSigPm          : PAMB.FB_MbAnaSignal;
END_VAR
// Anschluesse an die Basis uebergeben und Basis aufrufen (Neusenden bei Wiederkehr, Fehlersammlung)
CopyIn(xEnable := xEnable, iAddrOffset := iAddrOffset, tResend := tResend);
SUPER^();

// Messwerte zyklisch lesen (Input Register, FC 04)
fbIr(itfMaster := itfMaster, xEnable := xEnable, anyValue := aiBase, byUnitId := byUnitId,
     eArea := PAMB.E_MbArea.INPUT_REGISTER, uiAddress := RegAdr(1), eDataType := PAMB.E_MbDataType.INT_,
     eMode := PAMB.E_MbMode.READ_CYCLIC, tInterval := tInterval);
fbPress(itfMaster := itfMaster, xEnable := xEnable AND eType = E_SsAerasgardType.DUCT, anyValue := aiPress, byUnitId := byUnitId,
        eArea := PAMB.E_MbArea.INPUT_REGISTER, uiAddress := RegAdr(9), eDataType := PAMB.E_MbDataType.INT_,
        eMode := PAMB.E_MbMode.READ_CYCLIC, tInterval := tInterval);
fbPot(itfMaster := itfMaster, xEnable := xEnable AND xPotentiometer AND eType <> E_SsAerasgardType.DUCT, anyValue := iPot,
      byUnitId := byUnitId, eArea := PAMB.E_MbArea.INPUT_REGISTER, uiAddress := RegAdr(11), eDataType := PAMB.E_MbDataType.INT_,
      eMode := PAMB.E_MbMode.READ_CYCLIC, tInterval := tInterval);
fbVocPpb(itfMaster := itfMaster, xEnable := xEnable AND eType <> E_SsAerasgardType.FSFTM, anyValue := auiVoc, byUnitId := byUnitId,
         eArea := PAMB.E_MbArea.INPUT_REGISTER, uiAddress := RegAdr(12), eDataType := PAMB.E_MbDataType.UINT_,
         eMode := PAMB.E_MbMode.READ_CYCLIC, tInterval := tInterval);
fbPm(itfMaster := itfMaster, xEnable := xEnable AND eType = E_SsAerasgardType.ROOM, anyValue := aiPm, byUnitId := byUnitId,
     eArea := PAMB.E_MbArea.INPUT_REGISTER, uiAddress := RegAdr(14), eDataType := PAMB.E_MbDataType.INT_,
     eMode := PAMB.E_MbMode.READ_CYCLIC, tInterval := tInterval);

// Einstellungen (Coils), nur wenn nicht KEEP
xUnits := eUnits = E_SsSwitch.ON;
trUnits(xRequest := xResend, xBusy := fbUnits.xBusy);
fbUnits(itfMaster := itfMaster, xEnable := xEnable AND eUnits <> E_SsSwitch.KEEP, anyValue := xUnits, byUnitId := byUnitId,
        eArea := PAMB.E_MbArea.COIL, uiAddress := RegAdr(9), eDataType := PAMB.E_MbDataType.BOOL_,
        eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := trUnits.xExecute);
xAbc := eAutoCalCo2 = E_SsSwitch.ON;
trAbc(xRequest := xResend, xBusy := fbAbc.xBusy);
fbAbc(itfMaster := itfMaster, xEnable := xEnable AND eAutoCalCo2 <> E_SsSwitch.KEEP, anyValue := xAbc, byUnitId := byUnitId,
      eArea := PAMB.E_MbArea.COIL, uiAddress := RegAdr(3), eDataType := PAMB.E_MbDataType.BOOL_,
      eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := trAbc.xExecute);
xVocSensOk := uiVocSensitivity >= 1 AND uiVocSensitivity <= 3;
trVocSens(xRequest := xResend OR uiVocSensitivity <> uiVocSensLast, xBusy := fbVocSens.xBusy);   // anderes Coil = neu schreiben
uiVocSensLast := uiVocSensitivity;
fbVocSens(itfMaster := itfMaster, xEnable := xEnable AND xVocSensOk, anyValue := xTrue, byUnitId := byUnitId,
          eArea := PAMB.E_MbArea.COIL, uiAddress := RegAdr(4 + LIMIT(1, uiVocSensitivity, 3)), eDataType := PAMB.E_MbDataType.BOOL_,
          eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := trVocSens.xExecute);
xBl := eBacklight = E_SsSwitch.ON;
trBl(xRequest := xResend, xBusy := fbBl.xBusy);
fbBl(itfMaster := itfMaster, xEnable := xEnable AND eBacklight <> E_SsSwitch.KEEP, anyValue := xBl, byUnitId := byUnitId,
     eArea := PAMB.E_MbArea.COIL, uiAddress := RegAdr(8), eDataType := PAMB.E_MbDataType.BOOL_,
     eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := trBl.xExecute);
xPm10 := ePm10 = E_SsSwitch.ON;
trPm10(xRequest := xResend, xBusy := fbPm10.xBusy);
fbPm10(itfMaster := itfMaster, xEnable := xEnable AND ePm10 <> E_SsSwitch.KEEP, anyValue := xPm10, byUnitId := byUnitId,
       eArea := PAMB.E_MbArea.COIL, uiAddress := RegAdr(10), eDataType := PAMB.E_MbDataType.BOOL_,
       eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := trPm10.xExecute);

// Befehle
fbAzCo2(itfMaster := itfMaster, xEnable := xEnable, anyValue := xTrue, byUnitId := byUnitId,
        eArea := PAMB.E_MbArea.COIL, uiAddress := RegAdr(1), eDataType := PAMB.E_MbDataType.BOOL_,
        eMode := PAMB.E_MbMode.WRITE_TRIGGER, xExecute := xAutozeroCo2);
fbAzVoc(itfMaster := itfMaster, xEnable := xEnable, anyValue := xTrue, byUnitId := byUnitId,
        eArea := PAMB.E_MbArea.COIL, uiAddress := RegAdr(2), eDataType := PAMB.E_MbDataType.BOOL_,
        eMode := PAMB.E_MbMode.WRITE_TRIGGER, xExecute := xAutozeroVoc);

// Rohwerte sammeln und skalieren
FOR i := 1 TO 8 DO
    aiRaw[i] := aiBase[i];
END_FOR
aiRaw[9]  := aiPress[1];
aiRaw[10] := aiPress[2];
aiRaw[11] := iPot;
aiRaw[12] := UINT_TO_INT(auiVoc[1]);
aiRaw[13] := UINT_TO_INT(auiVoc[2]);
aiRaw[14] := aiPm[1];
aiRaw[15] := aiPm[2];

// Rohwerte skalieren und auf die Ausgaenge legen
rCo2            := INT_TO_REAL(aiBase[1]);
rCo2_32s        := INT_TO_REAL(aiBase[2]);
rVoc            := Scale(aiBase[3], 0.1);
rVoc32s         := Scale(aiBase[4], 0.1);
rTemp           := Scale(aiBase[5], 0.1);
rTemp32s        := Scale(aiBase[6], 0.1);
rHumidity       := Scale(aiBase[7], 0.1);
rHumidity32s    := Scale(aiBase[8], 0.1);
rAirPressure    := INT_TO_REAL(aiPress[1]);
rAirPressure32s := INT_TO_REAL(aiPress[2]);
rSetpointPot    := Scale(iPot, 0.1);
uiVocPpb        := auiVoc[1];
uiVocPpb32s     := auiVoc[2];
rPm             := INT_TO_REAL(aiPm[1]);
rPm32s          := INT_TO_REAL(aiPm[2]);

// Fehler aller Wert-Bausteine einsammeln, Online-Status aus der Hauptabfrage, Ausgaenge setzen
Track(fbPress);
Track(fbPot);
Track(fbVocPpb);
Track(fbPm);
Track(fbUnits);
Track(fbAbc);
Track(fbVocSens);
Track(fbBl);
Track(fbPm10);
Track(fbAzCo2);
Track(fbAzVoc);
SetOnline(fbIr);

// Messwerte aufbereiten (Vorgabe: unveraendert)
fbSigCo2(
    rIn         := rCo2,
    xValid      := xBaseOnline,
    stCfg       := stSigCo2,
    rOut        => rCo2,
    xLimitAlarm => xLimCo2);
fbSigVoc(
    rIn         := rVoc,
    xValid      := xBaseOnline,
    stCfg       := stSigVoc,
    rOut        => rVoc,
    xLimitAlarm => xLimVoc);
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
fbSigAirPressure(
    rIn         := rAirPressure,
    xValid      := xBaseOnline,
    stCfg       := stSigAirPressure,
    rOut        => rAirPressure,
    xLimitAlarm => xLimAirPressure);
fbSigPm(
    rIn         := rPm,
    xValid      := xBaseOnline,
    stCfg       := stSigPm,
    rOut        => rPm,
    xLimitAlarm => xLimPm);
xOverrideActive := fbSigCo2.xManualActive
                   OR fbSigVoc.xManualActive
                   OR fbSigTemp.xManualActive
                   OR fbSigHumidity.xManualActive
                   OR fbSigAirPressure.xManualActive
                   OR fbSigPm.xManualActive;

// Status auf die Ausgaenge legen
xOnline := xBaseOnline; xError := xBaseError; eError := eBaseError;
END_FUNCTION_BLOCK
