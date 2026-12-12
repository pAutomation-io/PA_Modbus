// Baut die Modbus-PDU (Funktionscode + Daten) fuer einen Auftrag.
// Rueckgabe: Laenge in Byte, 0 bei ungueltigem Auftrag.
{attribute 'hide'}
FUNCTION FC_MbBuildPdu : UINT
VAR_INPUT
    pJob     : POINTER TO ST_MbJob;
    pBuf     : POINTER TO BYTE;
    uiBufLen : UINT;
END_VAR
VAR
    i : UINT;
END_VAR
FC_MbBuildPdu := 0;
IF pJob = 0 OR pBuf = 0 OR uiBufLen < 6 THEN
    RETURN;
END_IF

pBuf[0] := pJob^.byFunction;
pBuf[1] := WORD_TO_BYTE(SHR(UINT_TO_WORD(pJob^.uiAddress), 8));
pBuf[2] := WORD_TO_BYTE(UINT_TO_WORD(pJob^.uiAddress));

CASE pJob^.byFunction OF
1, 2, 3, 4:
    pBuf[3] := WORD_TO_BYTE(SHR(UINT_TO_WORD(pJob^.uiQuantity), 8));
    pBuf[4] := WORD_TO_BYTE(UINT_TO_WORD(pJob^.uiQuantity));
    FC_MbBuildPdu := 5;

5, 6:
    IF pJob^.uiDataLen < 2 THEN
        RETURN;
    END_IF
    pBuf[3] := pJob^.abyData[0];
    pBuf[4] := pJob^.abyData[1];
    FC_MbBuildPdu := 5;

15, 16:
    IF pJob^.uiDataLen = 0 OR pJob^.uiDataLen > 246 OR (6 + pJob^.uiDataLen) > uiBufLen THEN
        RETURN;
    END_IF
    pBuf[3] := WORD_TO_BYTE(SHR(UINT_TO_WORD(pJob^.uiQuantity), 8));
    pBuf[4] := WORD_TO_BYTE(UINT_TO_WORD(pJob^.uiQuantity));
    pBuf[5] := UINT_TO_BYTE(pJob^.uiDataLen);
    FOR i := 0 TO pJob^.uiDataLen - 1 DO
        pBuf[6 + i] := pJob^.abyData[i];
    END_FOR
    FC_MbBuildPdu := 6 + pJob^.uiDataLen;
END_CASE
END_FUNCTION
