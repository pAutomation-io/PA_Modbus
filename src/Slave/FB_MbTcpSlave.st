FUNCTION_BLOCK FB_MbTcpSlave IMPLEMENTS I_MbTraceSource
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus (Namespace PAMB)
Baustein:		FB_MbTcpSlave
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Modbus-TCP-Slave (Server). Beantwortet Anfragen mehrerer Master aus einem Registerabbild (I_MbSlaveImage).
Bis GVL_MbConst.MB_SLAVE_CLIENTS Verbindungen gleichzeitig; ist die Liste voll, ersetzt eine neue
Verbindung die am laengsten unbenutzte. Verbindungen ohne Anfrage werden nach tIdleTimeout geschlossen.
Jeden Zyklus aufrufen. Prozesswerte ueber FB_MbSlaveValue auf das Abbild legen.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			19.12.2026		Jens Pasch (pAutomation.io)						Erstellung (Stand PA_Modbus 1.0.1.0)
1.1.0			27.12.2026		Jens Pasch (pAutomation.io)						Mitschnitt fuer das Webinterface (I_MbTraceSource)

####################################################################################################################*)
VAR_INPUT
    xEnable      : BOOL;
    itfImage     : I_MbSlaveImage;       // Referenz auf das Registerabbild (FB_MbSlaveImage)
    uiPort       : UINT := 502;
    byUnitId     : BYTE := 1;
    xAnyUnitId   : BOOL := TRUE;         // TRUE: jede Unit-ID beantworten (ueblich bei Modbus TCP)
    tIdleTimeout : TIME := T#60S;        // Verbindung ohne Anfrage wird danach geschlossen
    tRetryDelay  : TIME := T#5S;         // Wartezeit nach Fehler beim Oeffnen des Ports
END_VAR
VAR_OUTPUT
    xListening      : BOOL;
    xError          : BOOL;
    eLastError      : E_MbError;
    udiLastSysError : UDINT;
    uiClients       : UINT;              // verbundene Master
    udiRequests     : UDINT;
    udiIgnored      : UDINT;             // Anfragen mit fremder Unit-ID
    udiEvicted      : UDINT;             // Verbindungen, die wegen voller Liste ersetzt wurden
END_VAR
VAR
    hListen    : RTS_IEC_HANDLE := RTS_INVALID_HANDLE;
    aClients   : ARRAY[0..GVL_MbConst.MB_SLAVE_CLIENTS - 1] OF ST_MbTcpClient;
    abyTx      : ARRAY[0..GVL_MbConst.MB_ADU_SIZE - 1] OF BYTE;
    stAddr     : SOCKADDRESS;
    udiResult  : RTS_IEC_RESULT;
    diParam    : DINT;
    tonRetry   : TON;
    xWaitRetry : BOOL;
    i          : UINT;
    fbTrace    : FB_MbTraceBuffer;
    eTrace     : E_MbError;
END_VAR

// Gesperrt: alle Sockets schliessen, Fehler und Wartezeit zuruecksetzen
IF NOT xEnable THEN
    CloseAll();
    xError := FALSE;
    xWaitRetry := FALSE;
    tonRetry(IN := FALSE);
    RETURN;
END_IF

// Nach Fehler beim Oeffnen tRetryDelay abwarten
IF xWaitRetry THEN
    tonRetry(IN := TRUE, PT := tRetryDelay);
    IF NOT tonRetry.Q THEN
        RETURN;
    END_IF
    tonRetry(IN := FALSE);
    xWaitRetry := FALSE;
END_IF

// Lauschenden Socket oeffnen, falls noch nicht geschehen
IF hListen = RTS_INVALID_HANDLE THEN
    OpenListen();
    RETURN;
END_IF

// Neue Verbindungen annehmen
AcceptNew();

// Alle offenen Verbindungen bedienen und zaehlen
uiClients := 0;
FOR i := 0 TO GVL_MbConst.MB_SLAVE_CLIENTS - 1 DO
    IF aClients[i].hSocket <> RTS_INVALID_HANDLE THEN
        ServeClient(i);
        IF aClients[i].hSocket <> RTS_INVALID_HANDLE THEN
            uiClients := uiClients + 1;
        END_IF
    END_IF
END_FOR

METHOD PRIVATE AcceptNew
// Wartende Verbindung annehmen und in die Liste eintragen (bei voller Liste aelteste ersetzen)
VAR
    hNew     : RTS_IEC_HANDLE;
    stPeer   : SOCKADDRESS;
    diLen    : DINT;
    k        : UINT;
    xStored  : BOOL;
    kOldest  : UINT;
    stFdSet  : SOCKET_FD_SET;
    stTv     : SOCKET_TIMEVAL;
    diReady  : DINT;
