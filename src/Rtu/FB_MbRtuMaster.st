FUNCTION_BLOCK FB_MbRtuMaster IMPLEMENTS I_MbMaster, I_MbTraceSource
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus (Namespace PAMB)
Baustein:		FB_MbRtuMaster
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Modbus-RTU-Kopf (Master) ueber RS-485 (SysCom).
Gleiche Schnittstelle wie FB_MbTcpMaster: Value-Instanzen bekommen ihn als itfMaster.
Warteschlange, Timeout mit Wiederholungen, CRC-Pruefung, Telegrammpause (3,5 Zeichen bzw. tMinGap),
Broadcast (Unit-ID 0) nur fuer Schreibauftraege, automatisches Wiederoeffnen der Schnittstelle.
Port-Nummer = N aus /etc/codesyscontrol/CODESYSControl_User.cfg, [SysCom] Linux.Devicefile.N=/dev/tty...
Jeden Zyklus in derselben Task aufrufen wie die Value-Instanzen; kurze Taskzykluszeit (z. B. 2-5 ms) empfohlen.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			19.12.2026		Jens Pasch (pAutomation.io)						Erstellung (Stand PA_Modbus 1.0.1.0)
1.1.0			27.12.2026		Jens Pasch (pAutomation.io)						Mitschnitt und Busscan fuer das Webinterface (I_MbTraceSource)

####################################################################################################################*)
VAR_INPUT
    xEnable          : BOOL;
    ePort            : SYS_COM_PORTS := SYS_COM_PORTS.SYS_COMPORT1;
    eBaudrate        : SYS_COM_BAUDRATE := SYS_COM_BAUDRATE.SYS_BR_9600;
    eParity          : SYS_COM_PARITY := SYS_COM_PARITY.SYS_NOPARITY;
    eStopBits        : SYS_COM_STOPBITS := SYS_COM_STOPBITS.SYS_ONESTOPBIT;
    tResponseTimeout : TIME := T#1S;
    uiRetries        : UINT := 2;
    tMinGap          : TIME := T#5MS;     // Mindestpause zwischen Telegrammen (zusaetzlich zu 3,5 Zeichen)
    tBroadcastDelay  : TIME := T#100MS;   // Pause nach Broadcast (Unit-ID 0)
    tReopenDelay     : TIME := T#5S;
    uiFailLimit      : UINT := 3;         // Timeouts in Folge, ab denen ein Slave als ausgefallen gilt (0 = aus)
    tProbeInterval   : TIME := T#10S;     // ausgefallene Slaves nur in diesem Abstand abfragen
    tScanTimeout     : TIME := T#200MS;   // Busscan: Wartezeit je Adresse
END_VAR
VAR_OUTPUT
    xConnected      : BOOL;               // Schnittstelle geoeffnet
    xError          : BOOL;
    eLastError      : E_MbError;
    udiLastSysError : UDINT;
    uiQueueCount    : UINT;
    udiTxCount      : UDINT;
    udiRxCount      : UDINT;
    udiErrorCount   : UDINT;
    udiTimeoutCount : UDINT;
    udiCrcErrors    : UDINT;
    stDiag          : ST_MbDiag;          // alle Diagnosewerte gesammelt
END_VAR
VAR
    fbDevices   : FB_MbDeviceStatus;
    fbTrace     : FB_MbTraceBuffer;
    fbScan      : FB_MbBusScan;
    xScanJob    : BOOL;                   // aktueller Auftrag gehoert zum Busscan
    tWait       : TIME;                   // Antwortzeit des aktuellen Auftrags
    abyIdle     : ARRAY[0..GVL_MbConst.MB_ADU_SIZE - 1] OF BYTE;   // Mitschnitt: Empfang ohne eigene Anfrage
    uiIdleLen   : UINT;
    tIdleByte   : TIME;
    eState      : E_MbRtuState := E_MbRtuState.DISABLED;
    hCom        : RTS_IEC_HANDLE := RTS_INVALID_HANDLE;
    stSettings  : SysComSettings;
    stSettingsEx: SysComSettingsEx;
    aQueue      : ARRAY[0..GVL_MbConst.MB_QUEUE_SIZE - 1] OF POINTER TO ST_MbJob;
    uiQHead     : UINT;
    uiQTail     : UINT;
    pCurJob     : POINTER TO ST_MbJob;
    abyTx       : ARRAY[0..GVL_MbConst.MB_ADU_SIZE - 1] OF BYTE;
    abyRx       : ARRAY[0..GVL_MbConst.MB_ADU_SIZE - 1] OF BYTE;
    uiTxLen     : UINT;
    uiRxLen     : UINT;
    uiExpLen    : UINT;
    uiTry       : UINT;
    tonTimer    : TON;
    tonGap      : TON;
    tGap        : TIME;
    tGapRun     : TIME;
    udiResult   : RTS_IEC_RESULT;
    wCrc        : WORD;
    eErr        : E_MbError;
    xBroadcast  : BOOL;
