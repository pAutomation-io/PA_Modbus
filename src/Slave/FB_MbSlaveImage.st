// Registerabbild eines Modbus-Slaves mit vier Bereichen.
// Groessen: GVL_MbConst.MB_SLAVE_BITS bzw. MB_SLAVE_REGS (Adressen 0-basiert).
FUNCTION_BLOCK FB_MbSlaveImage IMPLEMENTS I_MbSlaveImage
VAR_OUTPUT
    udiRequests    : UDINT;   // bearbeitete Anfragen
    udiExceptions  : UDINT;   // davon mit Exception beantwortet
    udiMasterWrites: UDINT;   // Schreibzugriffe durch Master
END_VAR
VAR
    axCoils    : ARRAY[0..GVL_MbConst.MB_SLAVE_BITS - 1] OF BOOL;
    axDiscrete : ARRAY[0..GVL_MbConst.MB_SLAVE_BITS - 1] OF BOOL;
    awHolding  : ARRAY[0..GVL_MbConst.MB_SLAVE_REGS - 1] OF WORD;
    awInput    : ARRAY[0..GVL_MbConst.MB_SLAVE_REGS - 1] OF WORD;
END_VAR

METHOD ProcessPdu : UINT
VAR_INPUT
    pReq     : POINTER TO BYTE;
    uiReqLen : UINT;
    pResp    : POINTER TO BYTE;
END_VAR
VAR
    byFc      : BYTE;
    uiAddr    : UINT;
    uiQty     : UINT;
    uiBc      : UINT;
    i         : UINT;
    w         : WORD;
    byExc     : BYTE;
END_VAR
ProcessPdu := 0;
IF pReq = 0 OR pResp = 0 OR uiReqLen < 1 THEN
    RETURN;
END_IF
udiRequests := udiRequests + 1;
byFc := pReq[0];
byExc := 0;
IF uiReqLen >= 5 THEN
    uiAddr := BYTE_TO_UINT(pReq[1]) * 256 + BYTE_TO_UINT(pReq[2]);
    uiQty  := BYTE_TO_UINT(pReq[3]) * 256 + BYTE_TO_UINT(pReq[4]);
END_IF