END_VAR

// Ohne Warten pruefen, ob eine Verbindung ansteht
SysSockFdZero(stFdSet);
SysSockFdInit(hListen, stFdSet);
stTv.tv_sec := 0;
stTv.tv_usec := 0;
diReady := 0;
SysSockSelect(SOCKET_FD_SETSIZE, ADR(stFdSet), 0, 0, ADR(stTv), ADR(diReady));
IF diReady <= 0 OR NOT SysSockFdIsset(hListen, stFdSet) THEN
    RETURN;
END_IF

// Verbindung annehmen, nicht blockierend und ohne Nagle einstellen
diLen := SIZEOF(stPeer);
hNew := SysSockAccept(hListen, ADR(stPeer), ADR(diLen), ADR(udiResult));
IF hNew = RTS_INVALID_HANDLE THEN
    RETURN;
END_IF
diParam := 1;
SysSockIoctl(hNew, SOCKET_FIONBIO, ADR(diParam));
diParam := 1;
SysSockSetOption(hNew, SOCKET_IPPROTO_TCP, SOCKET_TCP_NODELAY, ADR(diParam), SIZEOF(diParam));

// In den ersten freien Platz eintragen
xStored := FALSE;
FOR k := 0 TO GVL_MbConst.MB_SLAVE_CLIENTS - 1 DO
    IF NOT xStored AND aClients[k].hSocket = RTS_INVALID_HANDLE THEN
        aClients[k].hSocket := hNew;
        aClients[k].uiRxLen := 0;
        SetPeer(k, ADR(stPeer.sin_addr));
        aClients[k].tLastRx := TIME();
        xStored := TRUE;
    END_IF
END_FOR
IF NOT xStored THEN
    // alle Plaetze belegt: die am laengsten unbenutzte Verbindung schliessen und ersetzen
    kOldest := 0;
    FOR k := 1 TO GVL_MbConst.MB_SLAVE_CLIENTS - 1 DO
        IF TIME() - aClients[k].tLastRx > TIME() - aClients[kOldest].tLastRx THEN
            kOldest := k;
        END_IF
    END_FOR
    CloseClient(kOldest);
    aClients[kOldest].hSocket := hNew;
    aClients[kOldest].uiRxLen := 0;
    SetPeer(kOldest, ADR(stPeer.sin_addr));
    aClients[kOldest].tLastRx := TIME();
    udiEvicted := udiEvicted + 1;
END_IF
END_METHOD

METHOD PRIVATE CloseAll
// Alle Verbindungen und den lauschenden Socket schliessen
VAR
    k : UINT;
END_VAR

// Verbindungen schliessen
FOR k := 0 TO GVL_MbConst.MB_SLAVE_CLIENTS - 1 DO
    CloseClient(k);
END_FOR

// Lauschenden Socket schliessen
IF hListen <> RTS_INVALID_HANDLE THEN
    SysSockClose(hListen);
    hListen := RTS_INVALID_HANDLE;
END_IF
xListening := FALSE;
uiClients := 0;
END_METHOD

METHOD PRIVATE CloseClient
// Verbindung k schliessen und Empfangspuffer verwerfen
VAR_INPUT
    k : UINT;
END_VAR

IF aClients[k].hSocket <> RTS_INVALID_HANDLE THEN
    SysSockClose(aClients[k].hSocket);
    aClients[k].hSocket := RTS_INVALID_HANDLE;
END_IF
aClients[k].uiRxLen := 0;
END_METHOD

METHOD FB_Exit : BOOL
// Wird bei Download, Reset und Online-Change aufgerufen: Sockets freigeben,
// sonst bleibt Port 502 belegt und der neue Slave kann nicht lauschen.
VAR_INPUT
    bInCopyCode : BOOL;   // TRUE: Instanz wird bei Online-Change kopiert
END_VAR

IF NOT bInCopyCode THEN
    CloseAll();
END_IF
FB_Exit := TRUE;
END_METHOD

METHOD PRIVATE ListenError
// Fehler beim Oeffnen merken, alles schliessen und Wartezeit tRetryDelay starten
VAR_INPUT
    udiSysErr : UDINT;
END_VAR

xError := TRUE;
eLastError := E_MbError.CONNECT_FAILED;
udiLastSysError := udiSysErr;
CloseAll();
xWaitRetry := TRUE;
END_METHOD

METHOD PRIVATE OpenListen
// Lauschenden Socket auf uiPort anlegen (alle Netzwerkschnittstellen)

