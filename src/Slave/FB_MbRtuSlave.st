FUNCTION_BLOCK FB_MbRtuSlave
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus (Namespace PAMB)
Baustein:		FB_MbRtuSlave
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Modbus-RTU-Slave ueber RS-485 (SysCom). Beantwortet Anfragen an byUnitId aus dem Registerabbild (I_MbSlaveImage).
Broadcast (Adresse 0) wird ausgefuehrt, aber nicht beantwortet.
Ein Port kann nur entweder Master oder Slave sein. Kurze Taskzykluszeit (2-5 ms) empfohlen.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			19.12.2026		Jens Pasch (pAutomation.io)						Erstellung (Stand PA_Modbus 1.0.1.0)

####################################################################################################################*)
VAR_INPUT
    xEnable     : BOOL;
    itfImage    : I_MbSlaveImage;
    ePort       : SYS_COM_PORTS := SYS_COM_PORTS.SYS_COMPORT1;
    eBaudrate   : SYS_COM_BAUDRATE := SYS_COM_BAUDRATE.SYS_BR_9600;
    eParity     : SYS_COM_PARITY := SYS_COM_PARITY.SYS_NOPARITY;
    eStopBits   : SYS_COM_STOPBITS := SYS_COM_STOPBITS.SYS_ONESTOPBIT;
    byUnitId    : BYTE := 1;            // eigene Slave-Adresse 1..247
    tSilence    : TIME := T#50MS;       // unvollstaendige Telegramme nach dieser Pause verwerfen
    tReopenDelay: TIME := T#5S;
END_VAR
VAR_OUTPUT
    xOpen           : BOOL;
    xError          : BOOL;
    eLastError      : E_MbError;
    udiLastSysError : UDINT;
    udiRequests     : UDINT;            // an uns gerichtete, gueltige Anfragen
    udiCrcErrors    : UDINT;
    udiOtherUnits   : UDINT;            // gueltige Telegramme an andere Slaves
END_VAR
VAR
    hCom         : RTS_IEC_HANDLE := RTS_INVALID_HANDLE;
    stSettings   : SysComSettings;
    stSettingsEx : SysComSettingsEx;
    abyRx        : ARRAY[0..GVL_MbConst.MB_ADU_SIZE - 1] OF BYTE;
    abyTx        : ARRAY[0..GVL_MbConst.MB_ADU_SIZE - 1] OF BYTE;
    uiRxLen      : UINT;
    tLastByte    : TIME;
    udiResult    : RTS_IEC_RESULT;
    tonReopen    : TON;
    xWaitReopen  : BOOL;
    udiRead      : UDINT;
    uiExp        : UINT;
    uiResp       : UINT;
    wCrc         : WORD;
    j            : UINT;
    xMore        : BOOL;
END_VAR

// Gesperrt: Schnittstelle schliessen, Fehler und Wartezeit zuruecksetzen
IF NOT xEnable THEN
    ClosePort();
    xError := FALSE;
    xWaitReopen := FALSE;
    tonReopen(IN := FALSE);
    RETURN;
END_IF

// Nach Fehler beim Oeffnen tReopenDelay abwarten
IF xWaitReopen THEN
    tonReopen(IN := TRUE, PT := tReopenDelay);
    IF NOT tonReopen.Q THEN
        RETURN;
    END_IF
    tonReopen(IN := FALSE);
    xWaitReopen := FALSE;
END_IF

// Schnittstelle mit 8 Datenbit oeffnen, falls noch nicht geschehen
IF hCom = RTS_INVALID_HANDLE THEN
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
        xError := TRUE;
        eLastError := E_MbError.CONNECT_FAILED;
        udiLastSysError := udiResult;
        xWaitReopen := TRUE;
        RETURN;
    END_IF
    SysComPurge(hCom);
    uiRxLen := 0;
    xOpen := TRUE;
    xError := FALSE;
END_IF

// empfangen
IF uiRxLen >= GVL_MbConst.MB_ADU_SIZE THEN
    uiRxLen := 0;
