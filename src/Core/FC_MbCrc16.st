// Modbus-RTU CRC16 (Polynom 16#A001, Startwert 16#FFFF).
// Im Telegramm wird das Low-Byte zuerst gesendet.
{attribute 'hide'}
FUNCTION FC_MbCrc16 : WORD
VAR_INPUT
    pData : POINTER TO BYTE;
    uiLen : UINT;
END_VAR
VAR
    wCrc : WORD := 16#FFFF;
    i    : UINT;
    j    : UINT;
END_VAR
IF pData = 0 OR uiLen = 0 THEN
    FC_MbCrc16 := wCrc;
    RETURN;
END_IF
FOR i := 0 TO uiLen - 1 DO
    wCrc := wCrc XOR BYTE_TO_WORD(pData[i]);
    FOR j := 1 TO 8 DO
        IF (wCrc AND 16#0001) <> 0 THEN
            wCrc := SHR(wCrc, 1) XOR 16#A001;
        ELSE
            wCrc := SHR(wCrc, 1);
        END_IF
    END_FOR
END_FOR
FC_MbCrc16 := wCrc;
END_FUNCTION