// Socket anlegen
hListen := SysSockCreate(SOCKET_AF_INET, SOCKET_STREAM, SOCKET_IPPROTO_TCP, ADR(udiResult));
IF hListen = RTS_INVALID_HANDLE THEN
    ListenError(udiResult);
    RETURN;
END_IF

// Port sofort wiederverwendbar, nicht blockierend
diParam := 1;
SysSockSetOption(hListen, SOCKET_SOL, SOCKET_SO_REUSEADDR, ADR(diParam), SIZEOF(diParam));
diParam := 1;
SysSockIoctl(hListen, SOCKET_FIONBIO, ADR(diParam));

// An Port binden
stAddr.sin_family := SOCKET_AF_INET;
stAddr.sin_port := WORD_TO_UINT(SysSockHtons(UINT_TO_WORD(uiPort)));
stAddr.sin_addr.ulAddr := SOCKET_INADDR_ANY;
udiResult := SysSockBind(hListen, ADR(stAddr), SIZEOF(stAddr));
IF udiResult <> CmpErrors.Errors.ERR_OK THEN
    ListenError(udiResult);
    RETURN;
END_IF

// Lauschen starten
udiResult := SysSockListen(hListen, UINT_TO_DINT(GVL_MbConst.MB_SLAVE_CLIENTS));
IF udiResult <> CmpErrors.Errors.ERR_OK THEN
    ListenError(udiResult);
    RETURN;
END_IF
xListening := TRUE;
xError := FALSE;
END_METHOD

METHOD PRIVATE ServeClient
// Verbindung k bedienen: Daten empfangen, vollstaendige Telegramme beantworten
VAR_INPUT
    k : UINT;
END_VAR
VAR
    stFdSet  : SOCKET_FD_SET;
    stTv     : SOCKET_TIMEVAL;
    diReady  : DINT;
    diRecv   : __XINT;
    uiLen    : UINT;
    uiFrame  : UINT;
    uiResp   : UINT;
    j        : UINT;
    xDone    : BOOL;
END_VAR

// Leerlauf-Timeout
IF tIdleTimeout > T#0S AND TIME() - aClients[k].tLastRx > tIdleTimeout THEN
    CloseClient(k);
    RETURN;
END_IF

// Ohne Warten pruefen, ob Daten anliegen
SysSockFdZero(stFdSet);
SysSockFdInit(aClients[k].hSocket, stFdSet);
stTv.tv_sec := 0;
stTv.tv_usec := 0;
diReady := 0;
SysSockSelect(SOCKET_FD_SETSIZE, ADR(stFdSet), 0, 0, ADR(stTv), ADR(diReady));
IF diReady <= 0 OR NOT SysSockFdIsset(aClients[k].hSocket, stFdSet) THEN
    RETURN;
END_IF

// Empfangen und an den Puffer anhaengen
IF aClients[k].uiRxLen >= GVL_MbConst.MB_ADU_SIZE THEN
    aClients[k].uiRxLen := 0;
END_IF
diRecv := SysSockRecv(aClients[k].hSocket, ADR(aClients[k].abyRx[aClients[k].uiRxLen]),
                      GVL_MbConst.MB_ADU_SIZE - aClients[k].uiRxLen, 0, ADR(udiResult));
IF diRecv <= 0 THEN
    CloseClient(k);           // Master hat die Verbindung geschlossen
    RETURN;
END_IF
aClients[k].uiRxLen := aClients[k].uiRxLen + TO_UINT(diRecv);
aClients[k].tLastRx := TIME();

