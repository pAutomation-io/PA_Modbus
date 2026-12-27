FUNCTION_BLOCK FB_MbTcpMaster IMPLEMENTS I_MbMaster, I_MbTraceSource
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus (Namespace PAMB)
Baustein:		FB_MbTcpMaster
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Modbus-TCP-Kopf (Master/Client) ueber SysSocket.
Besitzt die Verbindung und arbeitet die Auftraege der angemeldeten Value-Instanzen nacheinander ab
(Warteschlange, Timeout mit Wiederholungen, automatischer Wiederaufbau der Verbindung).
Slaves mit wiederholtem Timeout werden ueber FB_MbDeviceStatus nur noch im Pruefintervall abgefragt.
Jeden Zyklus in derselben Task aufrufen wie die Value-Instanzen.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			19.12.2026		Jens Pasch (pAutomation.io)						Erstellung (Stand PA_Modbus 1.0.1.0)
1.1.0			27.12.2026		Jens Pasch (pAutomation.io)						Mitschnitt fuer das Webinterface (I_MbTraceSource)

####################################################################################################################*)
VAR_INPUT
    xEnable          : BOOL;
    sIpAddress       : STRING(15) := '192.168.0.10';
    uiPort           : UINT := 502;
    tConnectTimeout  : TIME := T#3S;
    tResponseTimeout : TIME := T#1S;
    uiRetries        : UINT := 2;
    tReconnectDelay  : TIME := T#5S;
    uiFailLimit      : UINT := 3;         // Timeouts in Folge, ab denen ein Slave als ausgefallen gilt (0 = aus)
    tProbeInterval   : TIME := T#10S;     // ausgefallene Slaves nur in diesem Abstand abfragen
END_VAR
VAR_OUTPUT
    xConnected      : BOOL;
    xError          : BOOL;
    eLastError      : E_MbError;
    udiLastSysError : UDINT;          // Fehlercode der Runtime (CmpErrors)
    uiQueueCount    : UINT;
    udiTxCount      : UDINT;
    udiRxCount      : UDINT;
    udiErrorCount   : UDINT;
    udiTimeoutCount : UDINT;
    stDiag          : ST_MbDiag;      // alle Diagnosewerte gesammelt
END_VAR
VAR
    fbDevices   : FB_MbDeviceStatus;
    fbTrace     : FB_MbTraceBuffer;
    eState      : E_MbTcpState := E_MbTcpState.DISABLED;
    hSocket     : RTS_IEC_HANDLE := RTS_INVALID_HANDLE;
    stAddr      : SOCKADDRESS;
    aQueue      : ARRAY[0..GVL_MbConst.MB_QUEUE_SIZE - 1] OF POINTER TO ST_MbJob;
    uiQHead     : UINT;
    uiQTail     : UINT;
    pJob        : POINTER TO ST_MbJob;
    abyTx       : ARRAY[0..GVL_MbConst.MB_ADU_SIZE - 1] OF BYTE;
    abyRx       : ARRAY[0..GVL_MbConst.MB_ADU_SIZE - 1] OF BYTE;
    uiTxLen     : UINT;
    uiRxLen     : UINT;
    wTransId    : WORD;
    uiTry       : UINT;
    tonTimer    : TON;
    udiResult   : RTS_IEC_RESULT;
    diParam     : DINT;
    diParamLen  : DINT;
    stFdSet     : SOCKET_FD_SET;
    stTimeVal   : SOCKET_TIMEVAL;
    diReady     : DINT;
    uiMbapLen   : UINT;
    eErr        : E_MbError;
END_VAR

// Schrittkette Verbindung und Auftragsbearbeitung
CASE eState OF
E_MbTcpState.DISABLED:
    // Aus: wartende Auftraege abweisen, bei Freigabe Socket anlegen
    xConnected := FALSE;
    FailQueue(E_MbError.NOT_CONNECTED);
    IF xEnable THEN
        xError := FALSE;
        eState := E_MbTcpState.CREATE;
    END_IF

