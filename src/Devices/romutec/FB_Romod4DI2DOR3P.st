FUNCTION_BLOCK FB_Romod4DI2DOR3P EXTENDS FB_RomodBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_Romutec (Namespace PAMBR), benoetigt PA_Modbus (PAMB)
Baustein:		FB_Romod4DI2DOR3P
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
romod 4DI2DO-R-3P (5514): 4 Digitaleingaenge, 2 Jalousie-/3-Punkt-Kanaele.
Alle Register dieses Moduls sind einzeln zu lesen/schreiben (je Register ein Telegramm).
R101 DI, R111 DO-Zustand, R153 Schalter, R1800/1801 Zielposition %, R1840/1841 Istposition %,
R1820/1821 Status bzw. Initialfahrt, R1830/1831 Betrieb (0 Pause, 1 Oeffnen, 2 Schliessen).
Zielpositionen werden NUR auf Flanke xMove gesendet, damit nach dem Start nichts ungewollt faehrt.
Digitaleingaenge (astDi) und Zielposition (astTarget) lassen sich in der Steuerung aufbereiten.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung
1.1.0			27.12.2026		Jens Pasch (pAutomation.io)						Signalaufbereitung ergaenzt (ab PA_Modbus 1.1.0.0)

####################################################################################################################*)
VAR_INPUT
    auiTarget     : ARRAY[1..2] OF UINT;    // Zielposition 0..100 %
    axMove        : ARRAY[1..2] OF BOOL;    // Flanke: Zielposition senden
    axInitClose   : ARRAY[1..2] OF BOOL;    // Flanke: Initialfahrt auf 0 %
    axInitOpen    : ARRAY[1..2] OF BOOL;    // Flanke: Initialfahrt auf 100 %
    tSlowInterval : TIME := T#1S;           // Position/Status
    stConfig      : ST_Romod4DI2DOR3PCfg;   // Laufzeiten usw., schreiben mit Flanke xWriteConfig
    astDi     : ARRAY[1..4] OF PAMB.ST_MbBinCfg;   // Aufbereitung je DI: Negation, Verzoegerung, Softwarehand
    astTarget : ARRAY[1..2] OF PAMB.ST_MbAnaCfg;   // Aufbereitung der Zielposition, gesendet wird weiter nur auf axMove
END_VAR
VAR_OUTPUT
    axDI          : ARRAY[1..4] OF BOOL;
    axDOState     : ARRAY[1..4] OF BOOL;    // DO1 J1 zu, DO2 J1 auf, DO3 J2 zu, DO4 J2 auf
    wSwitch       : WORD;                   // R153: Low-Byte AUTO/ZU, High-Byte HAND/AUF
    auiPosition   : ARRAY[1..2] OF UINT;    // Istposition %
    awStatus      : ARRAY[1..2] OF WORD;    // 0 normal, 16#10..12 manuell, 16#41/42 Verzoegerung, 16#80 Initialfahrt
    auiOperation  : ARRAY[1..2] OF UINT;    // 0 Pause, 1 Oeffnen, 2 Schliessen
    stConfigActual: ST_Romod4DI2DOR3PCfg;   // im Modul gelesene Konfiguration
    axLimitAlarm    : ARRAY[1..2] OF BOOL;   // Grenzwert der Zielposition verletzt
    xOverrideActive : BOOL;                  // mindestens ein Kanal auf Softwarehand
END_VAR
VAR
    fbDI      : PAMB.FB_MbValue;
    fbDO      : PAMB.FB_MbValue;
    fbSwitch  : PAMB.FB_MbValue;
    afbPos    : ARRAY[1..2] OF PAMB.FB_MbValue;
    afbStat   : ARRAY[1..2] OF PAMB.FB_MbValue;
    afbOp     : ARRAY[1..2] OF PAMB.FB_MbValue;
    afbTarget : ARRAY[1..2] OF PAMB.FB_MbValue;
    afbInit   : ARRAY[1..2] OF PAMB.FB_MbValue;
    auiTgtLim : ARRAY[1..2] OF UINT;
    awInitCmd : ARRAY[1..2] OF WORD;
    wDI       : WORD;
    wDO       : WORD;
    i         : INT;
    xErr      : BOOL;
    afbSigDi  : ARRAY[1..4] OF PAMB.FB_MbBinSignal;
    afbSigTgt : ARRAY[1..2] OF PAMB.FB_MbAnaSignal;
    arTarget  : ARRAY[1..2] OF REAL;   // aufbereitete Zielposition
