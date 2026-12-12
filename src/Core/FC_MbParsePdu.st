// Wertet die Antwort-PDU aus und legt gelesene Daten im Auftrag ab.
{attribute 'hide'}
FUNCTION FC_MbParsePdu : E_MbError
VAR_INPUT
    pJob  : POINTER TO ST_MbJob;
    pPdu  : POINTER TO BYTE;
    uiLen : UINT;
END_VAR
VAR
    uiByteCount : UINT;
    uiExpected  : UINT;
    uiEchoAddr  : UINT;
    i           : UINT;
END_VAR
FC_MbParsePdu := E_MbError.INVALID_RESPONSE;
IF pJob = 0 OR pPdu = 0 OR uiLen < 2 THEN
    RETURN;
END_IF

// Exception-Antwort
IF pPdu[0] = (pJob^.byFunction OR 16#80) THEN
    pJob^.byException := pPdu[1];
    FC_MbParsePdu := E_MbError.EXCEPTION;
    RETURN;
END_IF

IF pPdu[0] <> pJob^.byFunction THEN
    RETURN;
END_IF

CASE pJob^.byFunction OF
1, 2:
    uiExpected := (pJob^.uiQuantity + 7) / 8;
    uiByteCount := BYTE_TO_UINT(pPdu[1]);
    IF uiByteCount <> uiExpected OR uiLen < 2 + uiByteCount THEN
        RETURN;
    END_IF
    FOR i := 0 TO uiByteCount - 1 DO
        pJob^.abyData[i] := pPdu[2 + i];
    END_FOR
    pJob^.uiDataLen := uiByteCount;

3, 4:
    uiExpected := pJob^.uiQuantity * 2;
    uiByteCount := BYTE_TO_UINT(pPdu[1]);
    IF uiByteCount <> uiExpected OR uiLen < 2 + uiByteCount THEN
        RETURN;
    END_IF
    FOR i := 0 TO uiByteCount - 1 DO
        pJob^.abyData[i] := pPdu[2 + i];
    END_FOR
    pJob^.uiDataLen := uiByteCount;

5, 6, 15, 16:
    IF uiLen < 5 THEN
        RETURN;
    END_IF
    uiEchoAddr := BYTE_TO_UINT(pPdu[1]) * 256 + BYTE_TO_UINT(pPdu[2]);
    IF uiEchoAddr <> pJob^.uiAddress THEN
        RETURN;
    END_IF
ELSE
    RETURN;
END_CASE

FC_MbParsePdu := E_MbError.NONE;
END_FUNCTION