END_IF
udiRead := SysComRead(hCom, ADR(abyRx[uiRxLen]), GVL_MbConst.MB_ADU_SIZE - uiRxLen, 0, ADR(udiResult));
IF udiRead > 0 THEN
    uiRxLen := uiRxLen + UDINT_TO_UINT(udiRead);
    tLastByte := TIME();
END_IF

// vollstaendige Anfragen bearbeiten
xMore := TRUE;
WHILE xMore DO
    xMore := FALSE;
    uiExp := ExpectedRequestLen();
    IF uiExp > GVL_MbConst.MB_ADU_SIZE THEN
        uiRxLen := 0;
    ELSIF uiExp > 0 AND uiRxLen >= uiExp THEN
        // CRC pruefen
        wCrc := FC_MbCrc16(ADR(abyRx), uiExp - 2);
        IF abyRx[uiExp - 2] <> WORD_TO_BYTE(wCrc) OR abyRx[uiExp - 1] <> WORD_TO_BYTE(SHR(wCrc, 8)) THEN
            udiCrcErrors := udiCrcErrors + 1;
            uiRxLen := 0;                       // Synchronisation verloren, Puffer verwerfen
        ELSE
            // eigene Adresse oder Broadcast: aus dem Abbild bearbeiten
            IF abyRx[0] = byUnitId OR abyRx[0] = 0 THEN
                udiRequests := udiRequests + 1;
                IF itfImage <> 0 THEN
                    uiResp := itfImage.ProcessPdu(ADR(abyRx[1]), uiExp - 3, ADR(abyTx[1]));
                ELSE
                    abyTx[1] := abyRx[1] OR 16#80;
                    abyTx[2] := 4;
                    uiResp := 2;
                END_IF
                // Antwort mit Adresse und CRC senden (nicht bei Broadcast)
                IF abyRx[0] <> 0 AND uiResp > 0 THEN
                    abyTx[0] := byUnitId;
                    wCrc := FC_MbCrc16(ADR(abyTx), 1 + uiResp);
                    abyTx[1 + uiResp] := WORD_TO_BYTE(wCrc);
                    abyTx[2 + uiResp] := WORD_TO_BYTE(SHR(wCrc, 8));
                    IF SysComWrite(hCom, ADR(abyTx), 3 + uiResp, 0, ADR(udiResult)) <> 3 + uiResp THEN
                        xError := TRUE;
                        eLastError := E_MbError.SEND_FAILED;
                        udiLastSysError := udiResult;
                    END_IF
                END_IF
            ELSE
                udiOtherUnits := udiOtherUnits + 1;
            END_IF
            // bearbeitetes Telegramm aus dem Puffer entfernen, Rest weiter auswerten
            FOR j := uiExp TO uiRxLen - 1 DO
                abyRx[j - uiExp] := abyRx[j];
            END_FOR
            uiRxLen := uiRxLen - uiExp;
            xMore := uiRxLen > 0;
        END_IF
    END_IF
END_WHILE

// Reste nach einer Pause verwerfen
IF uiRxLen > 0 AND TIME() - tLastByte > tSilence THEN
    uiRxLen := 0;
END_IF

METHOD PRIVATE ClosePort
// Schnittstelle schliessen und Empfangspuffer verwerfen

IF hCom <> RTS_INVALID_HANDLE THEN
    SysComClose(hCom);
    hCom := RTS_INVALID_HANDLE;
END_IF
xOpen := FALSE;
uiRxLen := 0;
END_METHOD

METHOD PRIVATE ExpectedRequestLen : UINT
// Laenge einer Anfrage (Adresse + PDU + CRC); 0 = noch unbekannt

// Mindestens Adresse und Funktionscode noetig
ExpectedRequestLen := 0;
IF uiRxLen < 2 THEN
    RETURN;
END_IF

// Laenge je Funktionscode
CASE abyRx[1] OF
1, 2, 3, 4, 5, 6:
    ExpectedRequestLen := 8;
15, 16:
    IF uiRxLen >= 7 THEN
        ExpectedRequestLen := 9 + BYTE_TO_UINT(abyRx[6]);
    END_IF
END_CASE
// unbekannte Funktion: wird ueber tSilence verworfen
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
END_FUNCTION_BLOCK
