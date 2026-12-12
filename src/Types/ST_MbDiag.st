// Diagnose eines Kopfes (TCP oder RTU), z. B. fuer die Visualisierung
TYPE ST_MbDiag :
STRUCT
    xConnected      : BOOL;     // TCP verbunden bzw. Schnittstelle offen
    xError          : BOOL;     // Verbindungs-/Schnittstellenfehler
    eLastError      : E_MbError;
    udiLastSysError : UDINT;    // Fehlercode der Runtime (CmpErrors)
    uiQueueCount    : UINT;     // wartende Auftraege
    udiTxCount      : UDINT;    // gesendete Telegramme
    udiRxCount      : UDINT;    // gueltige Antworten
    udiErrorCount   : UDINT;    // Auftraege mit Fehler
    udiTimeoutCount : UDINT;    // Timeouts (inkl. Wiederholungen)
    udiCrcErrors    : UDINT;    // nur RTU
    uiFailedDevices : UINT;     // Slaves, die als ausgefallen gelten
END_STRUCT
END_TYPE
