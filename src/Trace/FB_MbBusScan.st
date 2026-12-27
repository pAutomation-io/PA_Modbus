FUNCTION_BLOCK FB_MbBusScan
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus (Namespace PAMB)
Baustein:		FB_MbBusScan
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Ablauf des Busscans eines RTU-Kopfs: fragt Adresse fuer Adresse einmal ein Holding Register ab (FC 03, nur lesend).
Adressen, die das Programm selbst abfragt, laesst der Scan aus, ihr Stand kommt aus den eigenen Auftraegen.
Hat das Programm Auftraege, wechseln sich Scan und Programm ab. Senden und Empfangen erledigt der Kopf.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			27.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR_OUTPUT
    stStatus : ST_MbScan;
    stJob    : ST_MbJob;      // Auftrag fuer die naechste Adresse, gueltig nach Next = TRUE
END_VAR
VAR
    uiNext   : UINT;          // naechste zu pruefende Adresse
    xOwnTurn : BOOL;          // nach einer Scan-Abfrage ist das Programm an der Reihe
END_VAR
;

METHOD Next : BOOL
// TRUE: stJob als naechstes senden. FALSE: kein Scan aktiv, Scan fertig oder das Programm ist an der Reihe
VAR_INPUT
    xOwnWaiting : BOOL;       // Auftraege des Programms warten
END_VAR

Next := FALSE;
IF NOT stStatus.xActive THEN
    RETURN;
END_IF

// Abwechseln, damit die eigene Kommunikation weiterlaeuft
IF xOwnTurn THEN
    xOwnTurn := FALSE;
    IF xOwnWaiting THEN
        RETURN;
    END_IF
END_IF

// Adressen des Programms ueberspringen
WHILE uiNext <= BYTE_TO_UINT(stStatus.byTo) DO
    IF (stStatus.abyUnit[uiNext] AND 1) = 0 THEN
        EXIT;
    END_IF
    uiNext := uiNext + 1;
END_WHILE
IF uiNext > BYTE_TO_UINT(stStatus.byTo) THEN
    stStatus.xActive := FALSE;
    RETURN;
END_IF

// Ein Holding Register ab Adresse 0 lesen; auch eine Exception zeigt, dass ein Geraet da ist
stJob.byUnitId := UINT_TO_BYTE(uiNext);
stJob.byFunction := 3;
stJob.uiAddress := 0;
stJob.uiQuantity := 1;
stJob.uiDataLen := 0;
stStatus.byCurrent := stJob.byUnitId;
uiNext := uiNext + 1;
xOwnTurn := TRUE;
Next := TRUE;
END_METHOD

METHOD Garbled
// Auf die aktuelle Adresse kam eine Antwort mit falscher Pruefsumme

stStatus.abyUnit[stStatus.byCurrent] := stStatus.abyUnit[stStatus.byCurrent] OR 16;
END_METHOD

METHOD Report
// Ergebnis der Abfrage der aktuellen Adresse
VAR_INPUT
    xAnswer : BOOL;
END_VAR

stStatus.abyUnit[stStatus.byCurrent] := stStatus.abyUnit[stStatus.byCurrent] OR 4;
IF xAnswer THEN
    stStatus.abyUnit[stStatus.byCurrent] := stStatus.abyUnit[stStatus.byCurrent] OR 8;
END_IF
END_METHOD

METHOD SetAnswer
// Ergebnis eines Auftrags aus dem Programm: antwortet das Geraet?
VAR_INPUT
    byUnit  : BYTE;
    xAnswer : BOOL;
END_VAR

IF byUnit = 0 OR byUnit > 247 THEN
    RETURN;
END_IF
IF xAnswer THEN
    stStatus.abyUnit[byUnit] := stStatus.abyUnit[byUnit] OR 2;
ELSE
    stStatus.abyUnit[byUnit] := stStatus.abyUnit[byUnit] AND 16#FD;
END_IF
END_METHOD

METHOD SetKnown
// Adresse kommt im Programm vor
VAR_INPUT
    byUnit : BYTE;
END_VAR

IF byUnit > 0 AND byUnit <= 247 THEN
    stStatus.abyUnit[byUnit] := stStatus.abyUnit[byUnit] OR 1;
END_IF
END_METHOD

METHOD Start : BOOL
// Scan von byFrom bis byTo beginnen; FALSE bei ungueltigem Bereich oder wenn schon einer laeuft
VAR_INPUT
    byFrom : BYTE;
    byTo   : BYTE;
END_VAR
VAR
    k : UINT;
END_VAR

Start := FALSE;
IF stStatus.xActive OR byFrom = 0 OR byTo > 247 OR byFrom > byTo THEN
    RETURN;
END_IF

// Ergebnis des letzten Scans loeschen, Wissen ueber das Programm behalten
FOR k := 0 TO 247 DO
    stStatus.abyUnit[k] := stStatus.abyUnit[k] AND 3;
END_FOR
uiNext := BYTE_TO_UINT(byFrom);
stStatus.byTo := byTo;
stStatus.byCurrent := byFrom;
stStatus.xActive := TRUE;
xOwnTurn := FALSE;
Start := TRUE;
END_METHOD

METHOD Stop
// Scan abbrechen, bisherige Ergebnisse bleiben stehen

stStatus.xActive := FALSE;
END_METHOD
END_FUNCTION_BLOCK