E_MbTcpState.CREATE:
    // Socket anlegen, nicht blockierend und ohne Nagle einstellen, Verbindungsaufbau starten
    hSocket := SysSockCreate(SOCKET_AF_INET, SOCKET_STREAM, SOCKET_IPPROTO_TCP, ADR(udiResult));
    IF hSocket = RTS_INVALID_HANDLE THEN
        ConnectionError(E_MbError.CONNECT_FAILED, udiResult);
    ELSE
        diParam := 1;
        SysSockIoctl(hSocket, SOCKET_FIONBIO, ADR(diParam));            // nicht blockierend
        diParam := 1;
        SysSockSetOption(hSocket, SOCKET_IPPROTO_TCP, SOCKET_TCP_NODELAY, ADR(diParam), SIZEOF(diParam));
        stAddr.sin_family := SOCKET_AF_INET;
        stAddr.sin_port := WORD_TO_UINT(SysSockHtons(UINT_TO_WORD(uiPort)));
        udiResult := SysSockInetAddr(sIpAddress, ADR(stAddr.sin_addr));
        IF udiResult <> CmpErrors.Errors.ERR_OK THEN
            ConnectionError(E_MbError.CONNECT_FAILED, udiResult);
        ELSE
            udiResult := SysSockConnect(hSocket, ADR(stAddr), SIZEOF(stAddr));
            tonTimer(IN := FALSE);
            eState := E_MbTcpState.CONNECTING;
        END_IF
    END_IF

E_MbTcpState.CONNECTING:
    // Verbindungsaufbau ueberwachen (tConnectTimeout)
    FailQueue(E_MbError.NOT_CONNECTED);
    tonTimer(IN := TRUE, PT := tConnectTimeout);
    // Verbindung fertig, sobald der Socket beschreibbar ist
    SysSockFdZero(stFdSet);
    SysSockFdInit(hSocket, stFdSet);
    stTimeVal.tv_sec := 0;
    stTimeVal.tv_usec := 0;
    diReady := 0;
    SysSockSelect(SOCKET_FD_SETSIZE, 0, ADR(stFdSet), 0, ADR(stTimeVal), ADR(diReady));
    IF diReady > 0 AND SysSockFdIsset(hSocket, stFdSet) THEN
        // Ergebnis des Verbindungsaufbaus abfragen
        diParam := 0;
        diParamLen := SIZEOF(diParam);
        SysSockGetOption(hSocket, SOCKET_SOL, SOCKET_SO_ERROR, ADR(diParam), ADR(diParamLen));
        IF diParam = 0 THEN
            tonTimer(IN := FALSE);
            fbDevices.ResetAll();           // nach Neuverbindung alle Slaves wieder normal abfragen
            xConnected := TRUE;
            xError := FALSE;
            eState := E_MbTcpState.READY;
        ELSE
            ConnectionError(E_MbError.CONNECT_FAILED, DINT_TO_UDINT(diParam));
        END_IF
    ELSIF tonTimer.Q THEN
        ConnectionError(E_MbError.CONNECT_FAILED, 0);
    END_IF

E_MbTcpState.READY:
    // Verbunden: naechsten Auftrag aus der Warteschlange holen und senden
    IF NOT xEnable THEN
        CloseSocket();
        eState := E_MbTcpState.DISABLED;
    ELSIF uiQHead <> uiQTail THEN
        pJob := aQueue[uiQTail];
        uiQTail := (uiQTail + 1) MOD GVL_MbConst.MB_QUEUE_SIZE;
        IF pJob <> 0 THEN
            pJob^.eState := E_MbJobState.BUSY;
            uiTry := 0;
            // ausgefallene Slaves ausserhalb des Pruefintervalls sofort abweisen
            IF fbDevices.IsBlocked(pJob^.byUnitId) THEN
                FinishJob(E_MbError.DEVICE_FAILED);
            ELSIF SendJob() THEN
                eState := E_MbTcpState.WAIT_RESPONSE;
            END_IF
        END_IF
    END_IF

