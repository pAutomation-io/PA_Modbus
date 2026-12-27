FUNCTION_BLOCK FB_SsRymaskon700 EXTENDS FB_SsBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_SplusS (Namespace PAMBS), benoetigt PA_Modbus (PAMB)
Baustein:		FB_SsRymaskon700
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
RYMASKON 700 Interface - Modbus (z. B. 712-MOD-RH, Raumbediengeraet mit Touchscreen, Luefter, 2 Sonnenschutzzonen, S+S Regeltechnik)
Nach S+S "Registertabellen RYMASKON 700 - Modbus" (MOD3.102, 31.01.2022). Register-Offsets ab 0.
Werkseinstellung: Adresse 1, 9600 Baud, keine Paritaet, 1 Stoppbit.
  FC 02  100 Digitaleingang, 101 Relais, 103 Licht, 104 Klima, 105 OFF-Modus, 106 Displaysperre,
         107 Party (Boost), 108 ECO, 110 Luefter Automatik
  FC 04  100 Temp. interner Sensor 3, 101 Sensor 1 (RI1), 102 Sensor 2 (RI2), 103 aktuelle Solltemperatur,
         104 Betriebszustand, 105 Feuchte (RH), 106 Alarmstatus, 107 Diskrete Eingaenge als Wort,
         111 Luefterstufe, 112 Betriebsart-Symbol, 113 CO2 [ppm], 200 Firmware
  FC 05  100 OFF-Override, 101 ECO-Override, 103 Party-Override
  FC 06  100 Nenn-Solltemperatur (0,1), 130 Override Klima, 131 Override Licht, 132 Override Displaysperre,
         136 Override Relais, 412..415 Sonnenschutz 1/2 Hoehe und Lamelle (0..1000)
Alle Schreibgruppen sind standardmaessig aus, damit die Bedienung am Geraet erhalten bleibt.
Messwerte lassen sich ueber stSig... aufbereiten (Kennlinie, Offset, Grenzwert, Filter, Softwarehand).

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
    xWriteSetpoint   : BOOL;           // Nenn-Solltemperatur (100) schreiben
    rSetpointNominal : REAL := 21.0;
    xWriteOverrides  : BOOL;           // Override-Register und -Coils schreiben
    xOffOverride     : BOOL;           // Coil 100
    xEcoOverride     : BOOL;           // Coil 101
    xPartyOverride   : BOOL;           // Coil 103
    uiOverrideAircon : UINT;           // 130: 0 Freigabe, 1 EIN, 2 AUS
    uiOverrideLight  : UINT;           // 131: 0 Freigabe, 1 EIN, 2 AUS
    uiOverrideLock   : UINT;           // 132: 0 Freigabe, 1 gesperrt, 2 entsperrt
    uiOverrideRelay  : UINT;           // 136: 0 kein Override, 1 EIN, 2 AUS
    xWriteSunshade   : BOOL;           // Sonnenschutz 1 und 2 schreiben
    rSunshade1Level  : REAL;           // 412: 0..100 %
    rSunshade1Tilt   : REAL;           // 413
    rSunshade2Level  : REAL;           // 414
    rSunshade2Tilt   : REAL;           // 415
    stSigTempInternal : PAMB.ST_MbAnaCfg;   // Aufbereitung interner Fuehler
    stSigTempRi1      : PAMB.ST_MbAnaCfg;   // Aufbereitung Fuehler RI1
    stSigTempRi2      : PAMB.ST_MbAnaCfg;   // Aufbereitung Fuehler RI2
    stSigHumidity     : PAMB.ST_MbAnaCfg;   // Aufbereitung relative Feuchte
END_VAR
VAR_OUTPUT
    rTempInternal    : REAL;   // interner Sensor (Sensor 3)
    rTempRi1         : REAL;   // Sensor 1 (RI1)
    rTempRi2         : REAL;   // Sensor 2 (RI2)
    rSetpointActive  : REAL;   // aktuell berechnete Solltemperatur
    uiOperatingState : UINT;   // 0 Komfort, 1 OFF, 2 Party (Boost)
    rHumidity        : REAL;   // rel. Feuchte (Option RH)
    wAlarm           : WORD;   // Bit 0 NTC intern, 1 RI1, 2 RI2, 3 Feuchte, 4 DI1
    wDiscrete        : WORD;   // Register 107
    uiFanSpeed       : UINT;   // aktuelle Luefterstufe 0..6
    uiModeSymbol     : UINT;   // 0 Auto, 1 Heizen, 2 Kuehlen, 3 Lueften
    uiCo2            : UINT;   // CO2 [ppm] (Option CO2)
    uiFirmware       : UINT;
    xDi, xRelay, xLight, xAircon, xOff, xDisplayLocked, xParty, xEco, xFanAuto : BOOL;
    xLimTempInternal : BOOL;   // Grenzwert verletzt: interner Fuehler
    xLimTempRi1      : BOOL;   // Grenzwert verletzt: Fuehler RI1
    xLimTempRi2      : BOOL;   // Grenzwert verletzt: Fuehler RI2
    xLimHumidity     : BOOL;   // Grenzwert verletzt: relative Feuchte
    xOverrideActive  : BOOL;   // mindestens ein Signal auf Softwarehand
