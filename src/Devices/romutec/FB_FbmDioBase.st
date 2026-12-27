FUNCTION_BLOCK FB_FbmDioBase EXTENDS FB_RomodBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_Romutec (Namespace PAMBR), benoetigt PA_Modbus (PAMB)
Baustein:		FB_FbmDioBase
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Gemeinsame Basis der romutec FBM-Module mit Relais, nicht direkt aufrufen: FB_Fbm4DI2DOR oder FB_Fbm2DI1DOR verwenden.
Zustaende, Zaehler und Klappendaten kommen in einem Telegramm (R5502 ff., hoechstens 23 Register).
Die Aenderungsflags R5500/R5501 werden nicht gelesen, weil das Lesen sie loescht.
Geschrieben wird mit FC 16, wie es die Doku fuer alle Register ausser R6 vorsieht.
Lampentest gibt es an den FBM-Modulen nicht, xLampTest ist ohne Wirkung.
Die Sicherheitsfunktion einer Brandschutzklappe muss ohne diesen Baustein funktionieren.
Digitaleingaenge lassen sich ueber astDi aufbereiten (Negation, Verzoegerung, Softwarehand).
Die Klappenauswertung astBsk nutzt immer die Rohwerte. Fuer die Relais gibt es bewusst keine Softwarehand.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			27.12.2026		Jens Pasch (pAutomation.io)						Erstellung
1.1.0			27.12.2026		Jens Pasch (pAutomation.io)						Signalaufbereitung ergaenzt (ab PA_Modbus 1.1.0.0)

####################################################################################################################*)
VAR_INPUT
    axDO           : ARRAY[1..4] OF BOOL;                 // Sollzustand der Relais, Brandschutzklappe: TRUE = AUF
    tRewrite       : TIME := T#30S;                       // Relais auch ohne Aenderung in diesem Abstand schreiben
    xSetAuto       : BOOL;                                // Flanke: alle Kanaele von Hand auf Automatik stellen
    xClearFaults   : BOOL;                                // Flanke: gespeicherte Klappenfehler im Modul loeschen
    xResetCounters : BOOL;                                // Flanke: alle Zaehler auf 0
    stConfig       : ST_FbmDioCfg;                        // schreiben mit Flanke xWriteConfig
    astDi : ARRAY[1..4] OF PAMB.ST_MbBinCfg;   // Aufbereitung je DI: Negation, Verzoegerung, Softwarehand
END_VAR
VAR_OUTPUT
    axDI           : ARRAY[1..4] OF BOOL;                 // DI 1..4
    axDOState      : ARRAY[1..4] OF BOOL;                 // Istzustand der Relais (Bus oder Hand)
    axButton       : ARRAY[1..2] OF BOOL;                 // Taster gerade gedrueckt
    axAuto         : ARRAY[1..2] OF BOOL;                 // Kanal auf Automatik (nur Kanaele mit Taster)
    axManualOn     : ARRAY[1..2] OF BOOL;                 // Kanal von Hand eingeschaltet
    xManualActive  : BOOL;                                // mindestens ein Kanal auf Hand
    audiCounter    : ARRAY[1..4] OF UDINT;                // Zaehler (nur DC-Signale, nicht nullspannungssicher)
    astBsk         : ARRAY[1..2] OF ST_FbmBskData;        // Brandschutzklappen 1 und 2
    xBskFault      : BOOL;                                // Sammelmeldung: Fehler oder gefallene Klappe
    stConfigActual : ST_FbmDioCfg;                        // im Modul gelesene Konfiguration
    xOverrideActive : BOOL;   // mindestens ein Kanal auf Softwarehand
