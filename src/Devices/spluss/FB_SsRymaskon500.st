FUNCTION_BLOCK FB_SsRymaskon500 EXTENDS FB_SsBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_SplusS (Namespace PAMBS), benoetigt PA_Modbus (PAMB)
Baustein:		FB_SsRymaskon500
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
RYMASKON 500 Thermostat - Modbus (z. B. 512-MOD-RH, Raumbediengeraet mit Touchscreen, S+S Regeltechnik)
Nach S+S "Registertabellen RYMASKON 500 - Modbus" (MOD6.201, 17.05.2022). Register-Offsets ab 0.
Werkseinstellung: Adresse 1, 9600 Baud, keine Paritaet, 1 Stoppbit.
  FC 02  100 DI1, 101 Relais, 102 Urlaub, 103 Licht, 104 Klima, 105 Reinigung, 106 Displaysperre, 107 Boost,
         108 ECO, 109 Frostschutz, 111 DI2 (RI1 als DI), 112 DI3 (RI2 als DI)
  FC 04  100 Temp. intern, 101 RI1, 102 RI2, 103 aktuelle Solltemperatur, 104 Betriebszustand, 105 Feuchte (RH),
         106 Alarmstatus, 111 Benutzer-Solltemperatur Komfort, 112 Ist-Temp. Hauptregelkreis,
         113 Ist-Temp. Hilfsregelkreis, 114 Aussentemperatur (je 0,1), 200 Firmware
  FC 05  100 OFF-Override, 101 ECO-Override, 102 Change-Over (0 Heizen, 1 Kuehlen)
  FC 06  100..103 Nenn-, ECO-Heiz-, ECO-Kuehl-, Frostschutz-Solltemperatur (0,1), 131 Override Klima,
         132 Override Licht, 133 Override Displaysperre, 136 Override Relais, 164 Override Thermostatbetrieb,
         143 Aussenlufttemperatur vom Bus (0,1, wenn 142 = 1), 412 / 413 Sonnenschutz Hoehe / Lamelle (0..1000)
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
    xWriteSetpoints   : BOOL;           // Solltemperaturen 100..103 schreiben
    rSetpointNominal  : REAL := 21.0;   // Nenn-Solltemperatur
    rSetpointEcoHeat  : REAL := 19.0;   // ECO-Heiz-Solltemperatur
    rSetpointEcoCool  : REAL := 24.0;   // ECO-Kuehl-Solltemperatur
    rSetpointFrost    : REAL := 8.0;    // Frostschutz-Solltemperatur
    xWriteOverrides   : BOOL;           // Override-Register und -Coils schreiben
    xOffOverride      : BOOL;           // Coil 100
    xEcoOverride      : BOOL;           // Coil 101
    xCooling          : BOOL;           // Coil 102 Change-Over: FALSE Heizen, TRUE Kuehlen
    uiOverrideAircon  : UINT;           // 131: 0 kein Override, 1 Klima EIN, 2 Klima AUS
    uiOverrideLight   : UINT;           // 132: 0 kein Override, 1 Licht EIN, 2 Licht AUS
    uiOverrideLock    : UINT;           // 133: 0 kein Override, 1 gesperrt, 2 entsperrt
    uiOverrideRelay   : UINT;           // 136: 0 kein Override, 1 Relais EIN, 2 Relais AUS
    uiOverrideMode    : UINT;           // 164: 0 Komfort, 1 ECO, 2 Frostschutz
    xWriteOutdoorTemp : BOOL;           // Aussentemperatur vom Bus schreiben (Register 142 am Geraet auf 1)
    rOutdoorTemp      : REAL;           // 143
    xWriteSunshade    : BOOL;           // Sonnenschutz schreiben (115 = 2)
    rSunshadeLevel    : REAL;           // 412: 0..100 %
    rSunshadeTilt     : REAL;           // 413: 0..100 %
    stSigTempInternal : PAMB.ST_MbAnaCfg;   // Aufbereitung interner Fuehler
    stSigTempRi1      : PAMB.ST_MbAnaCfg;   // Aufbereitung Fuehler RI1
    stSigTempRi2      : PAMB.ST_MbAnaCfg;   // Aufbereitung Fuehler RI2
    stSigHumidity     : PAMB.ST_MbAnaCfg;   // Aufbereitung relative Feuchte