E_MbTcpState.WAIT_RESPONSE:
    // Antwort empfangen und pruefen (Transaktions-ID, MBAP-Laenge)
    tonTimer(IN := TRUE, PT := tResponseTimeout);
    CASE ReceiveAvailable() OF
    -1:
        fbTrace.AddEntry(E_MbError.CONNECTION_LOST, uiTry, ADR(abyTx), uiTxLen, ADR(abyRx), uiRxLen, 0);
        FinishJob(E_MbError.CONNECTION_LOST);
        ConnectionError(E_MbError.CONNECTION_LOST, udiResult);
    1:
        // vollstaendiges MBAP-Telegramm?
        IF uiRxLen >= 7 THEN
            uiMbapLen := BYTE_TO_UINT(abyRx[4]) * 256 + BYTE_TO_UINT(abyRx[5]);
            IF uiMbapLen < 2 OR uiMbapLen > GVL_MbConst.MB_ADU_SIZE - 6 THEN
                uiRxLen := 0;                     // unbrauchbar, verwerfen
            ELSIF uiRxLen >= 6 + uiMbapLen THEN
                IF abyRx[0] = WORD_TO_BYTE(SHR(wTransId, 8)) AND abyRx[1] = WORD_TO_BYTE(wTransId) THEN
                    udiRxCount := udiRxCount + 1;
                    eErr := FC_MbParsePdu(pJob, ADR(abyRx[7]), uiMbapLen - 1);
                    fbTrace.AddEntry(eErr, uiTry, ADR(abyTx), uiTxLen, ADR(abyRx), 6 + uiMbapLen, 0);
                    FinishJob(eErr);
                    eState := E_MbTcpState.READY;
                ELSE
                    fbTrace.AddEntry(E_MbError.INVALID_RESPONSE, uiTry, ADR(abyTx), uiTxLen, ADR(abyRx), 6 + uiMbapLen, 0);
                    uiRxLen := 0;                 // alte Antwort, verwerfen und weiter warten
                END_IF
            END_IF
        END_IF
    END_CASE

    // Timeout: wiederholen bis uiRetries, danach Auftrag mit TIMEOUT beenden
    IF eState = E_MbTcpState.WAIT_RESPONSE AND tonTimer.Q THEN
        udiTimeoutCount := udiTimeoutCount + 1;
        fbTrace.AddEntry(E_MbError.TIMEOUT, uiTry, ADR(abyTx), uiTxLen, ADR(abyRx), uiRxLen, 0);
        IF uiTry < uiRetries THEN
            uiTry := uiTry + 1;
            IF NOT SendJob() THEN
                ; // SendJob hat den Fehler bereits behandelt
            END_IF
        ELSE
            FinishJob(E_MbError.TIMEOUT);
            eState := E_MbTcpState.READY;
        END_IF
    END_IF

E_MbTcpState.RECONNECT_WAIT:
    // Nach Verbindungsfehler tReconnectDelay warten, dann neu verbinden
    xConnected := FALSE;
    FailQueue(E_MbError.NOT_CONNECTED);
    tonTimer(IN := TRUE, PT := tReconnectDelay);
    IF NOT xEnable THEN
        tonTimer(IN := FALSE);
        eState := E_MbTcpState.DISABLED;
    ELSIF tonTimer.Q THEN
        tonTimer(IN := FALSE);
        eState := E_MbTcpState.CREATE;
    END_IF
END_CASE

// Fuellstand der Warteschlange (Ringpuffer)
IF uiQHead >= uiQTail THEN
    uiQueueCount := uiQHead - uiQTail;
ELSE
    uiQueueCount := GVL_MbConst.MB_QUEUE_SIZE - uiQTail + uiQHead;
END_IF

// Parameter an den Geraetestatus weitergeben und Diagnose sammeln
fbDevices.uiFailLimit := uiFailLimit;
fbDevices.tProbeInterval := tProbeInterval;
stDiag.xConnected := xConnected;
stDiag.xError := xError;
stDiag.eLastError := eLastError;
stDiag.udiLastSysError := udiLastSysError;
stDiag.uiQueueCount := uiQueueCount;
stDiag.udiTxCount := udiTxCount;
stDiag.udiRxCount := udiRxCount;
stDiag.udiErrorCount := udiErrorCount;
stDiag.udiTimeoutCount := udiTimeoutCount;
stDiag.udiCrcErrors := 0;
stDiag.uiFailedDevices := fbDevices.FailedCount();

METHOD PRIVATE CloseSocket
// Socket schliessen und Empfangspuffer verwerfen

IF hSocket <> RTS_INVALID_HANDLE THEN
    SysSockClose(hSocket);
    hSocket := RTS_INVALID_HANDLE;
END_IF
xConnected := FALSE;
uiRxLen := 0;
END_METHOD

