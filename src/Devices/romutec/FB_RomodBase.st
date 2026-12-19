FUNCTION_BLOCK FB_RomodBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_Romutec (Namespace PAMBR), benoetigt PA_Modbus (PAMB)
Baustein:		FB_RomodBase
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Gemeinsame Basis aller romod-Geraeteinstanzen (romutec, Modbus RTU).
Die Module kennen nur FC 03/06/16 (Holding Register).
Registernummern "R xxx" aus der romutec-Doku; Telegrammadresse = R + iAddrOffset.
Liest zyklisch Modultyp (R10) und Firmware (R12) und prueft den Typ.
Konfiguration: Die Ableitung traegt ihre Register mit CfgSet ein (vor SUPER^()).
Geschrieben wird nur auf Flanke xWriteConfig, Register fuer Register (viele liegen im EEPROM).
Gelesen wird einmal, sobald das Modul online ist, nach jedem Schreiben und auf Flanke xReadConfig.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR_INPUT
    itfMaster   : PAMB.I_MbMaster;      // Kopf (RTU oder TCP-Gateway)
    xEnable     : BOOL := TRUE;
    byUnitId    : BYTE := 1;            // Adresse am DIP-Schalter (0..254)
    tInterval   : TIME := T#200MS;      // Abfragezyklus der Prozesswerte
    iAddrOffset : INT := 0;             // Korrektur, falls R-Nummern 1-basiert sind (dann -1)
    stCommonCfg : ST_RomodCommonCfg;    // Baudrate, Autobauding, Bus-Timeout
    xWriteConfig: BOOL;                 // Flanke: komplette Konfiguration schreiben
    xReadConfig : BOOL;                 // Flanke: Konfiguration neu lesen
    xLampTest   : BOOL;                 // Flanke: Lampentest (R6 = 10)
END_VAR
VAR_OUTPUT
    xOnline      : BOOL;                // Modul antwortet
    xTypeOk      : BOOL;                // Modultyp (R10) passt zum Baustein
    uiModuleType : UINT;                // z. B. 5116 = 16DI
    uiFirmware   : UINT;
    xError       : BOOL;                // Kommunikations- oder Typfehler
    stCommonCfgActual : ST_RomodCommonCfg;
    xConfigBusy     : BOOL;
    xConfigValid    : BOOL;             // Ist-Konfiguration gelesen
    xConfigMismatch : BOOL;             // Ist weicht von Vorgabe ab
    xConfigError    : BOOL;             // letzter Konfig-Vorgang mit Fehler
    uiConfigErrorReg: UINT;             // Register, bei dem der Fehler auftrat
END_VAR
VAR
    uiTypeA  : UINT;                    // erwarteter Modultyp (setzt die Ableitung)
    uiTypeB  : UINT;                    // zweiter zulaessiger Typ (z. B. 8DO-R)
    uiTypeReg  : UINT := 10;            // Register Modultyp (romod R10, FBX 5527)
    uiFwReg    : UINT := 12;            // Register Firmware (romod R12, FBX 5528)
    uiLampReg  : UINT := 6;             // Befehlsregister Lampentest, 0 = Ableitung macht es selbst
    xCommonCfg : BOOL := TRUE;          // Index 1..3 = R2/R3/R4 (romod); FALSE: Ableitung nutzt 1..3 selbst
    fbType   : PAMB.FB_MbValue;
    fbFw     : PAMB.FB_MbValue;
    fbLamp   : PAMB.FB_MbValue;
    wLampCmd : WORD := 10;

    // Konfigurationsliste
    auiCfgReg : ARRAY[1..CFG_MAX] OF UINT;
    awCfgSet  : ARRAY[1..CFG_MAX] OF WORD;
    awCfgAct  : ARRAY[1..CFG_MAX] OF WORD;
    uiCfgCount: UINT;                   // hoechster benutzter Index
    fbCfgWr   : PAMB.FB_MbValue;
    fbCfgRd   : PAMB.FB_MbValue;
    wCfgWr    : WORD;
    wCfgRd    : WORD;
    uiCfgIdx  : UINT;
    iCfgState : INT;                    // 0 Ruhe, 10/11/12 schreiben, 20/21/22 lesen
    udiCntOk  : UDINT;
    udiCntErr : UDINT;
    xCfgExec  : BOOL;
    xReadPending : BOOL := TRUE;
    rtWrite   : R_TRIG;
    rtRead    : R_TRIG;
    uiK       : UINT;
END_VAR
VAR CONSTANT
    CFG_MAX : UINT := 40;
END_VAR