END_VAR
VAR_OUTPUT
    rTempInternal     : REAL;   // Temperatur interner Sensor
    rTempRi1          : REAL;   // RI1 (NTC10K)
    rTempRi2          : REAL;   // RI2 (NTC10K)
    rSetpointActive   : REAL;   // aktuell berechnete Solltemperatur
    uiOperatingState  : UINT;   // 0 Komfort, 1 ECO, 2 OFF/Frostschutz, 3 Boost
    rHumidity         : REAL;   // rel. Feuchte (Option RH)
    wAlarm            : WORD;   // Bit 0 NTC intern, 1 RI1, 2 RI2, 3 Feuchte, 4 DI1, 6 Zeit verloren
    rSetpointComfort  : REAL;   // Benutzer-Solltemperatur Komfort (Nenn + Verstellung)
    rTempMain         : REAL;   // Ist-Temperatur Hauptregelkreis
    rTempAux          : REAL;   // Ist-Temperatur Hilfsregelkreis / Bodenheizung
    rTempOutdoor      : REAL;   // Aussentemperatur
    uiFirmware        : UINT;
    xDi1, xRelay, xHoliday, xLight, xAircon, xCleaning, xDisplayLocked, xBoost, xEco, xFrost, xDi2, xDi3 : BOOL;
    xLimTempInternal : BOOL;   // Grenzwert verletzt: interner Fuehler
    xLimTempRi1      : BOOL;   // Grenzwert verletzt: Fuehler RI1
    xLimTempRi2      : BOOL;   // Grenzwert verletzt: Fuehler RI2
    xLimHumidity     : BOOL;   // Grenzwert verletzt: relative Feuchte
    xOverrideActive  : BOOL;   // mindestens ein Signal auf Softwarehand
END_VAR
VAR
    fbIrA    : PAMB.FB_MbValue;    // 100..106
    fbIrB    : PAMB.FB_MbValue;    // 111..114
    fbFw     : PAMB.FB_MbValue;    // 200
    fbDi     : PAMB.FB_MbValue;    // 100..112
    aiIrA    : ARRAY[0..6] OF INT;
    aiIrB    : ARRAY[0..3] OF INT;
    axDi     : ARRAY[0..12] OF BOOL;
    fbSp     : PAMB.FB_MbValue;    trSp   : FB_SsTrigger;    auiSp  : ARRAY[0..3] OF UINT;
    afbCoil  : ARRAY[0..2] OF PAMB.FB_MbValue;    atrCoil : ARRAY[0..2] OF FB_SsTrigger;    axCoil : ARRAY[0..2] OF BOOL;
    fbOvr1   : PAMB.FB_MbValue;    trOvr1 : FB_SsTrigger;    auiOvr1 : ARRAY[0..2] OF UINT;   // 131..133
    fbOvr2   : PAMB.FB_MbValue;    trOvr2 : FB_SsTrigger;    // 136
    fbOvr3   : PAMB.FB_MbValue;    trOvr3 : FB_SsTrigger;    // 164
    fbOut    : PAMB.FB_MbValue;    trOut  : FB_SsTrigger;    iOut   : INT;
    fbSun    : PAMB.FB_MbValue;    trSun  : FB_SsTrigger;    auiSun : ARRAY[0..1] OF UINT;
    i        : INT;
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

// Solltemperaturen 100..103
auiSp[0] := REAL_TO_UINT(LIMIT(0.0, rSetpointNominal, 95.0) * 10.0);
auiSp[1] := REAL_TO_UINT(LIMIT(0.0, rSetpointEcoHeat, 95.0) * 10.0);
auiSp[2] := REAL_TO_UINT(LIMIT(0.0, rSetpointEcoCool, 95.0) * 10.0);
auiSp[3] := REAL_TO_UINT(LIMIT(0.0, rSetpointFrost, 95.0) * 10.0);
trSp(xRequest := xResend, xBusy := fbSp.xBusy);
fbSp(itfMaster := itfMaster, xEnable := xEnable AND xWriteSetpoints, anyValue := auiSp, byUnitId := byUnitId,
     eArea := PAMB.E_MbArea.HOLDING_REGISTER, uiAddress := RegAdr(100), eDataType := PAMB.E_MbDataType.UINT_,
     eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := trSp.xExecute);

