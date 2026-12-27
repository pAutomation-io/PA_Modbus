PROGRAM PRG_TestMitschnitt
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Baustein:		PRG_TestMitschnitt
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Prueft den Ringpuffer FB_MbTraceBuffer und den Ablauf FB_MbBusScan in der Simulation, ohne Netzwerk und Schnittstellen.
axOk zeigt jeden Fall, xAllOk das Gesamtergebnis (gueltig mit xDone).

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			27.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR
    axOk    : ARRAY[1..18] OF BOOL;
    xAllOk  : BOOL;
    xDone   : BOOL;
    fbScan  : PAMB.FB_MbBusScan;
    fbBuf   : PAMB.FB_MbTraceBuffer;
    stE     : PAMB.ST_MbTrace;
    abyTx   : ARRAY[0..299] OF BYTE;
    abyRx   : ARRAY[0..299] OF BYTE;
    tonWait : TON;
    uiStep  : UINT;
    i       : UINT;
    n       : UINT;
    xOrder  : BOOL;
END_VAR
CASE uiStep OF
0:
    FOR i := 0 TO 299 DO
        abyTx[i] := UINT_TO_BYTE(i MOD 256);
        abyRx[i] := UINT_TO_BYTE((i + 7) MOD 256);
    END_FOR
    // 1: ausgeschaltet entsteht kein Eintrag
    fbBuf.Start();
    fbBuf.AddEntry(PAMB.E_MbError.NONE, 0, ADR(abyTx), 8, ADR(abyRx), 7, 0);
    axOk[1] := NOT fbBuf.Read(ADR(stE));
    // Zeitmessung fuer Fall 2 bis 4 beginnen
    fbBuf.Enable(TRUE);
    fbBuf.Start();
    uiStep := 1;