END_VAR

// Schrittkette Schnittstelle und Auftragsbearbeitung
CASE eState OF
E_MbRtuState.DISABLED:
    // Aus: wartende Auftraege abweisen, bei Freigabe Schnittstelle oeffnen
    xConnected := FALSE;
    FailQueue(E_MbError.NOT_CONNECTED);
    IF xEnable THEN
        xError := FALSE;
        eState := E_MbRtuState.OPEN;
    END_IF

E_MbRtuState.OPEN:
    // Schnittstelle mit 8 Datenbit oeffnen
    stSettings.sPort := ePort;
    stSettings.ulBaudrate := eBaudrate;
    stSettings.byParity := eParity;
    stSettings.byStopBits := eStopBits;
    stSettings.ulTimeout := 0;
    stSettings.ulBufferSize := 0;
    stSettingsEx.byByteSize := 8;
    stSettingsEx.bBinary := TRUE;
    hCom := SysComOpen2(ADR(stSettings), ADR(stSettingsEx), ADR(udiResult));
    IF hCom = RTS_INVALID_HANDLE THEN
        PortError(E_MbError.CONNECT_FAILED, udiResult);
    ELSE
        SysComPurge(hCom);
        // 3,5 Zeichen zu je 11 Bit; ueber 19200 Baud fest 1,75 ms (Modbus-Spezifikation)
        IF eBaudrate > SYS_COM_BAUDRATE.SYS_BR_19200 THEN
            tGap := T#2MS;
        ELSE
            tGap := UDINT_TO_TIME(38500 / TO_UDINT(eBaudrate) + 1);
        END_IF
        // wirksame Pause = groesserer Wert aus 3,5 Zeichen und tMinGap
        IF tMinGap > tGap THEN
            tGapRun := tMinGap;
        ELSE
            tGapRun := tGap;
        END_IF
        xConnected := TRUE;
        xError := FALSE;
        eState := E_MbRtuState.READY;
    END_IF

E_MbRtuState.READY:
    // Bereit: naechsten Auftrag aus der Warteschlange holen und senden
    ListenIdle();
    IF NOT xEnable THEN
        ClosePort();
        eState := E_MbRtuState.DISABLED;
    ELSIF fbScan.Next(uiQHead <> uiQTail) THEN
        // Busscan: eine Adresse abfragen, ohne Wiederholung und ohne Einfluss auf Geraetestatus und Fehlerzaehler
        pCurJob := ADR(fbScan.stJob);
        xScanJob := TRUE;
        xBroadcast := FALSE;
        tWait := tScanTimeout;
        uiTry := 255;
        IF SendJob() THEN
            eState := E_MbRtuState.WAIT_RESPONSE;
        END_IF
    ELSIF uiQHead <> uiQTail THEN
        pCurJob := aQueue[uiQTail];
        uiQTail := (uiQTail + 1) MOD GVL_MbConst.MB_QUEUE_SIZE;
        IF pCurJob <> 0 THEN
            pCurJob^.eState := E_MbJobState.BUSY;
            uiTry := 0;
            tWait := tResponseTimeout;
            fbScan.SetKnown(pCurJob^.byUnitId);
            xBroadcast := (pCurJob^.byUnitId = 0);
            IF xBroadcast AND pCurJob^.byFunction <= 4 THEN
                FinishJob(E_MbError.INVALID_PARAMETER);   // Lesen per Broadcast nicht erlaubt
            ELSIF fbDevices.IsBlocked(pCurJob^.byUnitId) THEN
                FinishJob(E_MbError.DEVICE_FAILED);
            ELSIF SendJob() THEN
                // Broadcast hat keine Antwort: sofort fertig, danach tBroadcastDelay Pause
                IF xBroadcast THEN
                    fbTrace.AddEntry(E_MbError.NONE, uiTry, ADR(abyTx), uiTxLen, ADR(abyRx), 0, 0);
                    FinishJob(E_MbError.NONE);
                    StartGap(tBroadcastDelay);
                ELSE
                    eState := E_MbRtuState.WAIT_RESPONSE;
                END_IF
            END_IF
        END_IF
    END_IF

