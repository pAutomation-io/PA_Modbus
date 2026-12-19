FUNCTION_BLOCK FB_MbValue
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus (Namespace PAMB)
Baustein:		FB_MbValue
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Universeller Modbus-Wert: Einzelwert oder Array am ANY-Eingang anyValue.
Der Datentyp eDataType gilt fuer alle Elemente. Die Anzahl der Elemente und Register wird aus der
Groesse am ANY-Eingang berechnet. Grosse Arrays werden automatisch auf mehrere Telegramme verteilt.
Betriebsarten (eMode): zyklisch lesen, auf Flanke lesen, auf Flanke schreiben, bei Aenderung schreiben.
Der Baustein spricht nur ueber I_MbMaster mit dem Kopf und ist damit fuer TCP und RTU gleich.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			19.12.2026		Jens Pasch (pAutomation.io)						Erstellung (Stand PA_Modbus 1.0.1.0)

####################################################################################################################*)
VAR_INPUT
    itfMaster      : I_MbMaster;                          // Referenz auf den Kopf (TCP oder RTU)
    xEnable        : BOOL := TRUE;
    anyValue       : ANY;                                 // Variable oder Array
    byUnitId       : BYTE := 1;
    eArea          : E_MbArea := E_MbArea.HOLDING_REGISTER;
    uiAddress      : UINT;                                // Startadresse (0-basiert, wie im Telegramm)
    eDataType      : E_MbDataType := E_MbDataType.INT_;
    eByteOrder     : E_MbByteOrder := E_MbByteOrder.BIG_ENDIAN;
    eMode          : E_MbMode := E_MbMode.READ_CYCLIC;
    tInterval      : TIME := T#1S;                        // nur READ_CYCLIC
    xExecute       : BOOL;                                // Flanke: READ_TRIGGER / WRITE_TRIGGER, bei WRITE_ON_CHANGE zusaetzliches Schreiben
    xForceMultiple : BOOL;                                // Einzelwerte mit FC 15/16 statt 05/06 schreiben
END_VAR
VAR_OUTPUT
    xBusy           : BOOL;
    xDone           : BOOL;                               // letzter Auftrag erfolgreich
    xError          : BOOL;                               // letzter Auftrag mit Fehler
    eError          : E_MbError;
    byException     : BYTE;                               // Modbus-Exception-Code bei eError = EXCEPTION
    uiElementCount  : UINT;
    uiRegisterCount : UINT;                               // bei BOOL: Anzahl Bits
    udiOkCount      : UDINT;
    udiErrorCount   : UDINT;
END_VAR
VAR
    stJob        : ST_MbJob;
    eState       : E_MbValueState := E_MbValueState.IDLE;
    rtExecute    : R_TRIG;
    tonInterval  : TON;
    xFirstRead   : BOOL := TRUE;
    pData        : POINTER TO BYTE;
    diSize       : DINT;
    eClass       : __SYSTEM.TYPE_CLASS;
    uiElemSize   : UINT;
    uiRegsPerElem: UINT;
    xBits        : BOOL;
    xWrite       : BOOL;
    xStart       : BOOL;
    uiChunkStart : UINT;
    uiChunkCount : UINT;
    dwHash       : DWORD;
    dwLastHash   : DWORD;
    xHashValid   : BOOL;
    eCfgError    : E_MbError;
END_VAR

// ANY-Eingang auswerten, Schreibrichtung und Flanke bestimmen
pData := anyValue.pValue;
diSize := anyValue.diSize;
eClass := anyValue.TypeClass;
xWrite := (eMode = E_MbMode.WRITE_TRIGGER) OR (eMode = E_MbMode.WRITE_ON_CHANGE);
rtExecute(CLK := xExecute);