1:
    tonWait(IN := TRUE, PT := T#200MS);
    IF tonWait.Q THEN
        fbBuf.AddEntry(PAMB.E_MbError.EXCEPTION, 2, ADR(abyTx), 8, ADR(abyRx), 5, 0);
        axOk[2] := fbBuf.Read(ADR(stE)) AND stE.eError = PAMB.E_MbError.EXCEPTION AND stE.byTry = 2;
        axOk[3] := stE.uiTxLen = 8 AND stE.uiRxLen = 5 AND stE.abyTx[7] = 7 AND stE.abyRx[4] = 11;
        axOk[4] := stE.udiTimeMs >= 200 AND stE.udiTimeMs < 400;
        // 5: danach leer
        axOk[5] := NOT fbBuf.Read(ADR(stE));
        // 6: zu lange Telegramme werden begrenzt
        fbBuf.AddEntry(PAMB.E_MbError.NONE, 0, ADR(abyTx), 300, ADR(abyRx), 300, 0);
        axOk[6] := fbBuf.Read(ADR(stE)) AND stE.uiTxLen = 260 AND stE.uiRxLen = 260 AND stE.abyRx[259] = 10;
        // 7, 8: voller Puffer verwirft neue Eintraege, Reihenfolge bleibt
        FOR i := 1 TO 40 DO
            fbBuf.AddEntry(PAMB.E_MbError.NONE, i, ADR(abyTx), 8, ADR(abyRx), 0, 0);
        END_FOR
        axOk[7] := fbBuf.udiLost = 9;
        n := 0;
        xOrder := TRUE;
        WHILE fbBuf.Read(ADR(stE)) DO
            n := n + 1;
            xOrder := xOrder AND BYTE_TO_UINT(stE.byTry) = n;
        END_WHILE
        axOk[8] := xOrder AND n = 31;
        // 9: Einschalten verwirft Altes und setzt den Zaehler zurueck
        fbBuf.AddEntry(PAMB.E_MbError.NONE, 0, ADR(abyTx), 8, ADR(abyRx), 0, 0);
        fbBuf.Enable(FALSE);
        fbBuf.Enable(TRUE);
        axOk[9] := fbBuf.udiLost = 0 AND NOT fbBuf.Read(ADR(stE));
        // 10: ungueltiger Zeiger wird abgefangen
        axOk[10] := NOT fbBuf.Read(0);
        // 11, 12: fremdes Telegramm ohne Anfrage, Absender-IP wird uebernommen und wieder geleert
        fbBuf.AddEntry(PAMB.E_MbError.FOREIGN, 0, 0, 0, ADR(abyRx), 8, ADR(abyTx[1]));
        axOk[11] := fbBuf.Read(ADR(stE)) AND stE.uiTxLen = 0 AND stE.uiRxLen = 8 AND stE.abyPeer[0] = 1 AND stE.abyPeer[3] = 4;
        fbBuf.AddEntry(PAMB.E_MbError.NONE, 0, ADR(abyTx), 8, ADR(abyRx), 7, 0);
        axOk[12] := fbBuf.Read(ADR(stE)) AND stE.abyPeer[0] = 0 AND stE.abyPeer[3] = 0;
        // 13: ungueltige Bereiche werden abgelehnt, ohne Start keine Abfrage
        axOk[13] := NOT fbScan.Start(0, 10) AND NOT fbScan.Start(1, 248) AND NOT fbScan.Start(5, 4) AND NOT fbScan.Next(FALSE);
        // 14: Adresse 2 gehoert zum Programm und wird ausgelassen, nur FC 03 mit einem Register
        fbScan.SetKnown(2);
        fbScan.SetAnswer(2, TRUE);
        axOk[14] := fbScan.Start(1, 4) AND NOT fbScan.Start(1, 4) AND fbScan.Next(FALSE);
        axOk[14] := axOk[14] AND fbScan.stJob.byUnitId = 1 AND fbScan.stJob.byFunction = 3 AND fbScan.stJob.uiQuantity = 1;
        fbScan.Report(FALSE);
        // 15: wartet das Programm, ist es nach jeder Abfrage einmal an der Reihe
        axOk[15] := NOT fbScan.Next(TRUE) AND fbScan.Next(TRUE) AND fbScan.stJob.byUnitId = 3;
        fbScan.Report(TRUE);
        axOk[15] := axOk[15] AND fbScan.Next(FALSE) AND fbScan.stJob.byUnitId = 4;
        fbScan.Garbled();
        fbScan.Report(FALSE);
        // 16: Ende nach der letzten Adresse, Ergebnis je Adresse
        axOk[16] := NOT fbScan.Next(FALSE) AND NOT fbScan.stStatus.xActive;
        axOk[16] := axOk[16] AND fbScan.stStatus.abyUnit[1] = 4 AND fbScan.stStatus.abyUnit[2] = 3;
        axOk[16] := axOk[16] AND fbScan.stStatus.abyUnit[3] = 12 AND fbScan.stStatus.abyUnit[4] = 20;
        // 17: Abbruch wirkt sofort, Ergebnisse bleiben
        axOk[17] := fbScan.Start(3, 247) AND fbScan.Next(FALSE);
        fbScan.Report(TRUE);
        fbScan.Stop();
        axOk[17] := axOk[17] AND NOT fbScan.Next(FALSE) AND fbScan.stStatus.abyUnit[3] = 12 AND fbScan.stStatus.abyUnit[4] = 0;
        // 18: voller Bereich bis 247 endet
        n := 0;
        axOk[18] := fbScan.Start(1, 247);
        WHILE fbScan.Next(FALSE) AND n < 300 DO
            fbScan.Report(FALSE);
            n := n + 1;
        END_WHILE
        axOk[18] := axOk[18] AND n = 246 AND NOT fbScan.stStatus.xActive;
        xAllOk := TRUE;
        FOR i := 1 TO 18 DO
            xAllOk := xAllOk AND axOk[i];
        END_FOR
        xDone := TRUE;
        uiStep := 2;
    END_IF
END_CASE
END_PROGRAM