E_MbRtuState.WAIT_RESPONSE:
    // Antwort sammeln, bei erwarteter Laenge CRC und Adresse pruefen
    tonTimer(IN := TRUE, PT := tWait);
    ReadAvailable();
    uiExpLen := FC_MbExpectedRtuLen(ADR(abyRx), uiRxLen, pCurJob^.byFunction);
    IF uiExpLen > GVL_MbConst.MB_ADU_SIZE THEN
        fbTrace.AddEntry(E_MbError.FOREIGN, 0, 0, 0, ADR(abyRx), uiRxLen, 0);
        uiRxLen := 0;                                   // unbrauchbar, verwerfen
    ELSIF uiExpLen > 0 AND uiRxLen >= uiExpLen THEN
        wCrc := FC_MbCrc16(ADR(abyRx), uiExpLen - 2);
        IF abyRx[uiExpLen - 2] <> WORD_TO_BYTE(wCrc) OR abyRx[uiExpLen - 1] <> WORD_TO_BYTE(SHR(wCrc, 8)) THEN
            IF xScanJob THEN
                fbScan.Garbled();
            ELSE
                udiCrcErrors := udiCrcErrors + 1;
            END_IF
            fbTrace.AddEntry(E_MbError.CRC_ERROR, uiTry, ADR(abyTx), uiTxLen, ADR(abyRx), uiExpLen, 0);
            uiRxLen := 0;                               // verwerfen, Timeout loest Wiederholung aus
        ELSIF abyRx[0] <> pCurJob^.byUnitId THEN
            fbTrace.AddEntry(E_MbError.FOREIGN, 0, 0, 0, ADR(abyRx), uiExpLen, 0);
            uiRxLen := 0;                               // fremde Antwort
        ELSE
            udiRxCount := udiRxCount + 1;
            eErr := FC_MbParsePdu(pCurJob, ADR(abyRx[1]), uiExpLen - 3);
            fbTrace.AddEntry(eErr, uiTry, ADR(abyTx), uiTxLen, ADR(abyRx), uiExpLen, 0);
            FinishJob(eErr);
            StartGap(tGapRun);
        END_IF
    END_IF

    // Timeout: wiederholen bis uiRetries, danach Auftrag mit TIMEOUT beenden
    IF eState = E_MbRtuState.WAIT_RESPONSE AND tonTimer.Q THEN
        IF NOT xScanJob THEN
            udiTimeoutCount := udiTimeoutCount + 1;
        END_IF
        fbTrace.AddEntry(E_MbError.TIMEOUT, uiTry, ADR(abyTx), uiTxLen, ADR(abyRx), uiRxLen, 0);
        IF NOT xScanJob AND uiTry < uiRetries THEN
            uiTry := uiTry + 1;
            SendJob();
        ELSE
            FinishJob(E_MbError.TIMEOUT);
            StartGap(tGapRun);
        END_IF
    END_IF

E_MbRtuState.GAP:
    // Telegrammpause abwarten
    ListenIdle();
    tonGap(IN := TRUE);
    IF tonGap.Q THEN
        tonGap(IN := FALSE);
        eState := E_MbRtuState.READY;
    END_IF

E_MbRtuState.REOPEN_WAIT:
    // Nach Schnittstellenfehler tReopenDelay warten, dann neu oeffnen
    xConnected := FALSE;
    FailQueue(E_MbError.NOT_CONNECTED);
    tonTimer(IN := TRUE, PT := tReopenDelay);
    IF NOT xEnable THEN
        tonTimer(IN := FALSE);
        eState := E_MbRtuState.DISABLED;
    ELSIF tonTimer.Q THEN
        tonTimer(IN := FALSE);
        eState := E_MbRtuState.OPEN;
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
stDiag.udiCrcErrors := udiCrcErrors;
stDiag.uiFailedDevices := fbDevices.FailedCount();

METHOD PRIVATE ClosePort
// Schnittstelle schliessen, Empfangspuffer verwerfen und einen Busscan abbrechen

fbScan.Stop();
IF hCom <> RTS_INVALID_HANDLE THEN
    SysComClose(hCom);
    hCom := RTS_INVALID_HANDLE;
END_IF
xConnected := FALSE;
uiRxLen := 0;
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
// Wird bei Download, Reset und Online-Change aufgerufen: Schnittstelle freigeben.
VAR_INPUT
    bInCopyCode : BOOL;
END_VAR

IF NOT bInCopyCode THEN
    ClosePort();
