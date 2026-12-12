// Byte-Position im Busformat -> Position im Big-Endian-Wert.
// Alle vier Reihenfolgen sind selbstinvers, die Funktion gilt fuer beide Richtungen.
{attribute 'hide'}
FUNCTION FC_MbPerm : UINT
VAR_INPUT
    uiIndex : UINT;           // Byte-Position 0..uiLen-1
    uiLen   : UINT;           // Laenge in Byte (2, 4 oder 8)
    eOrder  : E_MbByteOrder;
END_VAR
VAR
    uiReg  : UINT;
    uiByte : UINT;
END_VAR
uiReg := uiIndex / 2;
uiByte := uiIndex MOD 2;
CASE eOrder OF
E_MbByteOrder.BIG_ENDIAN:
    FC_MbPerm := uiIndex;
E_MbByteOrder.BIG_ENDIAN_BYTE_SWAP:
    FC_MbPerm := uiReg * 2 + (1 - uiByte);
E_MbByteOrder.LITTLE_ENDIAN:
    FC_MbPerm := uiLen - 1 - uiIndex;
E_MbByteOrder.LITTLE_ENDIAN_BYTE_SWAP:
    FC_MbPerm := (uiLen / 2 - 1 - uiReg) * 2 + uiByte;
ELSE
    FC_MbPerm := uiIndex;
END_CASE
END_FUNCTION
