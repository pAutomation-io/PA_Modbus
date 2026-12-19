FUNCTION_BLOCK FB_MbSlaveValue
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus (Namespace PAMB)
Baustein:		FB_MbSlaveValue
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Bildet einen Prozesswert (Einzelwert oder Array am ANY-Eingang) auf das Slave-Registerabbild ab.
TO_MASTER:   Steuerung -> Abbild, jeden Zyklus (Master liest den Wert)
FROM_MASTER: Abbild -> Steuerung, jeden Zyklus (Master schreibt den Wert).
             Beim ersten Zyklus wird der aktuelle Variablenwert als Startwert ins Abbild uebernommen.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			19.12.2026		Jens Pasch (pAutomation.io)						Erstellung (Stand PA_Modbus 1.0.1.0)

####################################################################################################################*)
VAR_INPUT
    itfImage   : I_MbSlaveImage;                       // Referenz auf das Registerabbild
    xEnable    : BOOL := TRUE;
    anyValue   : ANY;
    eArea      : E_MbArea := E_MbArea.HOLDING_REGISTER;
    uiAddress  : UINT;                                 // 0-basiert
    eDataType  : E_MbDataType := E_MbDataType.INT_;
    eByteOrder : E_MbByteOrder := E_MbByteOrder.BIG_ENDIAN;
    eMode      : E_MbSlaveMode := E_MbSlaveMode.TO_MASTER;
END_VAR
VAR_OUTPUT
    xError          : BOOL;
    eError          : E_MbError;
    xChanged        : BOOL;                            // FROM_MASTER: Master hat den Wert in diesem Zyklus geaendert
    uiElementCount  : UINT;
    uiRegisterCount : UINT;
END_VAR
VAR
    pData        : POINTER TO BYTE;
    diSize       : DINT;
    eClass       : __SYSTEM.TYPE_CLASS;
    uiElemSize   : UINT;
    uiRegsPerElem: UINT;
    xBits        : BOOL;
    xInitDone    : BOOL;
    dwHashOld    : DWORD;
END_VAR

// ANY-Eingang auswerten
xChanged := FALSE;
pData := anyValue.pValue;
diSize := anyValue.diSize;
eClass := anyValue.TypeClass;

// Gesperrt: beim naechsten Freigeben Startwert erneut uebernehmen
IF NOT xEnable THEN
    xInitDone := FALSE;
    RETURN;
END_IF

// Konfiguration pruefen
eError := CheckConfig();
xError := (eError <> E_MbError.NONE);
IF xError THEN
    RETURN;
END_IF

// TO_MASTER jeden Zyklus, FROM_MASTER nur einmal als Startwert: Variable -> Abbild
IF eMode = E_MbSlaveMode.TO_MASTER OR NOT xInitDone THEN
    IF NOT ToImage() THEN
        eError := E_MbError.INVALID_PARAMETER;
        xError := TRUE;
        RETURN;
    END_IF
    xInitDone := TRUE;
END_IF

// FROM_MASTER: Abbild -> Variable, Aenderung ueber Pruefsumme erkennen
IF eMode = E_MbSlaveMode.FROM_MASTER THEN
    dwHashOld := HashData();
    IF NOT FromImage() THEN
        eError := E_MbError.INVALID_PARAMETER;
        xError := TRUE;
        RETURN;
    END_IF
    xChanged := (HashData() <> dwHashOld);
END_IF

METHOD PRIVATE CheckConfig : E_MbError
// Parameter pruefen und Element-/Registeranzahl berechnen; Rueckgabe NONE oder Fehlercode

// Abbild und Variable vorhanden?
CheckConfig := E_MbError.NONE;
IF itfImage = 0 THEN
    CheckConfig := E_MbError.NO_MASTER;
    RETURN;
END_IF
IF pData = 0 OR diSize <= 0 THEN
    CheckConfig := E_MbError.INVALID_PARAMETER;
    RETURN;
END_IF

// Datentyp, Typklasse und Groesse pruefen
uiElemSize := FC_MbElementSize(eDataType);
IF uiElemSize = 0 THEN
    CheckConfig := E_MbError.UNSUPPORTED_TYPE;
    RETURN;