CASE byFc OF
1, 2:
    IF uiReqLen < 5 OR uiQty < 1 OR uiQty > GVL_MbConst.MB_MAX_READ_BITS THEN
        byExc := 3;
    ELSIF UINT_TO_UDINT(uiAddr) + uiQty > GVL_MbConst.MB_SLAVE_BITS THEN
        byExc := 2;
    ELSE
        uiBc := (uiQty + 7) / 8;
        pResp[0] := byFc;
        pResp[1] := UINT_TO_BYTE(uiBc);
        FOR i := 0 TO uiBc - 1 DO
            pResp[2 + i] := 0;
        END_FOR
        FOR i := 0 TO uiQty - 1 DO
            IF (byFc = 1 AND axCoils[uiAddr + i]) OR (byFc = 2 AND axDiscrete[uiAddr + i]) THEN
                pResp[2 + i / 8] := pResp[2 + i / 8] OR SHL(BYTE#1, i MOD 8);
            END_IF
        END_FOR
        ProcessPdu := 2 + uiBc;
    END_IF

3, 4:
    IF uiReqLen < 5 OR uiQty < 1 OR uiQty > GVL_MbConst.MB_MAX_READ_REGS THEN
        byExc := 3;
    ELSIF UINT_TO_UDINT(uiAddr) + uiQty > GVL_MbConst.MB_SLAVE_REGS THEN
        byExc := 2;
    ELSE
        pResp[0] := byFc;
        pResp[1] := UINT_TO_BYTE(uiQty * 2);
        FOR i := 0 TO uiQty - 1 DO
            IF byFc = 3 THEN
                w := awHolding[uiAddr + i];
            ELSE
                w := awInput[uiAddr + i];
            END_IF
            pResp[2 + 2 * i] := WORD_TO_BYTE(SHR(w, 8));
            pResp[3 + 2 * i] := WORD_TO_BYTE(w);
        END_FOR
        ProcessPdu := 2 + uiQty * 2;
    END_IF

5:
    IF uiReqLen < 5 OR NOT (uiQty = 16#FF00 OR uiQty = 0) THEN
        byExc := 3;
    ELSIF uiAddr >= GVL_MbConst.MB_SLAVE_BITS THEN
        byExc := 2;
    ELSE
        axCoils[uiAddr] := (uiQty = 16#FF00);
        udiMasterWrites := udiMasterWrites + 1;
        FOR i := 0 TO 4 DO
            pResp[i] := pReq[i];
        END_FOR
        ProcessPdu := 5;
    END_IF

6:
    IF uiReqLen < 5 THEN
        byExc := 3;
    ELSIF uiAddr >= GVL_MbConst.MB_SLAVE_REGS THEN
        byExc := 2;
    ELSE
        awHolding[uiAddr] := UINT_TO_WORD(uiQty);
        udiMasterWrites := udiMasterWrites + 1;
        FOR i := 0 TO 4 DO
            pResp[i] := pReq[i];
        END_FOR
        ProcessPdu := 5;
    END_IF

15:
    IF uiReqLen >= 6 THEN
        uiBc := BYTE_TO_UINT(pReq[5]);
    END_IF
    IF uiReqLen < 6 OR uiQty < 1 OR uiQty > GVL_MbConst.MB_MAX_WRITE_BITS
       OR uiBc <> (uiQty + 7) / 8 OR uiReqLen < 6 + uiBc THEN
        byExc := 3;
    ELSIF UINT_TO_UDINT(uiAddr) + uiQty > GVL_MbConst.MB_SLAVE_BITS THEN
        byExc := 2;
    ELSE
        FOR i := 0 TO uiQty - 1 DO
            axCoils[uiAddr + i] := (pReq[6 + i / 8] AND SHL(BYTE#1, i MOD 8)) <> 0;
        END_FOR
        udiMasterWrites := udiMasterWrites + 1;
        FOR i := 0 TO 4 DO
            pResp[i] := pReq[i];
        END_FOR
        ProcessPdu := 5;
    END_IF

16:
    IF uiReqLen >= 6 THEN
        uiBc := BYTE_TO_UINT(pReq[5]);
    END_IF
    IF uiReqLen < 6 OR uiQty < 1 OR uiQty > GVL_MbConst.MB_MAX_WRITE_REGS
       OR uiBc <> uiQty * 2 OR uiReqLen < 6 + uiBc THEN
        byExc := 3;
    ELSIF UINT_TO_UDINT(uiAddr) + uiQty > GVL_MbConst.MB_SLAVE_REGS THEN
        byExc := 2;
    ELSE
        FOR i := 0 TO uiQty - 1 DO
            awHolding[uiAddr + i] := SHL(BYTE_TO_WORD(pReq[6 + 2 * i]), 8) OR BYTE_TO_WORD(pReq[7 + 2 * i]);
        END_FOR
        udiMasterWrites := udiMasterWrites + 1;
        FOR i := 0 TO 4 DO
            pResp[i] := pReq[i];
        END_FOR
        ProcessPdu := 5;
    END_IF
ELSE
    byExc := 1;    // Funktion nicht unterstuetzt
END_CASE

IF byExc <> 0 THEN
    pResp[0] := byFc OR 16#80;
    pResp[1] := byExc;
    udiExceptions := udiExceptions + 1;
    ProcessPdu := 2;
END_IF
END_METHOD

METHOD ReadBits : BOOL
VAR_INPUT
    eArea   : E_MbArea;
    uiAddr  : UINT;
    uiCount : UINT;
    pDest   : POINTER TO BOOL;
END_VAR
VAR
    i : UINT;
END_VAR
ReadBits := FALSE;
IF pDest = 0 OR uiCount = 0 OR UINT_TO_UDINT(uiAddr) + uiCount > GVL_MbConst.MB_SLAVE_BITS THEN
    RETURN;
END_IF
FOR i := 0 TO uiCount - 1 DO
    CASE eArea OF
    E_MbArea.COIL:           pDest[i] := axCoils[uiAddr + i];
    E_MbArea.DISCRETE_INPUT: pDest[i] := axDiscrete[uiAddr + i];
    ELSE
        RETURN;
    END_CASE
END_FOR
ReadBits := TRUE;
END_METHOD

METHOD ReadRegs : BOOL
VAR_INPUT
    eArea   : E_MbArea;
    uiAddr  : UINT;
    uiCount : UINT;
    pDest   : POINTER TO WORD;
END_VAR
VAR
    i : UINT;
END_VAR
ReadRegs := FALSE;
IF pDest = 0 OR uiCount = 0 OR UINT_TO_UDINT(uiAddr) + uiCount > GVL_MbConst.MB_SLAVE_REGS THEN
    RETURN;
END_IF
FOR i := 0 TO uiCount - 1 DO
    CASE eArea OF
    E_MbArea.HOLDING_REGISTER: pDest[i] := awHolding[uiAddr + i];
    E_MbArea.INPUT_REGISTER:   pDest[i] := awInput[uiAddr + i];
    ELSE
        RETURN;
    END_CASE
END_FOR
ReadRegs := TRUE;
END_METHOD

METHOD WriteBits : BOOL
VAR_INPUT
    eArea   : E_MbArea;
    uiAddr  : UINT;
    uiCount : UINT;
    pSrc    : POINTER TO BOOL;
END_VAR
VAR
    i : UINT;
END_VAR
WriteBits := FALSE;
IF pSrc = 0 OR uiCount = 0 OR UINT_TO_UDINT(uiAddr) + uiCount > GVL_MbConst.MB_SLAVE_BITS THEN
    RETURN;
END_IF
FOR i := 0 TO uiCount - 1 DO
    CASE eArea OF
    E_MbArea.COIL:           axCoils[uiAddr + i] := pSrc[i];
    E_MbArea.DISCRETE_INPUT: axDiscrete[uiAddr + i] := pSrc[i];
    ELSE
        RETURN;
    END_CASE
END_FOR
WriteBits := TRUE;
END_METHOD

METHOD WriteRegs : BOOL
VAR_INPUT
    eArea   : E_MbArea;
    uiAddr  : UINT;
    uiCount : UINT;
    pSrc    : POINTER TO WORD;
END_VAR
VAR
    i : UINT;
END_VAR
WriteRegs := FALSE;
IF pSrc = 0 OR uiCount = 0 OR UINT_TO_UDINT(uiAddr) + uiCount > GVL_MbConst.MB_SLAVE_REGS THEN
    RETURN;
END_IF
FOR i := 0 TO uiCount - 1 DO
    CASE eArea OF
    E_MbArea.HOLDING_REGISTER: awHolding[uiAddr + i] := pSrc[i];
    E_MbArea.INPUT_REGISTER:   awInput[uiAddr + i] := pSrc[i];
    ELSE
        RETURN;
    END_CASE
END_FOR
WriteRegs := TRUE;
END_METHOD
END_FUNCTION_BLOCK
