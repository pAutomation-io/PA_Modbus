FUNCTION_BLOCK FB_BelimoBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_Belimo (Namespace PAMBB), benoetigt PA_Modbus (PAMB)
Baustein:		FB_BelimoBase
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Gemeinsame Basis aller Belimo-Geraeteinstanzen (Modbus RTU).
Grundlage: Belimo Modbus-Schnittstellenbeschreibungen (Interface description).
Belimo zaehlt Register ab 1 (Register No.), im Telegramm steht Register No. - 1 (Address).
Die Bausteine arbeiten mit den Registernummern der Doku, RegAdr() rechnet um.
Alle Werte liegen in Holding Registern (FC 03/06), 65535 = Register nicht unterstuetzt.
Liest zyklisch die Serviceregister 100..104 (Busabschluss, Seriennummer, Firmware) und
leitet daraus xOnline ab. Geraete ohne Register 100 (z. B. CQ24A-BAC, 6-Weg-EPIV) setzen
xSvcFrom100 := FALSE, dann werden nur 101..104 gelesen.
Konfiguration: Die Ableitung traegt ihre Register mit CfgSet ein (vor SUPER^()).
Register > 100 liegen im nichtfluechtigen Speicher. Geschrieben wird deshalb nur auf
Flanke xWriteConfig, Register fuer Register. Gelesen wird einmal, sobald das Geraet online ist,
nach jedem Schreiben und auf Flanke xReadConfig.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR_INPUT
    itfMaster   : PAMB.I_MbMaster;      // Kopf (RTU, Werkseinstellung Belimo 38400 Bd 8N2)
    xEnable     : BOOL := TRUE;
    byUnitId    : BYTE := 1;            // Modbus-Adresse 1..247 (Werkseinstellung 1)
    tInterval   : TIME := T#1S;         // Abfragezyklus der Prozesswerte
    iAddrOffset : INT := 0;             // Korrektur der Adressierung, normal 0
    xWriteConfig: BOOL;                 // Flanke: komplette Konfiguration schreiben
    xReadConfig : BOOL;                 // Flanke: Konfiguration neu lesen
END_VAR
VAR_OUTPUT
    xOnline          : BOOL;            // Geraet antwortet
    xTypeOk          : BOOL := TRUE;    // Geraetetyp passt (Antriebe pruefen Register 4)
    xError           : BOOL;            // Kommunikations- oder Typfehler
    uiFirmware       : UINT;            // Register 104, z. B. 302 = 3.02
    auiSerial        : ARRAY[1..3] OF UINT;  // Seriennummer Teil 1, 2 und 4 (Register 101..103)
    xBusTermination  : BOOL;            // Register 100: 120-Ohm-Abschluss im Geraet aktiv
    xConfigBusy      : BOOL;
    xConfigValid     : BOOL;            // Ist-Konfiguration gelesen
    xConfigMismatch  : BOOL;            // Ist weicht von Vorgabe ab
    xConfigError     : BOOL;            // letzter Konfig-Vorgang mit Fehler
    uiConfigErrorReg : UINT;            // Registernummer, bei der der Fehler auftrat
END_VAR
VAR
    xFault   : BOOL;                    // Stoermeldung, setzt die Ableitung
    fbSvc    : PAMB.FB_MbValue;
    awSvc    : ARRAY[0..4] OF WORD;     // Register 100..104
    awSvc4   : ARRAY[1..4] OF WORD;     // Register 101..104 (Geraete ohne Register 100)
    xSvcFrom100 : BOOL := TRUE;         // setzt die Ableitung auf FALSE, wenn Register 100 fehlt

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