END_IF
FB_Exit := TRUE;
END_METHOD

METHOD PRIVATE FinishJob
// Aktuellen Auftrag mit Ergebnis eError abschliessen und Geraetestatus melden
VAR_INPUT
    eError : E_MbError;
END_VAR

// Auftrag des Busscans: nur dort melden
IF xScanJob THEN
    fbScan.Report(eError = E_MbError.NONE OR eError = E_MbError.EXCEPTION OR eError = E_MbError.INVALID_RESPONSE);
    xScanJob := FALSE;
    pCurJob := 0;
    tonTimer(IN := FALSE);
    RETURN;
END_IF

IF pCurJob <> 0 THEN
    pCurJob^.eError := eError;
    // Geraetestatus: Antwort = lebt, Timeout = keine Antwort
    CASE eError OF
    E_MbError.NONE, E_MbError.EXCEPTION, E_MbError.INVALID_RESPONSE:
        fbDevices.Report(pCurJob^.byUnitId, TRUE);
        fbScan.SetAnswer(pCurJob^.byUnitId, NOT xBroadcast);
    E_MbError.TIMEOUT:
        fbDevices.Report(pCurJob^.byUnitId, FALSE);
        fbScan.SetAnswer(pCurJob^.byUnitId, FALSE);
    END_CASE
    // Auftragsstatus setzen, Fehler zaehlen (DEVICE_FAILED nicht, das ist nur eine Rueckstellung)
    IF eError = E_MbError.NONE THEN
        pCurJob^.eState := E_MbJobState.DONE;
    ELSE
        pCurJob^.eState := E_MbJobState.ERROR;
        IF eError <> E_MbError.DEVICE_FAILED THEN
            udiErrorCount := udiErrorCount + 1;
            eLastError := eError;
        END_IF
    END_IF
END_IF

// Auftrag freigeben, Zeitueberwachung stoppen
pCurJob := 0;
tonTimer(IN := FALSE);
END_METHOD

METHOD PRIVATE FlushIdle
// Mitschnitt: gesammelte Byte ohne eigene Anfrage als fremdes Telegramm eintragen

IF uiIdleLen > 0 THEN
    fbTrace.AddEntry(E_MbError.FOREIGN, 0, 0, 0, ADR(abyIdle), uiIdleLen, 0);
    uiIdleLen := 0;
END_IF
END_METHOD

METHOD PRIVATE ListenIdle
// Nur bei laufendem Mitschnitt: mitlesen, was ohne eigene Anfrage auf dem Bus gesendet wird.
// Ohne Mitschnitt verwirft SendJob diese Byte wie bisher.
VAR
    udiRead : UDINT;
END_VAR

IF NOT fbTrace.xActive OR hCom = RTS_INVALID_HANDLE THEN
    uiIdleLen := 0;
    RETURN;
END_IF

// Vorhandene Byte ohne Warten lesen
udiRead := SysComRead(hCom, ADR(abyIdle[uiIdleLen]), GVL_MbConst.MB_ADU_SIZE - uiIdleLen, 0, ADR(udiResult));
IF udiRead > 0 THEN
    uiIdleLen := uiIdleLen + UDINT_TO_UINT(udiRead);
    tIdleByte := TIME();
END_IF

