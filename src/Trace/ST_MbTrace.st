// Ein Eintrag des Mitschnitts: Anfrage mit Antwort oder Fehler, oder ein fremdes Telegramm (nur abyRx)
TYPE ST_MbTrace :
STRUCT
    eError     : E_MbError;    // NONE = gueltige Antwort
    byTry      : BYTE;         // 0 = erster Versuch, 1.. = Wiederholung, 255 = Abfrage des Busscans
    udiTimeMs  : UDINT;        // Zeit vom Senden bis zum Ergebnis in ms
    abyPeer    : ARRAY[0..3] OF BYTE;   // nur TCP-Slave: IP-Adresse des Masters
    uiTxLen    : UINT;         // Byte der Anfrage in abyTx, 0 = fremdes Telegramm
    uiRxLen    : UINT;         // Byte der Antwort in abyRx, 0 = keine Antwort
    abyTx      : ARRAY[0..GVL_MbConst.MB_ADU_SIZE - 1] OF BYTE;   // Telegramm wie auf der Leitung
    abyRx      : ARRAY[0..GVL_MbConst.MB_ADU_SIZE - 1] OF BYTE;
END_STRUCT
END_TYPE
