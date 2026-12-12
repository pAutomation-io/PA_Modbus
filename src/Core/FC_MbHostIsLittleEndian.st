// TRUE, wenn die Steuerung Little Endian arbeitet (z. B. ARM64 auf dem CM5)
{attribute 'hide'}
FUNCTION FC_MbHostIsLittleEndian : BOOL
VAR
    wTest : WORD := 16#0102;
    pTest : POINTER TO BYTE;
END_VAR
pTest := ADR(wTest);
FC_MbHostIsLittleEndian := (pTest^ = 16#02);
END_FUNCTION
