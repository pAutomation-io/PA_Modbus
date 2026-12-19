{attribute 'hide'}
FUNCTION_BLOCK FB_MbDeviceStatus
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus (Namespace PAMB)
Baustein:		FB_MbDeviceStatus
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Merkt sich je Slave-Adresse aufeinanderfolgende Timeouts.
Ab uiFailLimit Timeouts gilt das Geraet als ausgefallen und wird nur noch alle tProbeInterval abgefragt,
damit ein totes Geraet die anderen am selben Kopf nicht ausbremst.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			19.12.2026		Jens Pasch (pAutomation.io)						Erstellung (Stand PA_Modbus 1.0.1.0)

####################################################################################################################*)
VAR_INPUT
    uiFailLimit    : UINT := 3;        // Timeouts in Folge bis "ausgefallen", 0 = Funktion aus
    tProbeInterval : TIME := T#10S;    // Abstand der Pruefabfragen an ein ausgefallenes Geraet
END_VAR
VAR
    auiConsec : ARRAY[0..247] OF UINT;
    atLastTry : ARRAY[0..247] OF TIME;
END_VAR

METHOD FailedCount : UINT
// Anzahl der Slave-Adressen, die zurzeit als ausgefallen gelten
VAR
    i : UINT;
END_VAR

// Funktion aus: keine ausgefallenen Geraete
FailedCount := 0;
IF uiFailLimit = 0 THEN
    RETURN;
END_IF

// Adressen 1..247 zaehlen
FOR i := 1 TO 247 DO
    IF auiConsec[i] >= uiFailLimit THEN
        FailedCount := FailedCount + 1;
    END_IF
END_FOR
END_METHOD

METHOD IsBlocked : BOOL
// TRUE, wenn ein Auftrag an byUnit zurueckgestellt werden soll (ausgefallen, Pruefintervall laeuft)
VAR_INPUT
    byUnit : BYTE;
END_VAR
VAR
    tNow : TIME;
END_VAR

// Broadcast, ungueltige Adresse oder Funktion aus: nie sperren
IsBlocked := FALSE;
IF byUnit = 0 OR byUnit > 247 OR uiFailLimit = 0 THEN
    RETURN;
END_IF

// Ausgefallenes Geraet: nur nach Ablauf von tProbeInterval eine Pruefabfrage zulassen
IF auiConsec[byUnit] >= uiFailLimit THEN
    tNow := TIME();
    IF tNow - atLastTry[byUnit] >= tProbeInterval THEN
        atLastTry[byUnit] := tNow;      // Pruefabfrage zulassen
    ELSE
        IsBlocked := TRUE;
    END_IF
END_IF
END_METHOD

METHOD IsFailed : BOOL
// TRUE, wenn byUnit zurzeit als ausgefallen gilt
VAR_INPUT
    byUnit : BYTE;
END_VAR

IsFailed := (byUnit > 0) AND (byUnit <= 247) AND (uiFailLimit > 0) AND (auiConsec[byUnit] >= uiFailLimit);
END_METHOD

METHOD Report
// Ergebnis eines Auftrags melden: Antwort erhalten (xAlive) oder Timeout
VAR_INPUT
    byUnit : BYTE;
    xAlive : BOOL;   // FALSE nur bei Timeout (keine Antwort)
END_VAR

// Broadcast und ungueltige Adressen nicht fuehren
IF byUnit = 0 OR byUnit > 247 THEN
    RETURN;
END_IF

// Antwort: Zaehler loeschen. Timeout: Zaehler erhoehen (begrenzt) und Zeitpunkt merken
IF xAlive THEN
    auiConsec[byUnit] := 0;
ELSE
    IF auiConsec[byUnit] < 65535 THEN
        auiConsec[byUnit] := auiConsec[byUnit] + 1;
    END_IF
    atLastTry[byUnit] := TIME();
END_IF
END_METHOD

METHOD ResetAll
// Alle Timeout-Zaehler loeschen (z. B. nach Neuverbindung des Kopfs)
VAR
    i : UINT;
END_VAR

FOR i := 0 TO 247 DO
    auiConsec[i] := 0;
END_FOR
END_METHOD
END_FUNCTION_BLOCK