METHOD PRIVATE ConnectionError
// Verbindungsfehler merken, Socket schliessen und in die Wartezeit fuer den Wiederaufbau wechseln
VAR_INPUT
    eError    : E_MbError;
    udiSysErr : UDINT;
END_VAR

// Fehler ausgeben und zaehlen
xError := TRUE;
eLastError := eError;
udiLastSysError := udiSysErr;
udiErrorCount := udiErrorCount + 1;

// Verbindung abbauen, Wiederaufbau nach tReconnectDelay
CloseSocket();
tonTimer(IN := FALSE);
eState := E_MbTcpState.RECONNECT_WAIT;
END_METHOD

METHOD PRIVATE FailQueue
// Alle wartenden Auftraege mit eError beenden und Warteschlange leeren
VAR_INPUT
    eError : E_MbError;
END_VAR
VAR
    p : POINTER TO ST_MbJob;
END_VAR

WHILE uiQHead <> uiQTail DO
    p := aQueue[uiQTail];
    IF p <> 0 THEN
        p^.eError := eError;
        p^.eState := E_MbJobState.ERROR;
    END_IF
    uiQTail := (uiQTail + 1) MOD GVL_MbConst.MB_QUEUE_SIZE;
END_WHILE
END_METHOD

METHOD FB_Exit : BOOL
// Wird bei Download, Reset und Online-Change aufgerufen: Socket freigeben.
VAR_INPUT
    bInCopyCode : BOOL;
END_VAR

IF NOT bInCopyCode THEN
    CloseSocket();
END_IF
FB_Exit := TRUE;
END_METHOD

METHOD PRIVATE FinishJob
// Aktuellen Auftrag mit Ergebnis eError abschliessen und Geraetestatus melden
VAR_INPUT
    eError : E_MbError;
END_VAR

IF pJob <> 0 THEN
    pJob^.eError := eError;
    // Geraetestatus: Antwort = lebt, Timeout = keine Antwort
    CASE eError OF
    E_MbError.NONE, E_MbError.EXCEPTION, E_MbError.INVALID_RESPONSE:
        fbDevices.Report(pJob^.byUnitId, TRUE);
    E_MbError.TIMEOUT:
        fbDevices.Report(pJob^.byUnitId, FALSE);
    END_CASE
    // Auftragsstatus setzen, Fehler zaehlen (DEVICE_FAILED nicht, das ist nur eine Rueckstellung)
    IF eError = E_MbError.NONE THEN
        pJob^.eState := E_MbJobState.DONE;
    ELSE
        pJob^.eState := E_MbJobState.ERROR;
        IF eError <> E_MbError.DEVICE_FAILED THEN
            udiErrorCount := udiErrorCount + 1;
            eLastError := eError;
        END_IF
    END_IF
END_IF

// Auftrag freigeben, Zeitueberwachung stoppen
pJob := 0;
tonTimer(IN := FALSE);
END_METHOD

METHOD PRIVATE ReceiveAvailable : INT
// 0 = nichts da, 1 = Daten empfangen, -1 = Verbindung verloren
VAR
    diRecv : __XINT;
END_VAR

// Ohne Warten pruefen, ob der Socket lesbar ist
ReceiveAvailable := 0;
SysSockFdZero(stFdSet);
SysSockFdInit(hSocket, stFdSet);
stTimeVal.tv_sec := 0;
stTimeVal.tv_usec := 0;
diReady := 0;
SysSockSelect(SOCKET_FD_SETSIZE, ADR(stFdSet), 0, 0, ADR(stTimeVal), ADR(diReady));
IF diReady <= 0 OR NOT SysSockFdIsset(hSocket, stFdSet) THEN
    RETURN;
END_IF

// Ueberlauf verhindern, Daten an den Empfangspuffer anhaengen
IF uiRxLen >= GVL_MbConst.MB_ADU_SIZE THEN
    uiRxLen := 0;
END_IF
diRecv := SysSockRecv(hSocket, ADR(abyRx[uiRxLen]), GVL_MbConst.MB_ADU_SIZE - uiRxLen, 0, ADR(udiResult));
IF diRecv > 0 THEN
    uiRxLen := uiRxLen + TO_UINT(diRecv);
    ReceiveAvailable := 1;