// Ende bei vollem Puffer oder 20 ms Ruhe
IF uiIdleLen >= GVL_MbConst.MB_ADU_SIZE OR (uiIdleLen > 0 AND TIME() - tIdleByte > T#20MS) THEN
    FlushIdle();
END_IF
END_METHOD

METHOD PRIVATE PortError
// Schnittstellenfehler merken, Port schliessen und in die Wartezeit fuer das Wiederoeffnen wechseln
VAR_INPUT
    eError    : E_MbError;
    udiSysErr : UDINT;
END_VAR

// Fehler ausgeben und zaehlen
xError := TRUE;
eLastError := eError;
udiLastSysError := udiSysErr;
udiErrorCount := udiErrorCount + 1;

// Schnittstelle schliessen, Wiederoeffnen nach tReopenDelay
ClosePort();
tonTimer(IN := FALSE);
eState := E_MbRtuState.REOPEN_WAIT;
END_METHOD

METHOD PRIVATE ReadAvailable
// Vorhandene Byte ohne Warten lesen und an den Empfangspuffer anhaengen
VAR
    udiRead : UDINT;
END_VAR

// Ueberlauf verhindern, dann lesen
IF uiRxLen >= GVL_MbConst.MB_ADU_SIZE THEN
    uiRxLen := 0;
END_IF
udiRead := SysComRead(hCom, ADR(abyRx[uiRxLen]), GVL_MbConst.MB_ADU_SIZE - uiRxLen, 0, ADR(udiResult));
IF udiRead > 0 THEN
    uiRxLen := uiRxLen + UDINT_TO_UINT(udiRead);
END_IF
END_METHOD

METHOD PRIVATE SendJob : BOOL
// Aktuellen Auftrag als RTU-Telegramm (Adresse + PDU + CRC) senden; FALSE bei Fehler
VAR
    uiPduLen  : UINT;
    udiSent   : UDINT;
END_VAR

// Slave-Adresse und PDU aufbauen
SendJob := FALSE;
abyTx[0] := pCurJob^.byUnitId;
uiPduLen := FC_MbBuildPdu(pCurJob, ADR(abyTx[1]), GVL_MbConst.MB_ADU_SIZE - 3);
IF uiPduLen = 0 THEN
    FinishJob(E_MbError.INVALID_PARAMETER);
    eState := E_MbRtuState.READY;
    RETURN;
END_IF

// CRC anhaengen
wCrc := FC_MbCrc16(ADR(abyTx), 1 + uiPduLen);
abyTx[1 + uiPduLen] := WORD_TO_BYTE(wCrc);              // CRC Low-Byte zuerst
abyTx[2 + uiPduLen] := WORD_TO_BYTE(SHR(wCrc, 8));
uiTxLen := 3 + uiPduLen;

// Empfang leeren und senden, bei Fehler Schnittstelle neu oeffnen
ListenIdle();
FlushIdle();
SysComPurge(hCom);                                       // alte Bytes verwerfen
uiRxLen := 0;
udiSent := SysComWrite(hCom, ADR(abyTx), uiTxLen, 0, ADR(udiResult));
IF udiSent <> uiTxLen THEN
    fbTrace.AddEntry(E_MbError.SEND_FAILED, uiTry, ADR(abyTx), uiTxLen, ADR(abyRx), 0, 0);
    FinishJob(E_MbError.SEND_FAILED);
    PortError(E_MbError.SEND_FAILED, udiResult);
    RETURN;
END_IF

// Gesendet: Antwortzeit ueberwachen
udiTxCount := udiTxCount + 1;
fbTrace.Start();
tonTimer(IN := FALSE);
tonTimer(IN := TRUE, PT := tWait);
SendJob := TRUE;
END_METHOD

METHOD PRIVATE StartGap
// Telegrammpause tPause starten (Schritt GAP)
VAR_INPUT
    tPause : TIME;
END_VAR

tonGap(IN := FALSE, PT := tPause);
eState := E_MbRtuState.GAP;
END_METHOD

METHOD Submit : BOOL
// I_MbMaster: Auftrag in die Warteschlange stellen; FALSE, wenn Schnittstelle zu oder Warteschlange voll
VAR_INPUT
    pJob : POINTER TO ST_MbJob;
END_VAR
VAR
    uiNext : UINT;
END_VAR

// Auftrag und Schnittstelle pruefen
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
// I_MbTraceSource: Busscan beginnen; FALSE, wenn die Schnittstelle zu ist oder schon ein Scan laeuft
VAR_INPUT
    byFrom : BYTE;
    byTo   : BYTE;
END_VAR

ScanStart := xConnected AND_THEN fbScan.Start(byFrom, byTo);
END_METHOD

METHOD ScanStatus : BOOL
// I_MbTraceSource: Stand des Busscans kopieren
VAR_INPUT
    pStatus : POINTER TO ST_MbScan;
END_VAR

ScanStatus := pStatus <> 0;
IF ScanStatus THEN
    pStatus^ := fbScan.stStatus;
END_IF
END_METHOD

METHOD ScanStop
// I_MbTraceSource: Busscan nach der laufenden Abfrage beenden

fbScan.Stop();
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
// I_MbMaster: TRUE, solange die Schnittstelle geoeffnet ist
IsConnected := xConnected;
END_PROPERTY

PROPERTY_GET TraceLost : UDINT
// I_MbTraceSource: wegen vollem Puffer verworfene Eintraege
TraceLost := fbTrace.udiLost;
END_PROPERTY

PROPERTY_GET TraceName : STRING(40)
// I_MbTraceSource: Name des Kopfs im Mitschnitt
TraceName := CONCAT('RTU:', TO_STRING(TO_UINT(ePort)));
END_PROPERTY
END_FUNCTION_BLOCK