END_VAR

// Geraeteparameter fuer die Basis (erwarteter Modultyp)
uiTypeA := 5514;
uiTypeB := 5514;

// Konfigurationsliste: Freigabe, Laufzeiten und Verzoegerungen je Kanal, DI-Parameter.
// Geschrieben wird nur auf Flanke xWriteConfig
CfgSet(4, 1900, WORD_TO_UINT(stConfig.wEnable));
FOR i := 1 TO 2 DO
    CfgSet(INT_TO_UINT(4 + i),  INT_TO_UINT(1909 + i), stConfig.auiPrescaler[i]);
    CfgSet(INT_TO_UINT(6 + i),  INT_TO_UINT(1919 + i), stConfig.auiRunOpen[i]);
    CfgSet(INT_TO_UINT(8 + i),  INT_TO_UINT(1929 + i), stConfig.auiRunClose[i]);
    CfgSet(INT_TO_UINT(10 + i), INT_TO_UINT(1939 + i), stConfig.auiOverrun[i]);
    CfgSet(INT_TO_UINT(12 + i), INT_TO_UINT(1949 + i), stConfig.auiUnderrun[i]);
    CfgSet(INT_TO_UINT(14 + i), INT_TO_UINT(1969 + i), stConfig.auiDelayOnOff[i]);
    CfgSet(INT_TO_UINT(16 + i), INT_TO_UINT(1979 + i), stConfig.auiDelayReverse[i]);
END_FOR
CfgSet(19, 1990, WORD_TO_UINT(stConfig.wEndstopMask));
CfgSet(20, 1991, WORD_TO_UINT(stConfig.wDiControlMask));
CfgSet(21, 1100, WORD_TO_UINT(stConfig.wInvert));
CfgSet(22, 1101, WORD_TO_UINT(stConfig.wDelayMask));
CfgSet(23, 1111, stConfig.uiDelayTime);

// Basis aufrufen (Typ, Firmware, Lampentest, Konfigurationsablauf)
SUPER^();

// Gelesene Ist-Konfiguration zurueckgeben
stConfigActual.wEnable := UINT_TO_WORD(CfgAct(4));
FOR i := 1 TO 2 DO
    stConfigActual.auiPrescaler[i]    := CfgAct(INT_TO_UINT(4 + i));
    stConfigActual.auiRunOpen[i]      := CfgAct(INT_TO_UINT(6 + i));
    stConfigActual.auiRunClose[i]     := CfgAct(INT_TO_UINT(8 + i));
    stConfigActual.auiOverrun[i]      := CfgAct(INT_TO_UINT(10 + i));
    stConfigActual.auiUnderrun[i]     := CfgAct(INT_TO_UINT(12 + i));
    stConfigActual.auiDelayOnOff[i]   := CfgAct(INT_TO_UINT(14 + i));
    stConfigActual.auiDelayReverse[i] := CfgAct(INT_TO_UINT(16 + i));
END_FOR
stConfigActual.wEndstopMask   := UINT_TO_WORD(CfgAct(19));
stConfigActual.wDiControlMask := UINT_TO_WORD(CfgAct(20));
stConfigActual.wInvert        := UINT_TO_WORD(CfgAct(21));
stConfigActual.wDelayMask     := UINT_TO_WORD(CfgAct(22));
stConfigActual.uiDelayTime    := CfgAct(23);

// Digitaleingaenge R101 lesen (zyklisch) und in Bits zerlegen
fbDI(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := wDI,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(101),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := tInterval);
WordToBits(wValue := wDI, pBits := ADR(axDI[1]), uiCount := 4);

// Digitaleingaenge aufbereiten (Vorgabe: unveraendert)
xOverrideActive := FALSE;
FOR i := 1 TO 4 DO
    afbSigDi[i](
        xIn   := axDI[i],
        stCfg := astDi[i],
        xOut  => axDI[i]);
    xOverrideActive := xOverrideActive OR afbSigDi[i].xManualActive;