ELSE
    // lesbar, aber keine Daten: Gegenstelle hat geschlossen
    ReceiveAvailable := -1;
END_IF
END_METHOD

METHOD PRIVATE SendJob : BOOL
// Aktuellen Auftrag als Modbus-TCP-Telegramm (MBAP-Kopf + PDU) senden; FALSE bei Fehler
VAR
    uiPduLen : UINT;
    diSent   : __XINT;
END_VAR

// PDU hinter dem MBAP-Kopf aufbauen
SendJob := FALSE;
uiPduLen := FC_MbBuildPdu(pJob, ADR(abyTx[7]), GVL_MbConst.MB_ADU_SIZE - 7);
IF uiPduLen = 0 THEN
    FinishJob(E_MbError.INVALID_PARAMETER);
    eState := E_MbTcpState.READY;
    RETURN;
END_IF

// MBAP-Kopf: Transaktions-ID, Protokoll-ID, Laenge, Unit-ID
wTransId := wTransId + 1;
abyTx[0] := WORD_TO_BYTE(SHR(wTransId, 8));
abyTx[1] := WORD_TO_BYTE(wTransId);
abyTx[2] := 0;                                   // Protokoll-ID
abyTx[3] := 0;
abyTx[4] := WORD_TO_BYTE(SHR(UINT_TO_WORD(uiPduLen + 1), 8));
abyTx[5] := WORD_TO_BYTE(UINT_TO_WORD(uiPduLen + 1));
abyTx[6] := pJob^.byUnitId;
uiTxLen := 7 + uiPduLen;
uiRxLen := 0;

// Senden, bei Fehler Verbindung neu aufbauen
diSent := SysSockSend(hSocket, ADR(abyTx), uiTxLen, 0, ADR(udiResult));
IF diSent <> uiTxLen THEN
    fbTrace.AddEntry(E_MbError.SEND_FAILED, uiTry, ADR(abyTx), uiTxLen, ADR(abyRx), 0, 0);
    FinishJob(E_MbError.SEND_FAILED);
    ConnectionError(E_MbError.SEND_FAILED, udiResult);
    RETURN;
END_IF

// Gesendet: Antwortzeit ueberwachen
udiTxCount := udiTxCount + 1;
fbTrace.Start();
tonTimer(IN := FALSE);
tonTimer(IN := TRUE, PT := tResponseTimeout);
SendJob := TRUE;
END_METHOD

METHOD Submit : BOOL
// I_MbMaster: Auftrag in die Warteschlange stellen; FALSE, wenn nicht verbunden oder Warteschlange voll
VAR_INPUT
    pJob : POINTER TO ST_MbJob;
END_VAR
VAR
    uiNext : UINT;
END_VAR

// Auftrag und Verbindung pruefen
Submit := FALSE;
IF pJob = 0 THEN
    RETURN;
END_IF
IF NOT xConnected THEN
    pJob^.eError := E_MbError.NOT_CONNECTED;
    pJob^.eState := E_MbJobState.ERROR;
    RETURN;
END_IF

// Platz im Ringpuffer pruefen
uiNext := (uiQHead + 1) MOD GVL_MbConst.MB_QUEUE_SIZE;
IF uiNext = uiQTail THEN
    pJob^.eError := E_MbError.QUEUE_FULL;
    pJob^.eState := E_MbJobState.ERROR;
    RETURN;
END_IF

// Auftrag einreihen
pJob^.eError := E_MbError.NONE;
pJob^.byException := 0;
pJob^.eState := E_MbJobState.QUEUED;
aQueue[uiQHead] := pJob;
uiQHead := uiNext;
Submit := TRUE;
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

PROPERTY_GET IsConnected : BOOL
// I_MbMaster: TRUE, solange die TCP-Verbindung steht
IsConnected := xConnected;
END_PROPERTY

PROPERTY_GET TraceLost : UDINT
// I_MbTraceSource: wegen vollem Puffer verworfene Eintraege
TraceLost := fbTrace.udiLost;
END_PROPERTY

PROPERTY_GET TraceName : STRING(40)
// I_MbTraceSource: Name des Kopfs im Mitschnitt
TraceName := CONCAT(CONCAT(CONCAT('TCP:', sIpAddress), ':'), TO_STRING(uiPort));
END_PROPERTY
END_FUNCTION_BLOCK