// alle vollstaendigen Telegramme im Puffer bearbeiten
xDone := FALSE;
WHILE NOT xDone DO
    IF aClients[k].uiRxLen < 7 THEN
        xDone := TRUE;
    ELSE
        // MBAP-Kopf pruefen: Protokoll-ID 0, plausible Laenge
        uiLen := BYTE_TO_UINT(aClients[k].abyRx[4]) * 256 + BYTE_TO_UINT(aClients[k].abyRx[5]);
        IF aClients[k].abyRx[2] <> 0 OR aClients[k].abyRx[3] <> 0 OR uiLen < 2 OR uiLen > GVL_MbConst.MB_ADU_SIZE - 6 THEN
            fbTrace.AddEntry(E_MbError.FOREIGN, 0, 0, 0, ADR(aClients[k].abyRx), aClients[k].uiRxLen, ADR(aClients[k].abyPeer));
            CloseClient(k);   // kein Modbus TCP
            RETURN;
        END_IF
        uiFrame := 6 + uiLen;
        IF aClients[k].uiRxLen < uiFrame THEN
            xDone := TRUE;
        ELSE
            // Telegramm vollstaendig: bei passender Unit-ID aus dem Abbild beantworten
            udiRequests := udiRequests + 1;
            fbTrace.Start();
            IF xAnyUnitId OR aClients[k].abyRx[6] = byUnitId THEN
                IF itfImage <> 0 THEN
                    uiResp := itfImage.ProcessPdu(ADR(aClients[k].abyRx[7]), uiLen - 1, ADR(abyTx[7]));
                ELSE
                    abyTx[7] := aClients[k].abyRx[7] OR 16#80;
                    abyTx[8] := 4;     // Slave Device Failure: kein Abbild zugeordnet
                    uiResp := 2;
                END_IF
                // Antwort mit MBAP-Kopf senden
                eTrace := E_MbError.NONE;
                IF uiResp > 0 AND (abyTx[7] AND 16#80) <> 0 THEN
                    eTrace := E_MbError.EXCEPTION;
                END_IF
                IF uiResp > 0 THEN
                    abyTx[0] := aClients[k].abyRx[0];          // Transaktions-ID zurueck
                    abyTx[1] := aClients[k].abyRx[1];
                    abyTx[2] := 0;
                    abyTx[3] := 0;
                    abyTx[4] := WORD_TO_BYTE(SHR(UINT_TO_WORD(uiResp + 1), 8));
                    abyTx[5] := WORD_TO_BYTE(UINT_TO_WORD(uiResp + 1));
                    abyTx[6] := aClients[k].abyRx[6];
                    IF SysSockSend(aClients[k].hSocket, ADR(abyTx), 7 + uiResp, 0, ADR(udiResult)) <> 7 + uiResp THEN
                        CloseClient(k);
                        RETURN;
                    END_IF
                    fbTrace.AddEntry(eTrace, 0, ADR(aClients[k].abyRx), uiFrame, ADR(abyTx), 7 + uiResp, ADR(aClients[k].abyPeer));
                END_IF
            ELSE
                udiIgnored := udiIgnored + 1;
                fbTrace.AddEntry(E_MbError.FOREIGN, 0, ADR(aClients[k].abyRx), uiFrame, 0, 0, ADR(aClients[k].abyPeer));
            END_IF
            // bearbeitetes Telegramm aus dem Puffer entfernen
            FOR j := uiFrame TO aClients[k].uiRxLen - 1 DO
                aClients[k].abyRx[j - uiFrame] := aClients[k].abyRx[j];
            END_FOR
            aClients[k].uiRxLen := aClients[k].uiRxLen - uiFrame;
        END_IF
    END_IF
END_WHILE
END_METHOD

METHOD PRIVATE SetPeer
// IP-Adresse des Masters zur Verbindung k merken (Byte in Leserichtung)
VAR_INPUT
    k     : UINT;
    pAddr : POINTER TO BYTE;
END_VAR
VAR
    j : UINT;
END_VAR

FOR j := 0 TO 3 DO
    aClients[k].abyPeer[j] := pAddr[j];
END_FOR
END_METHOD

METHOD ScanStart : BOOL
// I_MbTraceSource: Busscan gibt es nur am RTU-Kopf
VAR_INPUT
    byFrom : BYTE;
    byTo   : BYTE;
END_VAR

ScanStart := FALSE;
END_METHOD

METHOD ScanStatus : BOOL
// I_MbTraceSource: Busscan gibt es nur am RTU-Kopf
VAR_INPUT
    pStatus : POINTER TO ST_MbScan;
END_VAR

ScanStatus := FALSE;
END_METHOD

METHOD ScanStop
// I_MbTraceSource: Busscan gibt es nur am RTU-Kopf
;
END_METHOD

METHOD TraceEnable
// I_MbTraceSource: Mitschnitt ein- oder ausschalten
VAR_INPUT
    xOn : BOOL;
END_VAR

fbTrace.Enable(xOn);
END_METHOD

METHOD TraceRead : BOOL
// I_MbTraceSource: aeltesten Eintrag abholen; FALSE, wenn keiner da ist
VAR_INPUT
    pEntry : POINTER TO ST_MbTrace;
END_VAR

TraceRead := fbTrace.Read(pEntry);
END_METHOD

PROPERTY_GET TraceLost : UDINT
// I_MbTraceSource: wegen vollem Puffer verworfene Eintraege
TraceLost := fbTrace.udiLost;
END_PROPERTY

PROPERTY_GET TraceName : STRING(40)
// I_MbTraceSource: Name im Mitschnitt
TraceName := CONCAT('SLAVE:', TO_STRING(uiPort));
END_PROPERTY
END_FUNCTION_BLOCK