END_FOR

// Istzustand der Ausgaenge R111 lesen (zyklisch)
fbDO(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := wDO,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(111),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := tInterval);
WordToBits(wValue := wDO, pBits := ADR(axDOState[1]), uiCount := 4);

// Schalterstellungen R153 lesen (langsamer Zyklus)
fbSwitch(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := wSwitch,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(153),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := tSlowInterval);

// Je Jalousiekanal: Position, Status und Betrieb lesen, Ziel und Initialfahrt schreiben
xErr := fbDI.xError OR fbDO.xError OR fbSwitch.xError;
FOR i := 1 TO 2 DO
    // Istposition R1840/1841 lesen
    afbPos[i](
        itfMaster := itfMaster,
        xEnable   := xEnable,
        anyValue  := auiPosition[i],
        byUnitId  := byUnitId,
        uiAddress := RegAdr(INT_TO_UINT(1839 + i)),
        eDataType := PAMB.E_MbDataType.UINT_,
        eMode     := PAMB.E_MbMode.READ_CYCLIC,
        tInterval := tSlowInterval);
    // Status R1820/1821 lesen
    afbStat[i](
        itfMaster := itfMaster,
        xEnable   := xEnable,
        anyValue  := awStatus[i],
        byUnitId  := byUnitId,
        uiAddress := RegAdr(INT_TO_UINT(1819 + i)),
        eDataType := PAMB.E_MbDataType.WORD_,
        eMode     := PAMB.E_MbMode.READ_CYCLIC,
        tInterval := tSlowInterval);
    // Betrieb R1830/1831 lesen
    afbOp[i](
        itfMaster := itfMaster,
        xEnable   := xEnable,
        anyValue  := auiOperation[i],
        byUnitId  := byUnitId,
        uiAddress := RegAdr(INT_TO_UINT(1829 + i)),
        eDataType := PAMB.E_MbDataType.UINT_,
        eMode     := PAMB.E_MbMode.READ_CYCLIC,
        tInterval := tSlowInterval);

    // Zielposition aufbereiten (Vorgabe: unveraendert)
    afbSigTgt[i](
        rIn         := UINT_TO_REAL(auiTarget[i]),
        xValid      := TRUE,
        stCfg       := astTarget[i],
        rOut        => arTarget[i],
        xLimitAlarm => axLimitAlarm[i]);
    xOverrideActive := xOverrideActive OR afbSigTgt[i].xManualActive;

    // Zielposition auf 100 % begrenzen und R1800/1801 nur auf Flanke axMove schreiben
    auiTgtLim[i] := REAL_TO_UINT(LIMIT(0.0, arTarget[i], 100.0));
    afbTarget[i](
        itfMaster := itfMaster,
        xEnable   := xEnable,
        anyValue  := auiTgtLim[i],
        byUnitId  := byUnitId,
        uiAddress := RegAdr(INT_TO_UINT(1799 + i)),
        eDataType := PAMB.E_MbDataType.UINT_,
        eMode     := PAMB.E_MbMode.WRITE_TRIGGER,
        xExecute  := axMove[i]);

    // Initialfahrt: Befehl 16#81 (auf 0 %) bzw. 16#82 (auf 100 %) nach R1820/1821
    IF axInitClose[i] THEN
        awInitCmd[i] := 16#81;
    ELSIF axInitOpen[i] THEN
        awInitCmd[i] := 16#82;
    END_IF
    afbInit[i](
        itfMaster := itfMaster,
        xEnable   := xEnable,
        anyValue  := awInitCmd[i],
        byUnitId  := byUnitId,
        uiAddress := RegAdr(INT_TO_UINT(1819 + i)),
        eDataType := PAMB.E_MbDataType.WORD_,
        eMode     := PAMB.E_MbMode.WRITE_TRIGGER,
        xExecute  := axInitClose[i] OR axInitOpen[i]);

    xErr := xErr OR afbPos[i].xError OR afbStat[i].xError OR afbOp[i].xError
                 OR afbTarget[i].xError OR afbInit[i].xError;
END_FOR

// Sammelfehler: Kommunikationsfehler dieses Bausteins ergaenzen
xError := xError OR (xEnable AND xErr);
END_FUNCTION_BLOCK