// Startbedingung je Betriebsart
xStart := FALSE;
IF xEnable AND eState = E_MbValueState.IDLE THEN
    CASE eMode OF
    E_MbMode.READ_CYCLIC:
        // nach Ablauf von tInterval oder beim ersten Aufruf lesen
        tonInterval(IN := TRUE, PT := tInterval);
        IF tonInterval.Q OR xFirstRead THEN
            tonInterval(IN := FALSE);
            xFirstRead := FALSE;
            xStart := TRUE;
        END_IF
    E_MbMode.READ_TRIGGER, E_MbMode.WRITE_TRIGGER:
        // nur auf steigende Flanke xExecute
        xStart := rtExecute.Q;
    E_MbMode.WRITE_ON_CHANGE:
        dwHash := HashData();
        // bei Wertaenderung oder zusaetzlich manuell per Flanke xExecute
        xStart := (NOT xHashValid) OR (dwHash <> dwLastHash) OR rtExecute.Q;
    END_CASE
ELSIF NOT xEnable THEN
    // gesperrt: Intervall ruecksetzen, nach Freigabe sofort lesen
    tonInterval(IN := FALSE);
    xFirstRead := TRUE;
END_IF

// Ablauf: Ruhe -> Auftrag abgeben -> auf Antwort warten (je Teiltelegramm)
CASE eState OF
E_MbValueState.IDLE:
    // Konfiguration pruefen und ersten Teilauftrag vorbereiten
    xBusy := FALSE;
    IF xStart THEN
        eCfgError := CheckConfig();
        IF eCfgError <> E_MbError.NONE THEN
            Finish(eCfgError);
        ELSE
            IF eMode = E_MbMode.WRITE_ON_CHANGE THEN
                dwLastHash := dwHash;       // Wert, der jetzt geschrieben wird
            END_IF
            uiChunkStart := 0;
            xBusy := TRUE;
            eState := E_MbValueState.SUBMIT;
        END_IF
    END_IF

E_MbValueState.SUBMIT:
    // Telegramm fuer den naechsten Abschnitt bauen und beim Kopf einreihen
    BuildChunk();
    IF itfMaster.Submit(ADR(stJob)) THEN
        eState := E_MbValueState.WAIT;
    ELSE
        Finish(stJob.eError);
    END_IF

E_MbValueState.WAIT:
    // Ergebnis des Kopfs abwarten, danach naechsten Abschnitt oder fertig
    CASE stJob.eState OF
    E_MbJobState.DONE:
        IF NOT xWrite THEN
            StoreChunk();
        END_IF
        uiChunkStart := uiChunkStart + uiChunkCount;
        IF uiChunkStart < uiElementCount THEN
            eState := E_MbValueState.SUBMIT;
        ELSE
            Finish(E_MbError.NONE);
        END_IF
    E_MbJobState.ERROR:
        byException := stJob.byException;
        Finish(stJob.eError);
    END_CASE
END_CASE

METHOD PRIVATE BuildChunk
// Auftrag fuer den aktuellen Abschnitt (ab uiChunkStart) fuellen: Funktionscode, Adresse, Anzahl, Schreibdaten
VAR
    i       : UINT;
    uiPos   : UINT;
    pElem   : POINTER TO BYTE;
END_VAR

// Abschnittsgroesse begrenzen und Kopfdaten des Auftrags setzen
uiChunkCount := MIN(uiElementCount - uiChunkStart, MaxElementsPerTelegram());
stJob.byUnitId := byUnitId;
stJob.uiQuantity := uiChunkCount * uiRegsPerElem;
stJob.uiAddress := uiAddress + uiChunkStart * uiRegsPerElem;
stJob.uiDataLen := 0;

// Lesen: nur Funktionscode je Bereich
IF NOT xWrite THEN
    CASE eArea OF
    E_MbArea.COIL:             stJob.byFunction := 1;
    E_MbArea.DISCRETE_INPUT:   stJob.byFunction := 2;
    E_MbArea.HOLDING_REGISTER: stJob.byFunction := 3;
    E_MbArea.INPUT_REGISTER:   stJob.byFunction := 4;
    END_CASE
    RETURN;
END_IF