END_VAR
VAR
    fbIrA   : PAMB.FB_MbValue;    // 100..107
    fbIrB   : PAMB.FB_MbValue;    // 111..113
    fbFw    : PAMB.FB_MbValue;    // 200
    fbDi    : PAMB.FB_MbValue;    // 100..110
    aiIrA   : ARRAY[0..7] OF INT;
    aiIrB   : ARRAY[0..2] OF INT;
    axDi    : ARRAY[0..10] OF BOOL;
    fbSp    : PAMB.FB_MbValue;    trSp   : FB_SsTrigger;    uiSp   : UINT;
    afbCoil : ARRAY[0..2] OF PAMB.FB_MbValue;    atrCoil : ARRAY[0..2] OF FB_SsTrigger;    axCoil : ARRAY[0..2] OF BOOL;
    fbOvr1  : PAMB.FB_MbValue;    trOvr1 : FB_SsTrigger;    auiOvr1 : ARRAY[0..2] OF UINT;   // 130..132
    fbOvr2  : PAMB.FB_MbValue;    trOvr2 : FB_SsTrigger;    // 136
    fbSun   : PAMB.FB_MbValue;    trSun  : FB_SsTrigger;    auiSun : ARRAY[0..3] OF UINT;
    auiCoilReg : ARRAY[0..2] OF UINT := [100, 101, 103];
    i       : INT;
    fbSigTempInternal : PAMB.FB_MbAnaSignal;
    fbSigTempRi1      : PAMB.FB_MbAnaSignal;
    fbSigTempRi2      : PAMB.FB_MbAnaSignal;
    fbSigHumidity     : PAMB.FB_MbAnaSignal;
END_VAR
// Registerzaehlung dieses Geraets (Offsets ab 0 laut S+S-Registertabelle)
uiRegBase := 0;

// Anschluesse an die Basis uebergeben und Basis aufrufen (Neusenden bei Wiederkehr, Fehlersammlung)
CopyIn(xEnable := xEnable, iAddrOffset := iAddrOffset, tResend := tResend);
SUPER^();

// Messwerte zyklisch lesen (Input Register, FC 04)
fbIrA(itfMaster := itfMaster, xEnable := xEnable, anyValue := aiIrA, byUnitId := byUnitId,
      eArea := PAMB.E_MbArea.INPUT_REGISTER, uiAddress := RegAdr(100), eDataType := PAMB.E_MbDataType.INT_,
      eMode := PAMB.E_MbMode.READ_CYCLIC, tInterval := tInterval);
fbIrB(itfMaster := itfMaster, xEnable := xEnable, anyValue := aiIrB, byUnitId := byUnitId,
      eArea := PAMB.E_MbArea.INPUT_REGISTER, uiAddress := RegAdr(111), eDataType := PAMB.E_MbDataType.INT_,
      eMode := PAMB.E_MbMode.READ_CYCLIC, tInterval := tInterval);

