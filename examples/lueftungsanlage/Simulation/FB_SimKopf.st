FUNCTION_BLOCK FB_SimKopf IMPLEMENTS PAMB.I_MbMaster
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Baustein:		FB_SimKopf
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Ersatz fuer FB_MbTcpMaster und FB_MbRtuMaster ohne Netzwerk und Schnittstelle. Beantwortet Modbus-Auftraege sofort aus
einem Speicherabbild je Adresse 1..5. Die Geraetebausteine merken keinen Unterschied, weil beide Seiten I_MbMaster nutzen.
Nur fuer dieses Beispiel, fuer echte Slaves gibt es FB_MbTcpSlave und FB_MbRtuSlave.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			27.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR_INPUT
    axAusfall   : ARRAY[1..UNITS] OF BOOL;                   // Geraet antwortet nicht (Timeout)
END_VAR
VAR_OUTPUT
    udiAnfragen : UDINT;                                     // beantwortete Auftraege
END_VAR
VAR
    awHolding   : ARRAY[1..UNITS, 0..MAX_HOLDING] OF WORD;   // Holding Register je Adresse
    awInput     : ARRAY[1..UNITS, 0..MAX_SONST] OF WORD;     // Input Register
    axCoil      : ARRAY[1..UNITS, 0..MAX_SONST] OF BOOL;     // Coils
    axDiscrete  : ARRAY[1..UNITS, 0..MAX_SONST] OF BOOL;     // Discrete Inputs
END_VAR
VAR CONSTANT
    UNITS       : UINT := 5;
    MAX_HOLDING : UINT := 10299;
    MAX_SONST   : UINT := 99;
END_VAR

// Kein zyklischer Code, die Arbeit macht die Methode Submit
;

METHOD Submit : BOOL
// I_MbMaster: Auftrag sofort ausfuehren
VAR_INPUT
    pJob : POINTER TO PAMB.ST_MbJob;
END_VAR
VAR
    uiUnit : UINT;
    uiMax  : UINT;
    uiReg  : UINT;
    wWert  : WORD;
    xBit   : BOOL;
    i      : UINT;
END_VAR

Submit := pJob <> 0;
IF pJob = 0 THEN
    RETURN;
END_IF
pJob^.byException := 0;
pJob^.eState := PAMB.E_MbJobState.ERROR;

// Unbekannte Adresse oder ausgefallenes Geraet: Timeout wie auf der Leitung
uiUnit := BYTE_TO_UINT(pJob^.byUnitId);
IF uiUnit < 1 OR uiUnit > UNITS THEN
    pJob^.eError := PAMB.E_MbError.TIMEOUT;
    RETURN;
END_IF
IF axAusfall[uiUnit] THEN
    pJob^.eError := PAMB.E_MbError.TIMEOUT;
    RETURN;
END_IF

// Bereich pruefen, ausserhalb antwortet das Geraet mit Exception 2 (ungueltige Adresse)
uiMax := MAX_SONST;
IF pJob^.byFunction = 3 OR pJob^.byFunction = 6 OR pJob^.byFunction = 16 THEN
    uiMax := MAX_HOLDING;
END_IF
IF pJob^.uiQuantity < 1 OR UINT_TO_UDINT(pJob^.uiAddress) + pJob^.uiQuantity > UINT_TO_UDINT(uiMax) + 1 THEN
    pJob^.eError := PAMB.E_MbError.EXCEPTION;
    pJob^.byException := 2;
    RETURN;
END_IF

CASE pJob^.byFunction OF
1, 2:
    // Bits lesen, gepackt mit Bit 0 zuerst
    pJob^.uiDataLen := (pJob^.uiQuantity + 7) / 8;
    FOR i := 0 TO pJob^.uiDataLen - 1 DO
        pJob^.abyData[i] := 0;
    END_FOR
    FOR i := 0 TO pJob^.uiQuantity - 1 DO
        IF pJob^.byFunction = 1 THEN
            xBit := axCoil[uiUnit, pJob^.uiAddress + i];
        ELSE
            xBit := axDiscrete[uiUnit, pJob^.uiAddress + i];
        END_IF
        IF xBit THEN
            pJob^.abyData[i / 8] := pJob^.abyData[i / 8] OR SHL(BYTE#1, i MOD 8);
        END_IF
    END_FOR

3, 4:
    // Register lesen, High-Byte zuerst
    pJob^.uiDataLen := 2 * pJob^.uiQuantity;
    FOR i := 0 TO pJob^.uiQuantity - 1 DO
        uiReg := pJob^.uiAddress + i;
        IF pJob^.byFunction = 3 THEN
            wWert := awHolding[uiUnit, uiReg];
        ELSE
            wWert := awInput[uiUnit, uiReg];
        END_IF
        pJob^.abyData[2 * i] := WORD_TO_BYTE(SHR(wWert, 8));
        pJob^.abyData[2 * i + 1] := WORD_TO_BYTE(wWert);
    END_FOR

5:
    // Einzelnen Coil schreiben
    axCoil[uiUnit, pJob^.uiAddress] := pJob^.abyData[0] = 16#FF;

6, 16:
    // Register schreiben
    FOR i := 0 TO pJob^.uiQuantity - 1 DO
        awHolding[uiUnit, pJob^.uiAddress + i] := SHL(BYTE_TO_WORD(pJob^.abyData[2 * i]), 8) OR BYTE_TO_WORD(pJob^.abyData[2 * i + 1]);
    END_FOR
ELSE
    // Funktionscode wird im Beispiel nicht gebraucht: Exception 1
    pJob^.eError := PAMB.E_MbError.EXCEPTION;
    pJob^.byException := 1;
    RETURN;
END_CASE

// Auftrag erledigt
udiAnfragen := udiAnfragen + 1;
pJob^.eError := PAMB.E_MbError.NONE;
pJob^.eState := PAMB.E_MbJobState.DONE;
END_METHOD

METHOD SetHolding
// Holding Register im nachgebildeten Geraet setzen, uiAdresse = Adresse im Telegramm
VAR_INPUT
    uiUnit    : UINT;
    uiAdresse : UINT;
    wWert     : WORD;
END_VAR

IF uiUnit >= 1 AND uiUnit <= UNITS AND uiAdresse <= MAX_HOLDING THEN
    awHolding[uiUnit, uiAdresse] := wWert;
END_IF
END_METHOD

METHOD GetHolding : WORD
// Holding Register aus dem nachgebildeten Geraet lesen, uiAdresse = Adresse im Telegramm
VAR_INPUT
    uiUnit    : UINT;
    uiAdresse : UINT;
END_VAR

GetHolding := 0;
IF uiUnit >= 1 AND uiUnit <= UNITS AND uiAdresse <= MAX_HOLDING THEN
    GetHolding := awHolding[uiUnit, uiAdresse];
END_IF
END_METHOD

METHOD SetInput
// Input Register im nachgebildeten Geraet setzen, uiAdresse = Adresse im Telegramm
VAR_INPUT
    uiUnit    : UINT;
    uiAdresse : UINT;
    wWert     : WORD;
END_VAR

IF uiUnit >= 1 AND uiUnit <= UNITS AND uiAdresse <= MAX_SONST THEN
    awInput[uiUnit, uiAdresse] := wWert;
END_IF
END_METHOD

PROPERTY_GET IsConnected : BOOL
// Nachgebildeter Kopf ist immer verbunden
IsConnected := TRUE;
END_PROPERTY
END_FUNCTION_BLOCK