// Schreiben: Bits (Coils) bzw. Register packen
IF xBits THEN
    pElem := pData + uiChunkStart;
    IF uiChunkCount = 1 AND NOT xForceMultiple THEN
        // einzelner Coil mit FC 05: 16#FF00 = EIN, 16#0000 = AUS
        stJob.byFunction := 5;
        IF pElem^ <> 0 THEN
            stJob.abyData[0] := 16#FF;
        ELSE
            stJob.abyData[0] := 16#00;
        END_IF
        stJob.abyData[1] := 16#00;
        stJob.uiDataLen := 2;
    ELSE
        // mehrere Coils mit FC 15: ein Bit je Element, LSB zuerst
        stJob.byFunction := 15;
        stJob.uiDataLen := (uiChunkCount + 7) / 8;
        FOR i := 0 TO stJob.uiDataLen - 1 DO
            stJob.abyData[i] := 0;
        END_FOR
        FOR i := 0 TO uiChunkCount - 1 DO
            IF pElem[i] <> 0 THEN
                stJob.abyData[i / 8] := stJob.abyData[i / 8] OR SHL(BYTE#1, i MOD 8);
            END_IF
        END_FOR
    END_IF
ELSE
    // Register: jedes Element ins Busformat wandeln
    uiPos := 0;
    FOR i := 0 TO uiChunkCount - 1 DO
        pElem := pData + (uiChunkStart + i) * uiElemSize;
        uiPos := uiPos + FC_MbHostToWire(pElem, uiElemSize, eDataType = E_MbDataType.SINT_, eByteOrder, ADR(stJob.abyData[uiPos]));
    END_FOR
    stJob.uiDataLen := uiPos;
    // ein Register mit FC 06, sonst FC 16
    IF stJob.uiQuantity = 1 AND NOT xForceMultiple THEN
        stJob.byFunction := 6;
    ELSE
        stJob.byFunction := 16;
    END_IF
END_IF
END_METHOD

METHOD PRIVATE CheckConfig : E_MbError
// Parameter pruefen und Element-/Registeranzahl berechnen; Rueckgabe NONE oder Fehlercode
VAR
    uiMaxElem : UINT;
END_VAR

// Kopf und Variable vorhanden?
CheckConfig := E_MbError.NONE;
IF itfMaster = 0 THEN
    CheckConfig := E_MbError.NO_MASTER;
    RETURN;
END_IF
IF pData = 0 OR diSize <= 0 THEN
    CheckConfig := E_MbError.INVALID_PARAMETER;
    RETURN;
END_IF

// Datentyp bekannt?
uiElemSize := FC_MbElementSize(eDataType);
IF uiElemSize = 0 THEN
    CheckConfig := E_MbError.UNSUPPORTED_TYPE;
    RETURN;
END_IF
// Einzelwert: Typklasse muss passen. Array: Elementtyp kommt aus eDataType.
IF eClass <> __SYSTEM.TYPE_CLASS.TYPE_ARRAY AND NOT FC_MbTypeMatches(eClass, eDataType) THEN
    CheckConfig := E_MbError.TYPE_MISMATCH;
    RETURN;
END_IF
// Groesse muss ein Vielfaches der Elementgroesse sein
IF (diSize MOD UINT_TO_DINT(uiElemSize)) <> 0 OR diSize / UINT_TO_DINT(uiElemSize) > 65535 THEN
    CheckConfig := E_MbError.SIZE_MISMATCH;
    RETURN;
END_IF

// BOOL nur auf Bitbereichen, Schreiben nur auf beschreibbaren Bereichen
xBits := (eDataType = E_MbDataType.BOOL_);
IF xBits <> ((eArea = E_MbArea.COIL) OR (eArea = E_MbArea.DISCRETE_INPUT)) THEN
    CheckConfig := E_MbError.AREA_MISMATCH;
    RETURN;
END_IF
IF xWrite AND ((eArea = E_MbArea.DISCRETE_INPUT) OR (eArea = E_MbArea.INPUT_REGISTER)) THEN
    CheckConfig := E_MbError.READ_ONLY_AREA;
    RETURN;
END_IF

// Element- und Registeranzahl berechnen
uiElementCount := DINT_TO_UINT(diSize / UINT_TO_DINT(uiElemSize));
IF xBits THEN
    uiRegsPerElem := 1;
ELSE
    uiRegsPerElem := MAX(1, uiElemSize / 2);
END_IF
uiRegisterCount := uiElementCount * uiRegsPerElem;

// letzte Adresse darf 65535 nicht ueberschreiten, mindestens ein Element je Telegramm
IF UINT_TO_UDINT(uiAddress) + UINT_TO_UDINT(uiRegisterCount) > 65536 THEN
    CheckConfig := E_MbError.INVALID_PARAMETER;
    RETURN;
END_IF
uiMaxElem := MaxElementsPerTelegram();
IF uiMaxElem = 0 THEN
    CheckConfig := E_MbError.INVALID_PARAMETER;
END_IF
END_METHOD

METHOD PRIVATE Finish
// Auftrag abschliessen: Ausgaenge und Zaehler setzen, zurueck in Ruhe
VAR_INPUT
    eResult : E_MbError;
END_VAR

// Ergebnis ausgeben
eError := eResult;
xDone := (eResult = E_MbError.NONE);
xError := NOT xDone;

// Zaehler und Aenderungserkennung nachfuehren
IF xDone THEN
    udiOkCount := udiOkCount + 1;
    IF eMode = E_MbMode.WRITE_ON_CHANGE THEN
        xHashValid := TRUE;
    END_IF
ELSE
    udiErrorCount := udiErrorCount + 1;
    IF eResult <> E_MbError.EXCEPTION THEN
        byException := 0;
    END_IF
    IF eMode = E_MbMode.WRITE_ON_CHANGE THEN
        xHashValid := FALSE;     // bei Fehler erneut schreiben
    END_IF
END_IF
xBusy := FALSE;
eState := E_MbValueState.IDLE;
END_METHOD

METHOD PRIVATE HashData : DWORD
// FNV-1a ueber den Speicher der Variable, zur Erkennung von Wertaenderungen
VAR
    i : DINT;
    h : DWORD := 16#811C9DC5;
END_VAR

// Alle Byte der Variable einrechnen
IF pData <> 0 THEN
    FOR i := 0 TO diSize - 1 DO
        h := (h XOR pData[i]) * 16#01000193;
    END_FOR
END_IF
HashData := h;
END_METHOD

METHOD PRIVATE MaxElementsPerTelegram : UINT
// Hoechstzahl Elemente je Telegramm nach Modbus-Grenzen (GVL_MbConst)

// Grenze je Bereich und Richtung
IF xBits THEN
    IF xWrite THEN
        MaxElementsPerTelegram := GVL_MbConst.MB_MAX_WRITE_BITS;
    ELSE
        MaxElementsPerTelegram := GVL_MbConst.MB_MAX_READ_BITS;
    END_IF
ELSE
    IF xWrite THEN
        MaxElementsPerTelegram := GVL_MbConst.MB_MAX_WRITE_REGS / uiRegsPerElem;
    ELSE
        MaxElementsPerTelegram := GVL_MbConst.MB_MAX_READ_REGS / uiRegsPerElem;
    END_IF
END_IF
END_METHOD

METHOD PRIVATE StoreChunk
// Gelesene Daten des aktuellen Abschnitts in die Variable am ANY-Eingang kopieren
VAR
    i     : UINT;
    uiPos : UINT;
    pElem : POINTER TO BYTE;
END_VAR

// Bits: je Element ein BOOL setzen
IF xBits THEN
    pElem := pData + uiChunkStart;
    FOR i := 0 TO uiChunkCount - 1 DO
        IF (stJob.abyData[i / 8] AND SHL(BYTE#1, i MOD 8)) <> 0 THEN
            pElem[i] := 1;
        ELSE
            pElem[i] := 0;
        END_IF
    END_FOR
ELSE
    // Register: jedes Element aus dem Busformat wandeln
    uiPos := 0;
    FOR i := 0 TO uiChunkCount - 1 DO
        pElem := pData + (uiChunkStart + i) * uiElemSize;
        uiPos := uiPos + FC_MbWireToHost(ADR(stJob.abyData[uiPos]), uiElemSize, eByteOrder, pElem);
    END_FOR
END_IF
END_METHOD
END_FUNCTION_BLOCK
