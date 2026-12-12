// Erwartete Laenge einer RTU-Antwort (Adresse + PDU + CRC) aus den bisher empfangenen Bytes.
// Rueckgabe 0 = noch nicht bestimmbar (zu wenige Bytes).
{attribute 'hide'}
FUNCTION FC_MbExpectedRtuLen : UINT
VAR_INPUT
    pRx        : POINTER TO BYTE;
    uiRxLen    : UINT;
    byFunction : BYTE;
END_VAR
FC_MbExpectedRtuLen := 0;
IF uiRxLen < 2 THEN
    RETURN;
END_IF
IF (pRx[1] AND 16#80) <> 0 THEN
    FC_MbExpectedRtuLen := 5;                 // Adresse, FC|80, Exception, CRC
    RETURN;
END_IF
CASE byFunction OF
1, 2, 3, 4:
    IF uiRxLen >= 3 THEN
        FC_MbExpectedRtuLen := 5 + BYTE_TO_UINT(pRx[2]);   // Adresse, FC, Anzahl, Daten, CRC
    END_IF
5, 6, 15, 16:
    FC_MbExpectedRtuLen := 8;
ELSE
    FC_MbExpectedRtuLen := 5;
END_CASE
END_FUNCTION
