FUNCTION_BLOCK FB_SsLcdShd EXTENDS FB_SsBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_SplusS (Namespace PAMBS), benoetigt PA_Modbus (PAMB)
Baustein:		FB_SsLcdShd
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
PREMASGARD LCD-SHD-Modbus (Displaymodul fuer Druckmessumformer SHD / SHD-SD / SHD 692, S+S Regeltechnik)
Nach S+S-Anleitung 43700. Register-Offsets ab 0, Werkseinstellung Adresse 1, 9600 Baud, 8N1.
  FC 04  0000 Geraetecode, 0001 Eingang [0,001 V], 0002 Druck [0,01 bar], 0003 Druck gemittelt [0,01 bar],
         0004 / 0005 Messbereich Anfang / Ende [0,01 bar], 0006 / 0007 Min / Max im Intervall [0,01 bar],
         0008 Wert in Displayeinheit (Mantisse), 0009 Exponent (-4..+4), 0010 Displayeinheit
Die Displayeinstellungen (4x0021..4x0034) werden am Geraet bzw. mit einem Modbus-Werkzeug gesetzt.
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
    stSigPressure : PAMB.ST_MbAnaCfg;   // Aufbereitung Druck
END_VAR
VAR_OUTPUT
    xOnline : BOOL;                    // Geraet antwortet auf die zyklische Abfrage
    xError  : BOOL;                    // Fehler bei Lesen oder Schreiben
    eError  : PAMB.E_MbError;          // letzter Fehler
END_VAR
VAR_OUTPUT
    iDeviceCode   : INT;    // Geraetecode
    rInputVoltage : REAL;   // Messwert der Eingangsgroesse [V]
    rPressure     : REAL;   // Druck [bar]
    rPressureAvg  : REAL;   // Druck gemittelt [bar]
    rRangeStart   : REAL;   // Beginn Messbereich [bar]
    rRangeEnd     : REAL;   // Ende Messbereich [bar]
    rMin          : REAL;   // Minimalwert im Erfassungszeitraum [bar]
    rMax          : REAL;   // Maximalwert im Erfassungszeitraum [bar]
    rDisplayValue : REAL;   // Wert in der eingestellten Displayeinheit (0008 * 10^0009)
    iDisplayUnit  : INT;    // Displayeinheit (0 bar, 1 kPa, 2 mWC, 3 psi, 4 inWC, 5 atm; 30..35 bei psi-Sensor)
    aiRaw         : ARRAY[0..10] OF INT;   // Rohwerte 0000..0010
    xLimPressure    : BOOL;   // Grenzwert verletzt: Druck
    xOverrideActive : BOOL;   // mindestens ein Signal auf Softwarehand
END_VAR
VAR
    fbIr : PAMB.FB_MbValue;
    i    : INT;
    fbSigPressure : PAMB.FB_MbAnaSignal;
END_VAR
// Registerzaehlung dieses Geraets (Offsets ab 0 laut S+S-Registertabelle)
uiRegBase := 0;

// Anschluesse an die Basis uebergeben und Basis aufrufen (Neusenden bei Wiederkehr, Fehlersammlung)
CopyIn(xEnable := xEnable, iAddrOffset := iAddrOffset, tResend := tResend);
SUPER^();

// Messwerte zyklisch lesen (Input Register, FC 04)
fbIr(itfMaster := itfMaster, xEnable := xEnable, anyValue := aiRaw, byUnitId := byUnitId,
     eArea := PAMB.E_MbArea.INPUT_REGISTER, uiAddress := RegAdr(0), eDataType := PAMB.E_MbDataType.INT_,
     eMode := PAMB.E_MbMode.READ_CYCLIC, tInterval := tInterval);

// Rohwerte skalieren und auf die Ausgaenge legen
iDeviceCode   := aiRaw[0];
rInputVoltage := Scale(aiRaw[1], 0.001);
rPressure     := Scale(aiRaw[2], 0.01);
rPressureAvg  := Scale(aiRaw[3], 0.01);
rRangeStart   := Scale(aiRaw[4], 0.01);
rRangeEnd     := Scale(aiRaw[5], 0.01);
rMin          := Scale(aiRaw[6], 0.01);
rMax          := Scale(aiRaw[7], 0.01);
rDisplayValue := INT_TO_REAL(aiRaw[8]);
IF aiRaw[9] > 0 THEN
    FOR i := 1 TO MIN(aiRaw[9], 4) DO
        rDisplayValue := rDisplayValue * 10.0;
    END_FOR
ELSIF aiRaw[9] < 0 THEN
    FOR i := 1 TO MIN(-aiRaw[9], 4) DO
        rDisplayValue := rDisplayValue / 10.0;
    END_FOR
END_IF
iDisplayUnit := aiRaw[10];

// Fehler aller Wert-Bausteine einsammeln, Online-Status aus der Hauptabfrage, Ausgaenge setzen
SetOnline(fbIr);

// Messwerte aufbereiten (Vorgabe: unveraendert)
fbSigPressure(
    rIn         := rPressure,
    xValid      := xBaseOnline,
    stCfg       := stSigPressure,
    rOut        => rPressure,
    xLimitAlarm => xLimPressure);
xOverrideActive := fbSigPressure.xManualActive;

// Status auf die Ausgaenge legen
xOnline := xBaseOnline; xError := xBaseError; eError := eBaseError;
END_FUNCTION_BLOCK