END_VAR
VAR
    // Ausstattung, setzt die Ableitung
    uiDoCount   : UINT;                                   // Relais
    uiDiCount   : UINT;                                   // Eingaenge
    uiBskCount  : UINT;                                   // Klappen und Taster
    uiTypeEco   : UINT;                                   // Modultyp mit kurzer Registerliste, 0 = keiner

    fbRead      : PAMB.FB_MbValue;
    awStd       : ARRAY[0..22] OF WORD;                   // R5502..R5524
    awEco       : ARRAY[0..13] OF WORD;                   // R5502..R5515 der eco-Module
    awBsk       : ARRAY[1..2, 0..4] OF WORD;              // je Klappe: Fehler, Laufzeit ZU, AUF, Totzeit AUF, ZU
    xEco        : BOOL;
    xDataOk     : BOOL;
    xDataOld    : BOOL;
    fbCmd       : PAMB.FB_MbValue;
    wCmd        : WORD;
    tonRewrite  : TON;
    fbAuto      : PAMB.FB_MbValue;
    wAutoCmd    : WORD;
    afbClear    : ARRAY[1..2] OF PAMB.FB_MbValue;
    wZero       : WORD;
    fbModCmd    : PAMB.FB_MbValue;
    wModCmd     : WORD := 30;                             // R6: alle Zaehler auf 0
    axWasOpen   : ARRAY[1..2] OF BOOL;                    // Klappe war seit dem Einschalten des Relais offen
    rUnit       : REAL;                                   // Zeiteinheit der Laufzeiten in s
    uiN         : UINT;
    uiIdx       : UINT;
    xErr        : BOOL;
    afbSigDi : ARRAY[1..4] OF PAMB.FB_MbBinSignal;
END_VAR

// Kein Lampentest an FBM-Modulen, Konfiguration mit FC 16 schreiben
uiLampReg := 0;
fbCfgWr.xForceMultiple := TRUE;

// Konfigurationsliste: Index, Registernummer, Sollwert. Geschrieben wird nur auf Flanke xWriteConfig
CfgSet(4, 1100, WORD_TO_UINT(stConfig.wInvert));
CfgSet(5, 1101, WORD_TO_UINT(stConfig.wDelayMask));
CfgSet(6, 1111, stConfig.uiDelayTime);
CfgSet(7, 2135, WORD_TO_UINT(stConfig.wSafeMask));
CfgSet(8, 2121, WORD_TO_UINT(stConfig.wSafeState));
CfgSet(9, 10170, stConfig.uiLongPress);
CfgSet(10, 2900, WORD_TO_UINT(stConfig.wBskMonitor));
FOR uiN := 1 TO uiBskCount DO
    CfgSet(10 + uiN, 2909 + uiN, stConfig.auiBskTimer[uiN]);
    CfgSet(12 + uiN, 2949 + uiN, stConfig.auiMaxClose[uiN]);
    CfgSet(14 + uiN, 2959 + uiN, stConfig.auiMaxOpen[uiN]);
    CfgSet(16 + uiN, 2969 + uiN, stConfig.auiMaxOpenDead[uiN]);
    CfgSet(18 + uiN, 2979 + uiN, stConfig.auiMaxCloseDead[uiN]);
END_FOR
FOR uiN := 1 TO uiDoCount DO
    CfgSet(20 + uiN, 2000 + uiN, WORD_TO_UINT(stConfig.awDiCoupling[uiN]));
    CfgSet(24 + uiN, 3200 + uiN, stConfig.auiOnDelay[uiN]);
    CfgSet(28 + uiN, 3210 + uiN, stConfig.auiOffDelay[uiN]);
    CfgSet(32 + uiN, 3100 + uiN, stConfig.auiMinOff[uiN]);
    CfgSet(36 + uiN, 3110 + uiN, stConfig.auiMinOn[uiN]);
    IF uiDoCount > 1 THEN
        CfgSet(40 + uiN, 3500 + uiN, WORD_TO_UINT(stConfig.awInterlock[uiN]));
    END_IF
END_FOR

// Basis aufrufen (Typ, Firmware, Konfigurationsablauf)
SUPER^();

