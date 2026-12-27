FUNCTION_BLOCK FB_Romod8AO EXTENDS FB_RomodBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_Romutec (Namespace PAMBR), benoetigt PA_Modbus (PAMB)
Baustein:		FB_Romod8AO
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
romod 8AO (5208): 8 Analogausgaenge 0..10 V mit Handschaltern und Potis.
R521..R528 Sollwert (0..1000 = 0..10 V), R511..R518 Istwert, R152 Schalter AUTO, R161..R168 Potis.
Kanaele lassen sich in der Steuerung ueber astAo aufbereiten (Kennlinie, Offset, Grenzwert, Filter, Softwarehand).

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung
1.1.0			27.12.2026		Jens Pasch (pAutomation.io)						Signalaufbereitung ergaenzt (ab PA_Modbus 1.1.0.0)

####################################################################################################################*)
VAR_INPUT
    aiSetpoint : ARRAY[1..8] OF INT;        // 0..1000 = 0..10 V
    xRewrite   : BOOL;                      // Flanke: Sollwerte erneut senden
    stConfig   : ST_Romod8AOCfg;            // schreiben mit Flanke xWriteConfig
    astAo : ARRAY[1..8] OF PAMB.ST_MbAnaCfg;   // Aufbereitung je Kanal, Ergebnis in 0..1000 = 0..10 V
END_VAR
VAR_OUTPUT
    aiActual      : ARRAY[1..8] OF INT;     // Istwert der Ausgaenge (0..1000)
    axSwitchAuto  : ARRAY[1..8] OF BOOL;    // Schalter auf AUTO (sonst Poti aktiv)
    aiPoti        : ARRAY[1..8] OF INT;     // Potistellung 0..1000
    xManualActive : BOOL;
    stConfigActual: ST_Romod8AOCfg;         // im Modul gelesene Konfiguration
    axLimitAlarm    : ARRAY[1..8] OF BOOL;   // Grenzwert verletzt
    xOverrideActive : BOOL;                  // mindestens ein Kanal auf Softwarehand
END_VAR
VAR
    fbSet    : PAMB.FB_MbValue;
    fbAct    : PAMB.FB_MbValue;
    fbSwitch : PAMB.FB_MbValue;
    fbPoti   : PAMB.FB_MbValue;
    aiSetLim : ARRAY[1..8] OF INT;
    wSwitch  : WORD;
    i        : INT;
    afbSig : ARRAY[1..8] OF PAMB.FB_MbAnaSignal;
    arSet  : ARRAY[1..8] OF REAL;   // aufbereitete Sollwerte
END_VAR

// Geraeteparameter fuer die Basis (erwarteter Modultyp)
uiTypeA := 5208;
uiTypeB := 5208;

// Konfigurationsliste: Sicherheitsmaske und Sicherheitswerte. Geschrieben wird nur auf Flanke xWriteConfig
CfgSet(4, 2535, WORD_TO_UINT(stConfig.wSafeMask));
FOR i := 1 TO 8 DO
    CfgSet(INT_TO_UINT(4 + i), INT_TO_UINT(2520 + i), INT_TO_UINT(LIMIT(0, stConfig.aiSafeValue[i], 1000)));
END_FOR

// Basis aufrufen (Typ, Firmware, Lampentest, Konfigurationsablauf)
SUPER^();

// Gelesene Ist-Konfiguration zurueckgeben
stConfigActual.wSafeMask := UINT_TO_WORD(CfgAct(4));
FOR i := 1 TO 8 DO
    stConfigActual.aiSafeValue[i] := UINT_TO_INT(CfgAct(INT_TO_UINT(4 + i)));
END_FOR

// Sollwerte aufbereiten (Vorgabe: unveraendert)
xOverrideActive := FALSE;
FOR i := 1 TO 8 DO
    afbSig[i](
        rIn         := INT_TO_REAL(aiSetpoint[i]),
        xValid      := TRUE,
        stCfg       := astAo[i],
        rOut        => arSet[i],
        xLimitAlarm => axLimitAlarm[i]);
    xOverrideActive := xOverrideActive OR afbSig[i].xManualActive;
END_FOR

// Sollwerte auf 0..1000 begrenzen und R521..R528 bei Aenderung schreiben
FOR i := 1 TO 8 DO
    aiSetLim[i] := REAL_TO_INT(LIMIT(0.0, arSet[i], 1000.0));
END_FOR
fbSet(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := aiSetLim,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(521),
    eDataType := PAMB.E_MbDataType.INT_,
    eMode     := PAMB.E_MbMode.WRITE_ON_CHANGE,
    xExecute  := xRewrite);

// Istwerte R511..R518 lesen (zyklisch)
fbAct(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := aiActual,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(511),
    eDataType := PAMB.E_MbDataType.INT_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := tInterval);

// Schalterstellungen R152 lesen (zyklisch 1 s), Handbetrieb erkennen
fbSwitch(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := wSwitch,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(152),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := T#1S);
WordToBits(wValue := wSwitch, pBits := ADR(axSwitchAuto[1]), uiCount := 8);
xManualActive := fbSwitch.udiOkCount > 0 AND ((wSwitch AND 16#00FF) <> 16#00FF);

// Potistellungen R161..R168 lesen (zyklisch 1 s)
fbPoti(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := aiPoti,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(161),
    eDataType := PAMB.E_MbDataType.INT_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := T#1S);

// Sammelfehler: Kommunikationsfehler dieses Bausteins ergaenzen
xError := xError OR (xEnable AND (fbSet.xError OR fbAct.xError OR fbSwitch.xError OR fbPoti.xError));
END_FUNCTION_BLOCK
