FUNCTION_BLOCK FB_Romod4DOR EXTENDS FB_RomodBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_Romutec (Namespace PAMBR), benoetigt PA_Modbus (PAMB)
Baustein:		FB_Romod4DOR
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
romod 4DO-R (5404): 4 Relaisausgaenge (bistabil) mit Tastern fuer Hand-/Automatikbetrieb.
R121 Ansteuerung DO (schreiben bei Aenderung), R111 Istzustand DO,
R153 Low-Byte Kanal in Automatik, High-Byte Wert im Handbetrieb, R170 Taster gedrueckt.
Ein Kanal wechselt durch langen Tastendruck (R10170) zwischen Automatik und Hand.
Ueber axSetAuto (Flanke) setzt die Steuerung Kanaele per R152 wieder auf Automatik.
Das Aenderungsflag R150 wird bewusst nicht gelesen (Lesen loescht es).
Kanaele lassen sich in der Steuerung ueber astDo aufbereiten (Negation, Verzoegerung, Softwarehand).

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung
1.1.0			27.12.2026		Jens Pasch (pAutomation.io)						Signalaufbereitung ergaenzt (ab PA_Modbus 1.1.0.0)

####################################################################################################################*)
VAR_INPUT
    axDO      : ARRAY[1..4] OF BOOL;        // Sollzustand DO 1..4 (wirkt nur in Automatik)
    xRewrite  : BOOL;                       // Flanke: Ausgaenge erneut senden
    axSetAuto : ARRAY[1..4] OF BOOL;        // Flanke: Kanal zurueck auf Automatik
    stConfig  : ST_Romod4DORCfg;            // schreiben mit Flanke xWriteConfig
    astDo : ARRAY[1..4] OF PAMB.ST_MbBinCfg;   // Aufbereitung je DO: Negation, Verzoegerung, Softwarehand
END_VAR
VAR_OUTPUT
    axDOState      : ARRAY[1..4] OF BOOL;   // Istzustand (Bus oder Hand)
    axAuto         : ARRAY[1..4] OF BOOL;   // Kanal in Automatik
    axManualValue  : ARRAY[1..4] OF BOOL;   // Wert im Handbetrieb (bzw. beim naechsten Wechsel auf Hand)
    axButtonPressed: ARRAY[1..4] OF BOOL;   // Taster momentan gedrueckt
    xManualActive  : BOOL;                  // mindestens ein Kanal im Handbetrieb
    stConfigActual : ST_Romod4DORCfg;       // im Modul gelesene Konfiguration
    xOverrideActive : BOOL;   // mindestens ein Kanal auf Softwarehand
END_VAR
VAR
    fbCmd     : PAMB.FB_MbValue;
    fbState   : PAMB.FB_MbValue;
    fbSwitch  : PAMB.FB_MbValue;
    fbButton  : PAMB.FB_MbValue;
    fbSetAuto : PAMB.FB_MbValue;
    artSetAuto: ARRAY[1..4] OF R_TRIG;
    wCmd      : WORD;
    wState    : WORD;
    wSwitch   : WORD;
    wButton   : WORD;
    wAutoCmd  : WORD;
    wAutoReq  : WORD;
    wAutoPend : WORD;
    xSetAutoExec : BOOL;
    xSetAutoPrev : BOOL;
    i         : INT;
    afbSigDo : ARRAY[1..4] OF PAMB.FB_MbBinSignal;
    axDoOut  : ARRAY[1..4] OF BOOL;   // aufbereitete Ausgaenge
END_VAR

// Geraeteparameter fuer die Basis (erwarteter Modultyp)
uiTypeA := 5404;
uiTypeB := 5404;

// Konfigurationsliste: Index, Registernummer, Sollwert. Geschrieben wird nur auf Flanke xWriteConfig
CfgSet(4, 10170, stConfig.uiLongPress);
CfgSet(5, 10173, WORD_TO_UINT(stConfig.wDefaultAuto));
CfgSet(6, 10411, stConfig.uiSwitchDelay);
CfgSet(7, 2135, WORD_TO_UINT(stConfig.wSafeMask));
CfgSet(8, 2121, WORD_TO_UINT(stConfig.wSafeState));
CfgSet(9, 1335, WORD_TO_UINT(stConfig.wLedMaskRed));
CfgSet(10, 1336, WORD_TO_UINT(stConfig.wLedMaskGreen));
CfgSet(11, 1341, WORD_TO_UINT(stConfig.wLedColorRed));
CfgSet(12, 1342, WORD_TO_UINT(stConfig.wLedColorGreen));