// Service-Register 100..104 bzw. 101..104 lesen, daraus Online-Status
IF xSvcFrom100 THEN
    // Register 100..104 lesen (zyklisch)
    fbSvc(
        itfMaster := itfMaster,
        xEnable   := xEnable,
        anyValue  := awSvc,
        byUnitId  := byUnitId,
        uiAddress := RegAdr(100),
        eDataType := PAMB.E_MbDataType.WORD_,
        eMode     := PAMB.E_MbMode.READ_CYCLIC,
        tInterval := T#10S);
ELSE
    fbSvc(
        itfMaster := itfMaster,
        xEnable   := xEnable,
        anyValue  := awSvc4,
        byUnitId  := byUnitId,
        uiAddress := RegAdr(101),
        eDataType := PAMB.E_MbDataType.WORD_,
        eMode     := PAMB.E_MbMode.READ_CYCLIC,
        tInterval := T#10S);
    awSvc[0] := 0;
    awSvc[1] := awSvc4[1]; awSvc[2] := awSvc4[2]; awSvc[3] := awSvc4[3]; awSvc[4] := awSvc4[4];
END_IF
xOnline := xEnable AND fbSvc.udiOkCount > 0 AND NOT fbSvc.xError;

// Rohwerte uebernehmen und skalieren
IF fbSvc.udiOkCount > 0 THEN
    xBusTermination := awSvc[0] = 1;
    auiSerial[1] := WORD_TO_UINT(awSvc[1]);
    auiSerial[2] := WORD_TO_UINT(awSvc[2]);
    auiSerial[3] := WORD_TO_UINT(awSvc[3]);
    uiFirmware   := WORD_TO_UINT(awSvc[4]);
END_IF

// ---- Ablauf Konfiguration ----
rtWrite(CLK := xWriteConfig);
rtRead(CLK := xReadConfig);
IF rtRead.Q THEN
    xReadPending := TRUE;
END_IF
IF NOT xOnline THEN
    xReadPending := TRUE;          // nach Wiederkehr neu lesen
END_IF

CASE iCfgState OF
0:  xCfgExec := FALSE;
    IF xOnline AND xTypeOk AND uiCfgCount > 0 THEN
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
IF NOT xEnable THEN
    iCfgState := 0; xCfgExec := FALSE;
END_IF

// Einzelregister fuer den Konfigurationsablauf schreiben und lesen
fbCfgWr(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := wCfgWr,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(auiCfgReg[LIMIT(1, uiCfgIdx, CFG_MAX)]),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.WRITE_TRIGGER,
    xExecute  := xCfgExec AND iCfgState >= 10 AND iCfgState < 20);

// Konfigurationsregister lesen (auf Anforderung)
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

// Vorgabe und Ist-Konfiguration vergleichen
xConfigMismatch := FALSE;
IF xConfigValid THEN
    FOR uiK := 1 TO uiCfgCount DO
        IF auiCfgReg[uiK] <> 0 AND awCfgAct[uiK] <> awCfgSet[uiK] THEN
            xConfigMismatch := TRUE;
        END_IF
    END_FOR
END_IF

// Sammelfehler: keine Antwort oder falscher Geraetetyp
xError := xEnable AND (fbSvc.xError OR (fbSvc.udiOkCount > 0 AND NOT xTypeOk));

METHOD PROTECTED CfgAct : UINT
// Gelesenen Ist-Wert eines Konfigurationsregisters holen
VAR_INPUT
    uiIdx : UINT;
END_VAR
IF uiIdx < 1 OR uiIdx > CFG_MAX THEN RETURN; END_IF
CfgAct := WORD_TO_UINT(awCfgAct[uiIdx]);
END_METHOD

METHOD PROTECTED CfgSet
// Konfigurationsregister eintragen. uiReg = 0 nimmt den Eintrag aus der Liste.
VAR_INPUT
    uiIdx  : UINT;
    uiReg  : UINT;     // Registernummer laut Doku (1-basiert)
    uiValue: UINT;
END_VAR
IF uiIdx < 1 OR uiIdx > CFG_MAX THEN RETURN; END_IF
auiCfgReg[uiIdx] := uiReg;
awCfgSet[uiIdx]  := UINT_TO_WORD(uiValue);
IF uiIdx > uiCfgCount THEN
    uiCfgCount := uiIdx;
END_IF
END_METHOD

METHOD GetStatus : ST_BelimoStatus
// Liefert den gemeinsamen Status fuer GVL / Visualisierung
GetStatus.xOnline         := xOnline;
GetStatus.xTypeOk         := xTypeOk;
GetStatus.xError          := xError;
GetStatus.xFault          := xFault;
GetStatus.uiFirmware      := uiFirmware;
GetStatus.xConfigMismatch := xConfigMismatch;
END_METHOD

METHOD PROTECTED RegAdr : UINT
// Telegrammadresse aus der Registernummer der Doku (Address = Register No. - 1)
VAR_INPUT
    uiReg : UINT;      // Registernummer laut Doku
END_VAR
RegAdr := INT_TO_UINT(UINT_TO_INT(uiReg) - 1 + iAddrOffset);
END_METHOD

METHOD PROTECTED PctToReg : UINT
// Prozent (0..100 %) in Registerwert 0..10000 (Skalierung 0,01 %)
VAR_INPUT
    rPct : REAL;
END_VAR
PctToReg := REAL_TO_UINT(LIMIT(0.0, rPct, 100.0) * 100.0);
END_METHOD

METHOD PROTECTED RegToPct : REAL
// Registerwert mit Skalierung 0,01 in REAL, 65535 (nicht unterstuetzt) ergibt 0
VAR_INPUT
    wValue : WORD;
END_VAR
IF wValue = 16#FFFF THEN
    RegToPct := 0.0;
ELSE
    RegToPct := UINT_TO_REAL(WORD_TO_UINT(wValue)) * 0.01;
END_IF
END_METHOD

METHOD PROTECTED Reg32U : REAL
// 32-Bit-Wert ohne Vorzeichen aus zwei Registern, niederwertiges Wort zuerst (Belimo: LSW first).
// 16#FFFF_FFFF (nicht unterstuetzt) ergibt 0.
VAR_INPUT
    wLow   : WORD;
    wHigh  : WORD;
    rScale : REAL;     // z. B. 0.001
END_VAR
IF wLow = 16#FFFF AND wHigh = 16#FFFF THEN
    Reg32U := 0.0;
ELSE
    Reg32U := UDINT_TO_REAL(SHL(WORD_TO_UDINT(wHigh), 16) OR WORD_TO_UDINT(wLow)) * rScale;
END_IF
END_METHOD

METHOD PROTECTED Reg32S : REAL
// 32-Bit-Wert mit Vorzeichen aus zwei Registern, LSW first
VAR_INPUT
    wLow   : WORD;
    wHigh  : WORD;
    rScale : REAL;
END_VAR
Reg32S := DINT_TO_REAL(UDINT_TO_DINT(SHL(WORD_TO_UDINT(wHigh), 16) OR WORD_TO_UDINT(wLow))) * rScale;
END_METHOD

METHOD PROTECTED RegS16 : REAL
// 16-Bit-Wert mit Vorzeichen (Temperaturen, Differenzdruck), 16#FFFF (nicht unterstuetzt) ergibt 0
VAR_INPUT
    wValue : WORD;
    rScale : REAL;
END_VAR
IF wValue = 16#FFFF THEN
    RegS16 := 0.0;
ELSE
    RegS16 := INT_TO_REAL(WORD_TO_INT(wValue)) * rScale;
END_IF
END_METHOD

METHOD PROTECTED RegU16 : REAL
// 16-Bit-Wert ohne Vorzeichen mit Skalierung, 16#FFFF (nicht unterstuetzt) ergibt 0
VAR_INPUT
    wValue : WORD;
    rScale : REAL;
END_VAR
IF wValue = 16#FFFF THEN
    RegU16 := 0.0;
ELSE
    RegU16 := UINT_TO_REAL(WORD_TO_UINT(wValue)) * rScale;
END_IF
END_METHOD
END_FUNCTION_BLOCK
