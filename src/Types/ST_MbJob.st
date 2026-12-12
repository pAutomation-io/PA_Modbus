// Ein Modbus-Auftrag. Gehoert der Value-Instanz, der Kopf arbeitet ihn ab.
TYPE ST_MbJob :
STRUCT
    byUnitId    : BYTE;
    byFunction  : BYTE;
    uiAddress   : UINT;
    uiQuantity  : UINT;   // Anzahl Register bzw. Bits
    uiDataLen   : UINT;   // Byte in abyData (Schreiben: zu senden, Lesen: empfangen)
    abyData     : ARRAY[0..GVL_MbConst.MB_MAX_DATA - 1] OF BYTE;  // Daten im Busformat
    eState      : E_MbJobState;
    eError      : E_MbError;
    byException : BYTE;
END_STRUCT
END_TYPE
