// Wandelt ein Element aus dem Busformat in den Steuerungsspeicher.
// Rueckgabe: Anzahl gelesener Byte im Busformat.
{attribute 'hide'}
FUNCTION FC_MbWireToHost : UINT
VAR_INPUT
    pWire   : POINTER TO BYTE;
    uiSize  : UINT;            // 1, 2, 4 oder 8
    eOrder  : E_MbByteOrder;
    pHost   : POINTER TO BYTE;
END_VAR
VAR
    abyBe   : ARRAY[0..7] OF BYTE;
    uiLen   : UINT;
    i       : UINT;
    xLittle : BOOL;
END_VAR
xLittle := FC_MbHostIsLittleEndian();
IF uiSize = 1 THEN
    uiLen := 2;
ELSE
    uiLen := uiSize;
END_IF

FOR i := 0 TO uiLen - 1 DO
    abyBe[i] := pWire[FC_MbPerm(i, uiLen, eOrder)];
END_FOR

IF uiSize = 1 THEN
    pHost[0] := abyBe[1];
ELSE
    FOR i := 0 TO uiLen - 1 DO
        IF xLittle THEN
            pHost[i] := abyBe[uiLen - 1 - i];
        ELSE
            pHost[i] := abyBe[i];
        END_IF
    END_FOR
END_IF
FC_MbWireToHost := uiLen;
END_FUNCTION