END_IF
IF eClass <> __SYSTEM.TYPE_CLASS.TYPE_ARRAY AND NOT FC_MbTypeMatches(eClass, eDataType) THEN
    CheckConfig := E_MbError.TYPE_MISMATCH;
    RETURN;
END_IF
IF (diSize MOD UINT_TO_DINT(uiElemSize)) <> 0 OR diSize / UINT_TO_DINT(uiElemSize) > 65535 THEN
    CheckConfig := E_MbError.SIZE_MISMATCH;
    RETURN;
END_IF

// BOOL nur auf Bitbereichen; FROM_MASTER nur auf Bereichen, die der Master schreiben kann
xBits := (eDataType = E_MbDataType.BOOL_);
IF xBits <> ((eArea = E_MbArea.COIL) OR (eArea = E_MbArea.DISCRETE_INPUT)) THEN
    CheckConfig := E_MbError.AREA_MISMATCH;
    RETURN;
END_IF
IF eMode = E_MbSlaveMode.FROM_MASTER AND ((eArea = E_MbArea.DISCRETE_INPUT) OR (eArea = E_MbArea.INPUT_REGISTER)) THEN
    CheckConfig := E_MbError.READ_ONLY_AREA;      // Master kann diese Bereiche nicht schreiben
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
END_METHOD

METHOD PRIVATE FromImage : BOOL
// Werte aus dem Abbild in die Variable kopieren (mit Byte-Reihenfolge eByteOrder); FALSE bei Bereichsfehler
VAR
    i      : UINT;
    j      : UINT;
    abyW   : ARRAY[0..7] OF BYTE;
    awR    : ARRAY[0..3] OF WORD;
END_VAR

// Bits direkt kopieren
IF xBits THEN
    FromImage := itfImage.ReadBits(eArea, uiAddress, uiElementCount, pData);
    RETURN;
END_IF

// Register je Element lesen, ins Busformat legen und in den Steuerungsspeicher wandeln
FromImage := TRUE;
FOR i := 0 TO uiElementCount - 1 DO
    IF NOT itfImage.ReadRegs(eArea, uiAddress + i * uiRegsPerElem, uiRegsPerElem, ADR(awR)) THEN
        FromImage := FALSE;
        RETURN;
    END_IF
    FOR j := 0 TO uiRegsPerElem - 1 DO
        abyW[2 * j] := WORD_TO_BYTE(SHR(awR[j], 8));
        abyW[2 * j + 1] := WORD_TO_BYTE(awR[j]);
    END_FOR
    FC_MbWireToHost(ADR(abyW), uiElemSize, eByteOrder, pData + i * uiElemSize);
END_FOR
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

METHOD PRIVATE ToImage : BOOL
// Werte der Variable ins Abbild schreiben (mit Byte-Reihenfolge eByteOrder); FALSE bei Bereichsfehler
VAR
    i      : UINT;
    j      : UINT;
    abyW   : ARRAY[0..7] OF BYTE;
    awR    : ARRAY[0..3] OF WORD;
END_VAR

// Bits direkt kopieren
IF xBits THEN
    ToImage := itfImage.WriteBits(eArea, uiAddress, uiElementCount, pData);
    RETURN;
END_IF

// Je Element ins Busformat wandeln, zu Registern zusammensetzen und schreiben
ToImage := TRUE;
FOR i := 0 TO uiElementCount - 1 DO
    FC_MbHostToWire(pData + i * uiElemSize, uiElemSize, eDataType = E_MbDataType.SINT_, eByteOrder, ADR(abyW));
    FOR j := 0 TO uiRegsPerElem - 1 DO
        awR[j] := SHL(BYTE_TO_WORD(abyW[2 * j]), 8) OR BYTE_TO_WORD(abyW[2 * j + 1]);
    END_FOR
    IF NOT itfImage.WriteRegs(eArea, uiAddress + i * uiRegsPerElem, uiRegsPerElem, ADR(awR)) THEN
        ToImage := FALSE;
        RETURN;
    END_IF
END_FOR
END_METHOD
END_FUNCTION_BLOCK