// Firmware selten lesen
fbFw(itfMaster := itfMaster, xEnable := xEnable, anyValue := uiFirmware, byUnitId := byUnitId,
     eArea := PAMB.E_MbArea.INPUT_REGISTER, uiAddress := RegAdr(200), eDataType := PAMB.E_MbDataType.UINT_,
     eMode := PAMB.E_MbMode.READ_CYCLIC, tInterval := T#60S);

// Zustaende zyklisch lesen (Discrete Inputs, FC 02)
fbDi(itfMaster := itfMaster, xEnable := xEnable, anyValue := axDi, byUnitId := byUnitId,
     eArea := PAMB.E_MbArea.DISCRETE_INPUT, uiAddress := RegAdr(100), eDataType := PAMB.E_MbDataType.BOOL_,
     eMode := PAMB.E_MbMode.READ_CYCLIC, tInterval := tInterval);

// Solltemperaturen in 0,1 Grad umrechnen und schreiben (nur mit Freigabe)
uiSp := REAL_TO_UINT(LIMIT(0.0, rSetpointNominal, 95.0) * 10.0);
trSp(xRequest := xResend, xBusy := fbSp.xBusy);
fbSp(itfMaster := itfMaster, xEnable := xEnable AND xWriteSetpoint, anyValue := uiSp, byUnitId := byUnitId,
     eArea := PAMB.E_MbArea.HOLDING_REGISTER, uiAddress := RegAdr(100), eDataType := PAMB.E_MbDataType.UINT_,
     eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := trSp.xExecute);

// Overrides: Coils und Override-Register schreiben (nur mit Freigabe)
axCoil[0] := xOffOverride;
axCoil[1] := xEcoOverride;
axCoil[2] := xPartyOverride;
FOR i := 0 TO 2 DO
    atrCoil[i](xRequest := xResend, xBusy := afbCoil[i].xBusy);
    afbCoil[i](itfMaster := itfMaster, xEnable := xEnable AND xWriteOverrides, anyValue := axCoil[i], byUnitId := byUnitId,
               eArea := PAMB.E_MbArea.COIL, uiAddress := RegAdr(auiCoilReg[i]), eDataType := PAMB.E_MbDataType.BOOL_,
               eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := atrCoil[i].xExecute);
END_FOR
auiOvr1[0] := uiOverrideAircon;
auiOvr1[1] := uiOverrideLight;
auiOvr1[2] := uiOverrideLock;
trOvr1(xRequest := xResend, xBusy := fbOvr1.xBusy);
fbOvr1(itfMaster := itfMaster, xEnable := xEnable AND xWriteOverrides, anyValue := auiOvr1, byUnitId := byUnitId,
       eArea := PAMB.E_MbArea.HOLDING_REGISTER, uiAddress := RegAdr(130), eDataType := PAMB.E_MbDataType.UINT_,
       eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := trOvr1.xExecute);
trOvr2(xRequest := xResend, xBusy := fbOvr2.xBusy);
fbOvr2(itfMaster := itfMaster, xEnable := xEnable AND xWriteOverrides, anyValue := uiOverrideRelay, byUnitId := byUnitId,
       eArea := PAMB.E_MbArea.HOLDING_REGISTER, uiAddress := RegAdr(136), eDataType := PAMB.E_MbDataType.UINT_,
       eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := trOvr2.xExecute);

// Sonnenschutz Hoehe/Lamelle in 0,1 % schreiben (nur mit Freigabe)
auiSun[0] := REAL_TO_UINT(LIMIT(0.0, rSunshade1Level, 100.0) * 10.0);
auiSun[1] := REAL_TO_UINT(LIMIT(0.0, rSunshade1Tilt, 100.0) * 10.0);
auiSun[2] := REAL_TO_UINT(LIMIT(0.0, rSunshade2Level, 100.0) * 10.0);
auiSun[3] := REAL_TO_UINT(LIMIT(0.0, rSunshade2Tilt, 100.0) * 10.0);
trSun(xRequest := xResend, xBusy := fbSun.xBusy);
fbSun(itfMaster := itfMaster, xEnable := xEnable AND xWriteSunshade, anyValue := auiSun, byUnitId := byUnitId,
      eArea := PAMB.E_MbArea.HOLDING_REGISTER, uiAddress := RegAdr(412), eDataType := PAMB.E_MbDataType.UINT_,
      eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := trSun.xExecute);

// Rohwerte skalieren und auf die Ausgaenge legen
rTempInternal    := Scale(aiIrA[0], 0.1);
rTempRi1         := Scale(aiIrA[1], 0.1);
rTempRi2         := Scale(aiIrA[2], 0.1);
rSetpointActive  := Scale(aiIrA[3], 0.1);
uiOperatingState := INT_TO_UINT(aiIrA[4]);
rHumidity        := Scale(aiIrA[5], 0.1);
wAlarm           := INT_TO_WORD(aiIrA[6]);
wDiscrete        := INT_TO_WORD(aiIrA[7]);
uiFanSpeed       := INT_TO_UINT(aiIrB[0]);
uiModeSymbol     := INT_TO_UINT(aiIrB[1]);
uiCo2            := INT_TO_UINT(aiIrB[2]);
xDi := axDi[0];  xRelay := axDi[1];  xLight := axDi[3];  xAircon := axDi[4];  xOff := axDi[5];
xDisplayLocked := axDi[6];  xParty := axDi[7];  xEco := axDi[8];  xFanAuto := axDi[10];

// Fehler aller Wert-Bausteine einsammeln, Online-Status aus der Hauptabfrage, Ausgaenge setzen
Track(fbIrB);
Track(fbFw);
Track(fbDi);
Track(fbSp);
FOR i := 0 TO 2 DO
    Track(afbCoil[i]);
END_FOR
Track(fbOvr1);
Track(fbOvr2);
Track(fbSun);
SetOnline(fbIrA);

// Messwerte aufbereiten (Vorgabe: unveraendert)
fbSigTempInternal(
    rIn         := rTempInternal,
    xValid      := xBaseOnline,
    stCfg       := stSigTempInternal,
    rOut        => rTempInternal,
    xLimitAlarm => xLimTempInternal);
fbSigTempRi1(
    rIn         := rTempRi1,
    xValid      := xBaseOnline,
    stCfg       := stSigTempRi1,
    rOut        => rTempRi1,
    xLimitAlarm => xLimTempRi1);
fbSigTempRi2(
    rIn         := rTempRi2,
    xValid      := xBaseOnline,
    stCfg       := stSigTempRi2,
    rOut        => rTempRi2,
    xLimitAlarm => xLimTempRi2);
fbSigHumidity(
    rIn         := rHumidity,
    xValid      := xBaseOnline,
    stCfg       := stSigHumidity,
    rOut        => rHumidity,
    xLimitAlarm => xLimHumidity);
xOverrideActive := fbSigTempInternal.xManualActive
                   OR fbSigTempRi1.xManualActive
                   OR fbSigTempRi2.xManualActive
                   OR fbSigHumidity.xManualActive;

// Status auf die Ausgaenge legen
xOnline := xBaseOnline; xError := xBaseError; eError := eBaseError;
END_FUNCTION_BLOCK