// Gelesene Ist-Konfiguration zurueckgeben
stConfigActual.wInvert     := UINT_TO_WORD(CfgAct(4));
stConfigActual.wDelayMask  := UINT_TO_WORD(CfgAct(5));
stConfigActual.uiDelayTime := CfgAct(6);
stConfigActual.wSafeMask   := UINT_TO_WORD(CfgAct(7));
stConfigActual.wSafeState  := UINT_TO_WORD(CfgAct(8));
stConfigActual.uiLongPress := CfgAct(9);
stConfigActual.wBskMonitor := UINT_TO_WORD(CfgAct(10));
FOR uiN := 1 TO uiBskCount DO
    stConfigActual.auiBskTimer[uiN]     := CfgAct(10 + uiN);
    stConfigActual.auiMaxClose[uiN]     := CfgAct(12 + uiN);
    stConfigActual.auiMaxOpen[uiN]      := CfgAct(14 + uiN);
    stConfigActual.auiMaxOpenDead[uiN]  := CfgAct(16 + uiN);
    stConfigActual.auiMaxCloseDead[uiN] := CfgAct(18 + uiN);
END_FOR
FOR uiN := 1 TO uiDoCount DO
    stConfigActual.awDiCoupling[uiN] := UINT_TO_WORD(CfgAct(20 + uiN));
    stConfigActual.auiOnDelay[uiN]   := CfgAct(24 + uiN);
    stConfigActual.auiOffDelay[uiN]  := CfgAct(28 + uiN);
    stConfigActual.auiMinOff[uiN]    := CfgAct(32 + uiN);
    stConfigActual.auiMinOn[uiN]     := CfgAct(36 + uiN);
    stConfigActual.awInterlock[uiN]  := UINT_TO_WORD(CfgAct(40 + uiN));
END_FOR

// Prozessdaten als Block lesen. Die eco-Module haben ab R5511 eine kuerzere Registerliste
xEco := uiTypeEco <> 0 AND uiModuleType = uiTypeEco;
IF xEco THEN
    fbRead(
        itfMaster := itfMaster,
        xEnable   := xEnable AND xTypeOk,
        anyValue  := awEco,
        byUnitId  := byUnitId,
        uiAddress := RegAdr(5502),
        eDataType := PAMB.E_MbDataType.WORD_,
        eMode     := PAMB.E_MbMode.READ_CYCLIC,
        tInterval := tInterval);

    // eco: Status und Zaehler wie Standard, danach die Daten der einen Klappe
    FOR uiN := 0 TO 8 DO
        awStd[uiN] := awEco[uiN];
    END_FOR
    FOR uiN := 0 TO 4 DO
        awBsk[1, uiN] := awEco[9 + uiN];
    END_FOR
ELSE
    fbRead(
        itfMaster := itfMaster,
        xEnable   := xEnable AND xTypeOk,
        anyValue  := awStd,
        byUnitId  := byUnitId,
        uiAddress := RegAdr(5502),
        eDataType := PAMB.E_MbDataType.WORD_,
        eMode     := PAMB.E_MbMode.READ_CYCLIC,
        tInterval := tInterval);

    // Standard: Klappendaten ab R5515, je Wert erst BSK 1, dann BSK 2
    FOR uiN := 0 TO 4 DO
        awBsk[1, uiN] := awStd[13 + 2 * uiN];
        awBsk[2, uiN] := awStd[14 + 2 * uiN];
    END_FOR
END_IF
xDataOk := xEnable AND xTypeOk AND fbRead.udiOkCount > 0 AND NOT fbRead.xError;

// Taster, Betriebsart, Relais und Eingaenge in Bits zerlegen
WordToBits(wValue := awStd[0], pBits := ADR(axButton[1]), uiCount := uiBskCount);
WordToBits(wValue := awStd[1], pBits := ADR(axManualOn[1]), uiCount := uiBskCount);
WordToBits(wValue := awStd[2], pBits := ADR(axAuto[1]), uiCount := uiBskCount);
WordToBits(wValue := awStd[3], pBits := ADR(axDOState[1]), uiCount := uiDoCount);
WordToBits(wValue := awStd[4], pBits := ADR(axDI[1]), uiCount := uiDiCount);

