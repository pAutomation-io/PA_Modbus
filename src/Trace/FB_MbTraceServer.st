FUNCTION_BLOCK FB_MbTraceServer
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus (Namespace PAMB)
Baustein:		FB_MbTraceServer
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Gibt den Modbus-Mitschnitt der Koepfe an das Webinterface der IPC Box auf demselben Geraet weiter.
Lauscht per UDP nur auf 127.0.0.1, von aussen ist der Port nicht erreichbar. Geschrieben wird auf den Bus
darueber nie; der Busscan fragt nur lesend ab und laesst sich mit xAllowScan sperren.
Der Mitschnitt laeuft nur, solange das Webinterface ihn anfordert, und endet spaetestens nach tTimeout.
Koepfe in aitfSource eintragen und jeden Zyklus in derselben Task aufrufen wie die Koepfe.
Koepfe in mehreren Tasks: je Task ein eigener Server mit uiPort 17502, 17503, 17504 bzw. 17505.
Aufbau der Datagramme: src/Trace/README.md

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			27.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR_INPUT
    xEnable    : BOOL := TRUE;
    uiPort     : UINT := 17502;          // UDP-Port auf 127.0.0.1, das Webinterface fragt 17502..17505
    aitfSource : ARRAY[0..GVL_MbConst.MB_TRACE_SOURCES - 1] OF I_MbTraceSource;   // Koepfe, freie Plaetze bleiben leer
    xAllowScan : BOOL := TRUE;           // Busscan an RTU-Koepfen erlauben
    tTimeout   : TIME := T#10S;          // ohne neue Anforderung danach ausschalten
END_VAR
VAR_OUTPUT
    xActive         : BOOL;              // Mitschnitt laeuft
    xError          : BOOL;              // UDP-Port nicht verfuegbar
    udiLastSysError : UDINT;
    udiSent         : UDINT;             // weitergegebene Eintraege
END_VAR
VAR
    hSocket   : RTS_IEC_HANDLE := RTS_INVALID_HANDLE;
    stAddr    : SOCKADDRESS;
    stPeer    : SOCKADDRESS;             // Absender der letzten Anforderung
    stFdSet   : SOCKET_FD_SET;
    stTv      : SOCKET_TIMEVAL;
    diReady   : DINT;
    diParam   : DINT;
    udiResult : RTS_IEC_RESULT;
    stEntry   : ST_MbTrace;
    stScan    : ST_MbScan;
    abyBuf    : ARRAY[0..GVL_MbConst.MB_TRACE_BUF - 1] OF BYTE;
    tonActive : TON;
    tonRetry  : TON;
    i         : UINT;
    n         : UINT;
END_VAR

// Gesperrt: Mitschnitt beenden und Port freigeben
IF NOT xEnable THEN
    SetActive(FALSE);
    CloseSocket();
    xError := FALSE;
    tonRetry(IN := FALSE);
    RETURN;
END_IF