// Basis aufrufen (Typ, Firmware, Lampentest, Konfigurationsablauf)
SUPER^();

// Gelesene Ist-Konfiguration zurueckgeben
stConfigActual.uiLongPress    := CfgAct(4);
stConfigActual.wDefaultAuto   := UINT_TO_WORD(CfgAct(5));
stConfigActual.uiSwitchDelay  := CfgAct(6);
stConfigActual.wSafeMask      := UINT_TO_WORD(CfgAct(7));
stConfigActual.wSafeState     := UINT_TO_WORD(CfgAct(8));
stConfigActual.wLedMaskRed    := UINT_TO_WORD(CfgAct(9));
stConfigActual.wLedMaskGreen  := UINT_TO_WORD(CfgAct(10));
stConfigActual.wLedColorRed   := UINT_TO_WORD(CfgAct(11));
stConfigActual.wLedColorGreen := UINT_TO_WORD(CfgAct(12));

// Ausgaenge aufbereiten (Vorgabe: unveraendert)
xOverrideActive := FALSE;
FOR i := 1 TO 4 DO
    afbSigDo[i](
        xIn   := axDO[i],
        stCfg := astDo[i],
        xOut  => axDoOut[i]);
    xOverrideActive := xOverrideActive OR afbSigDo[i].xManualActive;
END_FOR

// Ausgaenge in ein Wort packen und R121 bei Aenderung schreiben
wCmd := BitsToWord(pBits := ADR(axDoOut[1]), uiCount := 4);
fbCmd(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := wCmd,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(121),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.WRITE_ON_CHANGE,
    xExecute  := xRewrite);

// Istzustand der Ausgaenge R111 lesen (zyklisch)
fbState(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := wState,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(111),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := tInterval);
WordToBits(wValue := wState, pBits := ADR(axDOState[1]), uiCount := 4);

// Automatik/Hand und Handwert R153 lesen (zyklisch 1 s), Handbetrieb erkennen
fbSwitch(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := wSwitch,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(153),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := T#1S);
WordToBits(wValue := wSwitch, pBits := ADR(axAuto[1]), uiCount := 4);                             // Low-Byte
WordToBits(wValue := SHR(wSwitch, 8), pBits := ADR(axManualValue[1]), uiCount := 4);              // High-Byte
xManualActive := fbSwitch.udiOkCount > 0 AND ((wSwitch AND 16#000F) <> 16#000F);

// Tasterzustand R170 lesen (zyklisch 1 s)
fbButton(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := wButton,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(170),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := T#1S);
WordToBits(wValue := wButton, pBits := ADR(axButtonPressed[1]), uiCount := 4);

// Kanaele zurueck auf Automatik: aktuelle Automatik-Bits plus angeforderte Kanaele nach R152
wAutoReq := 0;
FOR i := 1 TO 4 DO
    artSetAuto[i](CLK := axSetAuto[i]);
    IF artSetAuto[i].Q THEN
        wAutoReq := wAutoReq OR SHL(WORD#1, i - 1);
    END_IF
END_FOR
wAutoPend := wAutoPend OR wAutoReq;            // merken, falls gerade ein Auftrag laeuft
// Auftrag starten, wenn etwas ansteht und kein Schreibauftrag laeuft
xSetAutoExec := FALSE;
IF wAutoPend <> 0 AND NOT fbSetAuto.xBusy AND NOT xSetAutoPrev THEN
    wAutoCmd := (wSwitch AND 16#000F) OR wAutoPend;
    wAutoPend := 0;
    xSetAutoExec := TRUE;
END_IF
xSetAutoPrev := xSetAutoExec;
fbSetAuto(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := wAutoCmd,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(152),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.WRITE_TRIGGER,
    xExecute  := xSetAutoExec);

// Sammelfehler: Kommunikationsfehler dieses Bausteins ergaenzen
xError := xError OR (xEnable AND (fbCmd.xError OR fbState.xError OR fbSwitch.xError
                                  OR fbButton.xError OR fbSetAuto.xError));
END_FUNCTION_BLOCK