// Handbetrieb erkennen
xManualActive := FALSE;
FOR uiN := 1 TO uiBskCount DO
    xManualActive := xManualActive OR (xDataOk AND NOT axAuto[uiN]);
END_FOR

// Zaehler 32 Bit, unteres Wort zuerst
FOR uiN := 1 TO uiDiCount DO
    uiIdx := 3 + 2 * uiN;
    audiCounter[uiN] := WORD_TO_UDINT(awStd[uiIdx]) + SHL(WORD_TO_UDINT(awStd[uiIdx + 1]), 16);
END_FOR

// Relais schreiben: bei Aenderung, alle tRewrite und wenn das Modul wieder antwortet
wCmd := BitsToWord(pBits := ADR(axDO[1]), uiCount := uiDoCount);
tonRewrite(IN := NOT tonRewrite.Q, PT := tRewrite);
fbCmd(
    itfMaster      := itfMaster,
    xEnable        := xEnable AND xTypeOk,
    anyValue       := wCmd,
    byUnitId       := byUnitId,
    uiAddress      := RegAdr(121),
    eDataType      := PAMB.E_MbDataType.WORD_,
    eMode          := PAMB.E_MbMode.WRITE_ON_CHANGE,
    xExecute       := tonRewrite.Q OR (xDataOk AND NOT xDataOld),
    xForceMultiple := TRUE);
xDataOld := xDataOk;

