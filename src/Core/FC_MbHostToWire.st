// Wandelt ein Element aus dem Steuerungsspeicher ins Busformat.
// 8-Bit-Werte belegen ein ganzes Register (Wert im niederwertigen Byte).
// Rueckgabe: Anzahl geschriebener Byte im Busformat.
{attribute 'hide'}
FUNCTION FC_MbHostToWire : UINT
VAR_INPUT
    pHost    : POINTER TO BYTE;
    uiSize   : UINT;            // 1, 2, 4 oder 8
    xSigned8 : BOOL;            // SINT: Vorzeichen ins High-Byte erweitern
    eOrder   : E_MbByteOrder;
    pWire    : POINTER TO BYTE;
END_VAR
VAR
    abyBe    : ARRAY[0..7] OF BYTE;
    uiLen    : UINT;
    i        : UINT;
    xLittle  : BOOL;
END_VAR
xLittle := FC_MbHostIsLittleEndian();
IF uiSize = 1 THEN
    uiLen := 2;
    IF xSigned8 AND pHost[0] >= 16#80 THEN
        abyBe[0] := 16#FF;
    ELSE
        abyBe[0] := 0;
    END_IF
    abyBe[1] := pHost[0];
ELSE
    uiLen := uiSize;
    FOR i := 0 TO uiLen - 1 DO
        IF xLittle THEN
            abyBe[i] := pHost[uiLen - 1 - i];
        ELSE
            abyBe[i] := pHost[i];
        END_IF
    END_FOR
END_IF

FOR i := 0 TO uiLen - 1 DO
    pWire[i] := abyBe[FC_MbPerm(i, uiLen, eOrder)];
END_FOR
FC_MbHostToWire := uiLen;
END_FUNCTION