// Modultyp lesen (zyklisch alle 10 s)
fbType(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := uiModuleType,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(uiTypeReg),
    eDataType := PAMB.E_MbDataType.UINT_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := T#10S);

// Firmwarestand lesen (zyklisch alle 60 s)
fbFw(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := uiFirmware,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(uiFwReg),
    eDataType := PAMB.E_MbDataType.UINT_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := T#60S);

// Lampentest auf Flanke xLampTest (entfaellt, wenn die Ableitung ihn selbst macht)
fbLamp(
    itfMaster := itfMaster,
    xEnable   := xEnable AND uiLampReg <> 0,
    anyValue  := wLampCmd,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(uiLampReg),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.WRITE_TRIGGER,
    xExecute  := xLampTest);

// Online-Status und Typpruefung
xOnline := xEnable AND fbType.udiOkCount > 0 AND NOT fbType.xError;
xTypeOk := uiModuleType <> 0 AND (uiModuleType = uiTypeA OR uiModuleType = uiTypeB);

// gemeinsame Register auf Index 1..3
IF xCommonCfg THEN
    CfgSet(1, 2, stCommonCfg.uiBaudrate);     // erst Baudrate, dann Autobauding (Reihenfolge wichtig)
    CfgSet(2, 3, stCommonCfg.uiAutobaud);
    CfgSet(3, 4, stCommonCfg.uiBusTimeout);
END_IF

// ---- Ablauf Konfiguration ----
// Flanken auswerten, Lesen anfordern
rtWrite(CLK := xWriteConfig);
rtRead(CLK := xReadConfig);
IF rtRead.Q THEN
    xReadPending := TRUE;
END_IF
IF NOT xOnline THEN
    xReadPending := TRUE;          // nach Wiederkehr neu lesen
END_IF

// Schrittkette: 0 Ruhe, 10..12 Register schreiben, 20..22 Register lesen
CASE iCfgState OF
0:  xCfgExec := FALSE;
    IF xOnline AND xTypeOk THEN
        IF rtWrite.Q THEN
            uiCfgIdx := 1; xConfigError := FALSE; uiConfigErrorReg := 0;
            iCfgState := 10;
        ELSIF xReadPending THEN
            uiCfgIdx := 1; xConfigError := FALSE; uiConfigErrorReg := 0;
            iCfgState := 20;
        END_IF
    END_IF

10: // naechstes Register schreiben
    WHILE uiCfgIdx <= uiCfgCount AND_THEN auiCfgReg[uiCfgIdx] = 0 DO
        uiCfgIdx := uiCfgIdx + 1;
    END_WHILE
    IF uiCfgIdx > uiCfgCount THEN
        xReadPending := TRUE;
        iCfgState := 0;
    ELSE
        wCfgWr := awCfgSet[uiCfgIdx];
        udiCntOk := fbCfgWr.udiOkCount; udiCntErr := fbCfgWr.udiErrorCount;
        xCfgExec := FALSE;
        iCfgState := 11;
    END_IF
11: xCfgExec := TRUE;
    iCfgState := 12;
12: IF fbCfgWr.udiOkCount <> udiCntOk THEN
        uiCfgIdx := uiCfgIdx + 1; iCfgState := 10;
    ELSIF fbCfgWr.udiErrorCount <> udiCntErr THEN
        xConfigError := TRUE; uiConfigErrorReg := auiCfgReg[uiCfgIdx];
        uiCfgIdx := uiCfgIdx + 1; iCfgState := 10;
    END_IF

20: // naechstes Register lesen
    WHILE uiCfgIdx <= uiCfgCount AND_THEN auiCfgReg[uiCfgIdx] = 0 DO
        uiCfgIdx := uiCfgIdx + 1;
    END_WHILE
    IF uiCfgIdx > uiCfgCount THEN
        xReadPending := FALSE;
        xConfigValid := NOT xConfigError;
        iCfgState := 0;
    ELSE
        udiCntOk := fbCfgRd.udiOkCount; udiCntErr := fbCfgRd.udiErrorCount;
        xCfgExec := FALSE;
        iCfgState := 21;
    END_IF
21: xCfgExec := TRUE;
    iCfgState := 22;
22: IF fbCfgRd.udiOkCount <> udiCntOk THEN
        awCfgAct[uiCfgIdx] := wCfgRd;
        uiCfgIdx := uiCfgIdx + 1; iCfgState := 20;
    ELSIF fbCfgRd.udiErrorCount <> udiCntErr THEN
        xConfigError := TRUE; uiConfigErrorReg := auiCfgReg[uiCfgIdx];
        uiCfgIdx := uiCfgIdx + 1; iCfgState := 20;
    END_IF
END_CASE
// Baustein gesperrt: Schrittkette zuruecksetzen
IF NOT xEnable THEN
    iCfgState := 0; xCfgExec := FALSE;
END_IF

// Einzelregister fuer den Konfigurationsablauf schreiben
fbCfgWr(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := wCfgWr,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(auiCfgReg[LIMIT(1, uiCfgIdx, CFG_MAX)]),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.WRITE_TRIGGER,
    xExecute  := xCfgExec AND iCfgState >= 10 AND iCfgState < 20);

// Einzelregister fuer den Konfigurationsablauf lesen
fbCfgRd(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := wCfgRd,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(auiCfgReg[LIMIT(1, uiCfgIdx, CFG_MAX)]),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.READ_TRIGGER,
    xExecute  := xCfgExec AND iCfgState >= 20);
xConfigBusy := iCfgState <> 0;

// Ist-Werte gemeinsam
IF xCommonCfg THEN
    stCommonCfgActual.uiBaudrate   := WORD_TO_UINT(awCfgAct[1]);
    stCommonCfgActual.uiAutobaud   := WORD_TO_UINT(awCfgAct[2]);
    stCommonCfgActual.uiBusTimeout := WORD_TO_UINT(awCfgAct[3]);
END_IF

// Vorgabe und Ist-Konfiguration vergleichen
xConfigMismatch := FALSE;
IF xConfigValid THEN
    FOR uiK := 1 TO uiCfgCount DO
        IF auiCfgReg[uiK] <> 0 AND awCfgAct[uiK] <> awCfgSet[uiK] THEN
            xConfigMismatch := TRUE;
        END_IF
    END_FOR
END_IF

// Sammelfehler: keine Antwort oder falscher Modultyp
xError := xEnable AND (fbType.xError OR (fbType.udiOkCount > 0 AND NOT xTypeOk));

METHOD PROTECTED BitsToWord : WORD
// BOOL-Array (ab pBits, uiCount Elemente) in ein WORD packen, Element 0 = Bit 0
VAR_INPUT
    pBits  : POINTER TO BOOL;
    uiCount: UINT;
END_VAR
VAR
    i : UINT;
END_VAR
BitsToWord := 0;
IF pBits = 0 THEN RETURN; END_IF
FOR i := 0 TO uiCount - 1 DO
    IF pBits[i] THEN
        BitsToWord := BitsToWord OR SHL(WORD#1, i);
    END_IF
END_FOR
END_METHOD

METHOD PROTECTED CfgAct : UINT
// Gelesenen Ist-Wert eines Konfigurationsregisters holen
VAR_INPUT
    uiIdx : UINT;
END_VAR
IF uiIdx < 1 OR uiIdx > CFG_MAX THEN RETURN; END_IF
CfgAct := WORD_TO_UINT(awCfgAct[uiIdx]);
END_METHOD

METHOD PROTECTED CfgSet
// Konfigurationsregister eintragen (Index 1..3 belegt die Basis, Ableitungen ab 4)
VAR_INPUT
    uiIdx  : UINT;
    uiReg  : UINT;     // Registernummer laut Doku
    uiValue: UINT;     // Sollwert (WORD-Masken mit WORD_TO_UINT uebergeben)
END_VAR
IF uiIdx < 1 OR uiIdx > CFG_MAX THEN RETURN; END_IF
auiCfgReg[uiIdx] := uiReg;
awCfgSet[uiIdx]  := UINT_TO_WORD(uiValue);
IF uiIdx > uiCfgCount THEN
    uiCfgCount := uiIdx;
END_IF
END_METHOD

METHOD GetStatus : ST_RomodStatus
// Liefert den gemeinsamen Status fuer GVL / Visualisierung
GetStatus.xOnline         := xOnline;
GetStatus.xTypeOk         := xTypeOk;
GetStatus.xError          := xError;
GetStatus.uiModuleType    := uiModuleType;
GetStatus.uiFirmware      := uiFirmware;
GetStatus.xConfigMismatch := xConfigMismatch;
END_METHOD

METHOD PROTECTED RegAdr : UINT
// Telegrammadresse aus der Registernummer der Doku
VAR_INPUT
    uiReg : UINT;      // Registernummer laut Doku
END_VAR
RegAdr := INT_TO_UINT(UINT_TO_INT(uiReg) + iAddrOffset);
END_METHOD

METHOD PROTECTED WordToBits
// WORD in ein BOOL-Array (ab pBits, uiCount Elemente) zerlegen, Bit 0 = Element 0
VAR_INPUT
    wValue : WORD;
    pBits  : POINTER TO BOOL;   // erstes Element des Ziel-Arrays
    uiCount: UINT;
END_VAR
VAR
    i : UINT;
END_VAR
IF pBits = 0 THEN RETURN; END_IF
FOR i := 0 TO uiCount - 1 DO
    pBits[i] := (wValue AND SHL(WORD#1, i)) <> 0;
END_FOR
END_METHOD
END_FUNCTION_BLOCK