// Kanaele per Bus auf Automatik stellen
wAutoCmd := SHL(WORD#1, uiBskCount) - 1;
fbAuto(
    itfMaster      := itfMaster,
    xEnable        := xEnable AND xTypeOk,
    anyValue       := wAutoCmd,
    byUnitId       := byUnitId,
    uiAddress      := RegAdr(152),
    eDataType      := PAMB.E_MbDataType.WORD_,
    eMode          := PAMB.E_MbMode.WRITE_TRIGGER,
    xExecute       := xSetAuto,
    xForceMultiple := TRUE);

// Gespeicherte Klappenfehler loeschen (0 schreiben)
FOR uiN := 1 TO uiBskCount DO
    afbClear[uiN](
        itfMaster      := itfMaster,
        xEnable        := xEnable AND xTypeOk,
        anyValue       := wZero,
        byUnitId       := byUnitId,
        uiAddress      := RegAdr(2799 + uiN),
        eDataType      := PAMB.E_MbDataType.WORD_,
        eMode          := PAMB.E_MbMode.WRITE_TRIGGER,
        xExecute       := xClearFaults,
        xForceMultiple := TRUE);
    xErr := xErr OR afbClear[uiN].xError;
END_FOR

// Zaehler zuruecksetzen: Befehl 30 an R6, nur dieses Register mit FC 06
fbModCmd(
    itfMaster := itfMaster,
    xEnable   := xEnable AND xTypeOk,
    anyValue  := wModCmd,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(6),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.WRITE_TRIGGER,
    xExecute  := xResetCounters);

// Brandschutzklappen auswerten
xBskFault := FALSE;
FOR uiN := 1 TO uiBskCount DO
    // Endlagen: DI1/DI3 = ZU, DI2/DI4 = AUF
    astBsk[uiN].xClosed := axDI[2 * uiN - 1];
    astBsk[uiN].xOpened := axDI[2 * uiN];

    // Fehlerbits aus dem Modul
    astBsk[uiN].xFaultSwitches  := (awBsk[uiN, 0] AND 16#0001) <> 0;
    astBsk[uiN].xFaultOpenTime  := (awBsk[uiN, 0] AND 16#0010) <> 0;
    astBsk[uiN].xFaultCloseTime := (awBsk[uiN, 0] AND 16#0020) <> 0;
    astBsk[uiN].xFaultOpenDead  := (awBsk[uiN, 0] AND 16#0040) <> 0;
    astBsk[uiN].xFaultCloseDead := (awBsk[uiN, 0] AND 16#0080) <> 0;
    astBsk[uiN].xFault          := awBsk[uiN, 0] <> 0;

    // Laufzeiten in Sekunden, Zeiteinheit aus dem Modul (Werkseinstellung 1 s)
    rUnit := 1.0;
    IF xConfigValid AND stConfigActual.auiBskTimer[uiN] > 0 THEN
        rUnit := UINT_TO_REAL(stConfigActual.auiBskTimer[uiN]) / 10.0;
    END_IF
    astBsk[uiN].rCloseTime := WORD_TO_REAL(awBsk[uiN, 1]) * rUnit;
    astBsk[uiN].rOpenTime  := WORD_TO_REAL(awBsk[uiN, 2]) * rUnit;
    astBsk[uiN].rOpenDead  := WORD_TO_REAL(awBsk[uiN, 3]) * rUnit;
    astBsk[uiN].rCloseDead := WORD_TO_REAL(awBsk[uiN, 4]) * rUnit;

    // Gefallen: seit dem Einschalten des Relais offen gewesen und jetzt zu
    IF NOT axDOState[uiN] THEN
        axWasOpen[uiN] := FALSE;
    ELSIF astBsk[uiN].xOpened AND NOT astBsk[uiN].xClosed THEN
        axWasOpen[uiN] := TRUE;
    END_IF
    astBsk[uiN].xFallen := axWasOpen[uiN] AND astBsk[uiN].xClosed AND NOT astBsk[uiN].xOpened;

    // Stellung
    IF NOT xDataOk THEN
        astBsk[uiN].eState := E_FbmBskState.UNKNOWN;
    ELSIF astBsk[uiN].xClosed AND astBsk[uiN].xOpened THEN
        astBsk[uiN].eState := E_FbmBskState.SWITCH_FAULT;
    ELSIF astBsk[uiN].xFallen THEN
        astBsk[uiN].eState := E_FbmBskState.FALLEN;
    ELSIF astBsk[uiN].xClosed THEN
        astBsk[uiN].eState := E_FbmBskState.CLOSED;
    ELSIF astBsk[uiN].xOpened THEN
        astBsk[uiN].eState := E_FbmBskState.OPEN;
    ELSE
        astBsk[uiN].eState := E_FbmBskState.MOVING;
    END_IF
    xBskFault := xBskFault OR astBsk[uiN].xFault OR astBsk[uiN].xFallen;
END_FOR

// Digitaleingaenge aufbereiten (Vorgabe: unveraendert). Erst nach der Klappenauswertung,
// damit astBsk immer auf den echten Endlagen beruht
xOverrideActive := FALSE;
FOR uiN := 1 TO uiDiCount DO
    afbSigDi[uiN](
        xIn   := axDI[uiN],
        stCfg := astDi[uiN],
        xOut  => axDI[uiN]);
    xOverrideActive := xOverrideActive OR afbSigDi[uiN].xManualActive;
END_FOR

// Sammelfehler: Kommunikationsfehler dieses Bausteins ergaenzen
xErr   := xErr OR fbRead.xError OR fbCmd.xError OR fbAuto.xError OR fbModCmd.xError;
xError := xError OR (xEnable AND xErr);
xErr   := FALSE;

// Liefert die Prozessdaten fuer GVL / Visualisierung
METHOD GetData : ST_FbmDioData
GetData.stStatus      := GetStatus();
GetData.axDI          := axDI;
GetData.axDOState     := axDOState;
GetData.axAuto        := axAuto;
GetData.axManualOn    := axManualOn;
GetData.xManualActive := xManualActive;
GetData.audiCounter   := audiCounter;
GetData.astBsk        := astBsk;
END_METHOD
END_FUNCTION_BLOCK