// Port oeffnen, nach einem Fehler erst nach 10 s wieder versuchen
IF hSocket = RTS_INVALID_HANDLE THEN
    tonRetry(IN := xError, PT := T#10S);
    IF NOT xError OR tonRetry.Q THEN
        tonRetry(IN := FALSE);
        OpenSocket();
    END_IF
    RETURN;
END_IF

// Anforderungen des Webinterface annehmen
Receive();

// Ohne neue Anforderung ausschalten
tonActive(IN := xActive, PT := tTimeout);
IF tonActive.Q THEN
    SetActive(FALSE);
END_IF

// Neue Eintraege weitergeben, je Kopf und Zyklus hoechstens 4
IF xActive THEN
    FOR i := 0 TO GVL_MbConst.MB_TRACE_SOURCES - 1 DO
        IF aitfSource[i] <> 0 THEN
            aitfSource[i].TraceEnable(TRUE);
            FOR n := 1 TO 4 DO
                IF NOT aitfSource[i].TraceRead(ADR(stEntry)) THEN
                    EXIT;
                END_IF
                SendEntry(i);
            END_FOR
        END_IF
    END_FOR
END_IF

METHOD PRIVATE CloseSocket
// UDP-Port freigeben

IF hSocket <> RTS_INVALID_HANDLE THEN
    SysSockClose(hSocket);
    hSocket := RTS_INVALID_HANDLE;
END_IF
END_METHOD

METHOD FB_Exit : BOOL
// Wird bei Download, Reset und Online-Change aufgerufen: Port freigeben
VAR_INPUT
    bInCopyCode : BOOL;   // TRUE: Instanz wird bei Online-Change kopiert
END_VAR

IF NOT bInCopyCode THEN
    CloseSocket();
END_IF
FB_Exit := TRUE;
END_METHOD

METHOD PRIVATE OpenSocket
// UDP-Socket nicht blockierend anlegen und an 127.0.0.1 binden

xError := TRUE;
hSocket := SysSockCreate(SOCKET_AF_INET, SOCKET_DGRAM, SOCKET_IPPROTO_UDP, ADR(udiResult));
IF hSocket = RTS_INVALID_HANDLE THEN
    udiLastSysError := udiResult;
    RETURN;
END_IF
diParam := 1;
SysSockIoctl(hSocket, SOCKET_FIONBIO, ADR(diParam));

stAddr.sin_family := SOCKET_AF_INET;
stAddr.sin_port := WORD_TO_UINT(SysSockHtons(UINT_TO_WORD(uiPort)));
udiResult := SysSockInetAddr('127.0.0.1', ADR(stAddr.sin_addr));
IF udiResult = CmpErrors.Errors.ERR_OK THEN
    udiResult := SysSockBind(hSocket, ADR(stAddr), SIZEOF(stAddr));
END_IF
IF udiResult <> CmpErrors.Errors.ERR_OK THEN
    udiLastSysError := udiResult;
    CloseSocket();
    RETURN;
END_IF
xError := FALSE;
END_METHOD

METHOD PRIVATE PutUdint
// Wert mit dem hoechsten Byte zuerst nach abyBuf schreiben
VAR_INPUT
    uiPos    : UINT;
    udiValue : UDINT;
END_VAR

abyBuf[uiPos] := UDINT_TO_BYTE(SHR(udiValue, 24));
abyBuf[uiPos + 1] := UDINT_TO_BYTE(SHR(udiValue, 16));
abyBuf[uiPos + 2] := UDINT_TO_BYTE(SHR(udiValue, 8));
abyBuf[uiPos + 3] := UDINT_TO_BYTE(udiValue);
END_METHOD

METHOD PRIVATE Receive
// Hoechstens eine Anforderung je Zyklus lesen: 'PMT1' und 'S' (Start), 'E' (Ende), 'C' (Busscan) oder 'X' (Scan abbrechen)
VAR
    diRecv : __XINT;
    stFrom : SOCKADDRESS;
    k      : UINT;
END_VAR

// Ohne Warten pruefen, ob etwas da ist
SysSockFdZero(stFdSet);
SysSockFdInit(hSocket, stFdSet);
stTv.tv_sec := 0;
stTv.tv_usec := 0;
diReady := 0;
SysSockSelect(SOCKET_FD_SETSIZE, ADR(stFdSet), 0, 0, ADR(stTv), ADR(diReady));
IF diReady <= 0 OR NOT SysSockFdIsset(hSocket, stFdSet) THEN
    RETURN;
END_IF
diRecv := SysSockRecvFrom(hSocket, ADR(abyBuf), SIZEOF(abyBuf), 0, ADR(stFrom), SIZEOF(stFrom), ADR(udiResult));

// Kennung pruefen, Fremdes ignorieren
IF diRecv < 5 OR abyBuf[0] <> 16#50 OR abyBuf[1] <> 16#4D OR abyBuf[2] <> 16#54 OR abyBuf[3] <> 16#31 THEN
    RETURN;
END_IF

CASE abyBuf[4] OF
16#53:
    // 'S': einschalten bzw. verlaengern und den Stand jedes Kopfs melden
    stPeer := stFrom;
    tonActive(IN := FALSE);
    SetActive(TRUE);
    FOR k := 0 TO GVL_MbConst.MB_TRACE_SOURCES - 1 DO
        IF aitfSource[k] <> 0 THEN
            SendStatus(k);
            SendScan(k);
        END_IF
    END_FOR
16#45:
    // 'E': sofort ausschalten
    SetActive(FALSE);
16#43:
    // 'C' mit Kopf, von, bis: Busscan starten, nur bei laufendem Mitschnitt
    IF diRecv = 8 AND xActive AND xAllowScan THEN
        k := BYTE_TO_UINT(abyBuf[5]);
        IF k < GVL_MbConst.MB_TRACE_SOURCES THEN
            IF aitfSource[k] <> 0 THEN
                aitfSource[k].ScanStart(abyBuf[6], abyBuf[7]);
                SendScan(k);
            END_IF
        END_IF
    END_IF
16#58:
    // 'X' mit Kopf: Busscan abbrechen
    IF diRecv = 6 AND xActive THEN
        k := BYTE_TO_UINT(abyBuf[5]);
        IF k < GVL_MbConst.MB_TRACE_SOURCES THEN
            IF aitfSource[k] <> 0 THEN
                aitfSource[k].ScanStop();
                SendScan(k);
            END_IF
        END_IF
    END_IF
END_CASE
END_METHOD

METHOD PRIVATE SendBuffer
// abyBuf an das Webinterface senden; Fehler sind unkritisch und werden nur gemerkt
VAR_INPUT
    uiLen : UINT;
END_VAR
VAR
    diSent : __XINT;
END_VAR

diSent := SysSockSendTo(hSocket, ADR(abyBuf), uiLen, 0, ADR(stPeer), SIZEOF(stPeer), ADR(udiResult));
IF diSent <> uiLen THEN
    udiLastSysError := udiResult;
END_IF
END_METHOD

METHOD PRIVATE SendEntry
// stEntry als Telegramm-Datagramm senden
VAR_INPUT
    uiSource : UINT;
END_VAR
VAR
    k : UINT;
END_VAR

SetHeader(16#54, uiSource);              // 'T'
abyBuf[6] := INT_TO_BYTE(stEntry.eError);
abyBuf[7] := stEntry.byTry;
PutUdint(8, stEntry.udiTimeMs);
abyBuf[12] := UINT_TO_BYTE(stEntry.uiTxLen / 256);
abyBuf[13] := UINT_TO_BYTE(stEntry.uiTxLen MOD 256);
abyBuf[14] := UINT_TO_BYTE(stEntry.uiRxLen / 256);
abyBuf[15] := UINT_TO_BYTE(stEntry.uiRxLen MOD 256);
FOR k := 0 TO 3 DO
    abyBuf[16 + k] := stEntry.abyPeer[k];
END_FOR
k := 0;
WHILE k < stEntry.uiTxLen DO
    abyBuf[20 + k] := stEntry.abyTx[k];
    k := k + 1;
END_WHILE
k := 0;
WHILE k < stEntry.uiRxLen DO
    abyBuf[20 + stEntry.uiTxLen + k] := stEntry.abyRx[k];
    k := k + 1;
END_WHILE
SendBuffer(20 + stEntry.uiTxLen + stEntry.uiRxLen);
udiSent := udiSent + 1;
END_METHOD

METHOD PRIVATE SendScan
// Stand des Busscans senden, wenn der Kopf scannen kann
VAR_INPUT
    uiSource : UINT;
END_VAR
VAR
    k : UINT;
END_VAR

IF NOT aitfSource[uiSource].ScanStatus(ADR(stScan)) THEN
    RETURN;
END_IF
SetHeader(16#42, uiSource);              // 'B'
abyBuf[6] := BOOL_TO_BYTE(stScan.xActive);
IF NOT xAllowScan THEN
    abyBuf[6] := 2;                      // gesperrt
END_IF
abyBuf[7] := stScan.byCurrent;
abyBuf[8] := stScan.byTo;
FOR k := 1 TO 247 DO
    abyBuf[8 + k] := stScan.abyUnit[k];
END_FOR
SendBuffer(256);
END_METHOD

METHOD PRIVATE SendStatus
// Name des Kopfs und Zahl der verworfenen Eintraege senden
VAR_INPUT
    uiSource : UINT;
END_VAR
VAR
    sName : STRING(40);
    uiLen : UINT;
    k     : UINT;
END_VAR

sName := aitfSource[uiSource].TraceName;
uiLen := INT_TO_UINT(LEN(sName));
SetHeader(16#4E, uiSource);              // 'N'
PutUdint(6, aitfSource[uiSource].TraceLost);
abyBuf[10] := UINT_TO_BYTE(uiLen);
k := 0;
WHILE k < uiLen DO
    abyBuf[11 + k] := sName[k];
    k := k + 1;
END_WHILE
SendBuffer(11 + uiLen);
END_METHOD

METHOD PRIVATE SetActive
// Mitschnitt in allen Koepfen ein- oder ausschalten; ohne Mitschnitt laeuft auch kein Busscan
VAR_INPUT
    xOn : BOOL;
END_VAR
VAR
    k : UINT;
END_VAR

IF xOn = xActive THEN
    RETURN;
END_IF
xActive := xOn;
FOR k := 0 TO GVL_MbConst.MB_TRACE_SOURCES - 1 DO
    IF aitfSource[k] <> 0 THEN
        aitfSource[k].TraceEnable(xOn);
        IF NOT xOn THEN
            aitfSource[k].ScanStop();
        END_IF
    END_IF
END_FOR
END_METHOD

METHOD PRIVATE SetHeader
// Kennung 'PMT1', Art und Nummer des Kopfs
VAR_INPUT
    byKind   : BYTE;
    uiSource : UINT;
END_VAR

abyBuf[0] := 16#50;
abyBuf[1] := 16#4D;
abyBuf[2] := 16#54;
abyBuf[3] := 16#31;
abyBuf[4] := byKind;
abyBuf[5] := UINT_TO_BYTE(uiSource);
END_METHOD
END_FUNCTION_BLOCK