// Overrides
axCoil[0] := xOffOverride;
axCoil[1] := xEcoOverride;
axCoil[2] := xCooling;
FOR i := 0 TO 2 DO
    atrCoil[i](xRequest := xResend, xBusy := afbCoil[i].xBusy);
    afbCoil[i](itfMaster := itfMaster, xEnable := xEnable AND xWriteOverrides, anyValue := axCoil[i], byUnitId := byUnitId,
               eArea := PAMB.E_MbArea.COIL, uiAddress := RegAdr(INT_TO_UINT(100 + i)), eDataType := PAMB.E_MbDataType.BOOL_,
               eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := atrCoil[i].xExecute);
END_FOR
auiOvr1[0] := uiOverrideAircon;
auiOvr1[1] := uiOverrideLight;
auiOvr1[2] := uiOverrideLock;
trOvr1(xRequest := xResend, xBusy := fbOvr1.xBusy);
fbOvr1(itfMaster := itfMaster, xEnable := xEnable AND xWriteOverrides, anyValue := auiOvr1, byUnitId := byUnitId,
       eArea := PAMB.E_MbArea.HOLDING_REGISTER, uiAddress := RegAdr(131), eDataType := PAMB.E_MbDataType.UINT_,
       eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := trOvr1.xExecute);
trOvr2(xRequest := xResend, xBusy := fbOvr2.xBusy);
fbOvr2(itfMaster := itfMaster, xEnable := xEnable AND xWriteOverrides, anyValue := uiOverrideRelay, byUnitId := byUnitId,
       eArea := PAMB.E_MbArea.HOLDING_REGISTER, uiAddress := RegAdr(136), eDataType := PAMB.E_MbDataType.UINT_,
       eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := trOvr2.xExecute);
trOvr3(xRequest := xResend, xBusy := fbOvr3.xBusy);
fbOvr3(itfMaster := itfMaster, xEnable := xEnable AND xWriteOverrides, anyValue := uiOverrideMode, byUnitId := byUnitId,
       eArea := PAMB.E_MbArea.HOLDING_REGISTER, uiAddress := RegAdr(164), eDataType := PAMB.E_MbDataType.UINT_,
       eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := trOvr3.xExecute);

// Aussentemperatur vom Bus 143
iOut := REAL_TO_INT(LIMIT(-58.0, rOutdoorTemp, 122.0) * 10.0);
trOut(xRequest := xResend, xBusy := fbOut.xBusy);
fbOut(itfMaster := itfMaster, xEnable := xEnable AND xWriteOutdoorTemp, anyValue := iOut, byUnitId := byUnitId,
      eArea := PAMB.E_MbArea.HOLDING_REGISTER, uiAddress := RegAdr(143), eDataType := PAMB.E_MbDataType.INT_,
      eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := trOut.xExecute);

// Sonnenschutz 412..413
auiSun[0] := REAL_TO_UINT(LIMIT(0.0, rSunshadeLevel, 100.0) * 10.0);
auiSun[1] := REAL_TO_UINT(LIMIT(0.0, rSunshadeTilt, 100.0) * 10.0);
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
rSetpointComfort := Scale(aiIrB[0], 0.1);
rTempMain        := Scale(aiIrB[1], 0.1);
rTempAux         := Scale(aiIrB[2], 0.1);
rTempOutdoor     := Scale(aiIrB[3], 0.1);
xDi1 := axDi[0];  xRelay := axDi[1];  xHoliday := axDi[2];  xLight := axDi[3];  xAircon := axDi[4];
xCleaning := axDi[5];  xDisplayLocked := axDi[6];  xBoost := axDi[7];  xEco := axDi[8];  xFrost := axDi[9];
xDi2 := axDi[11];  xDi3 := axDi[12];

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
Track(fbOvr3);
Track(fbOut);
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
