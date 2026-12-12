// Merkt sich je Slave-Adresse aufeinanderfolgende Timeouts.
// Ab uiFailLimit Timeouts gilt das Geraet als ausgefallen und wird nur noch alle tProbeInterval abgefragt,
// damit ein totes Geraet die anderen am selben Kopf nicht ausbremst.
{attribute 'hide'}
FUNCTION_BLOCK FB_MbDeviceStatus
VAR_INPUT
    uiFailLimit    : UINT := 3;
    tProbeInterval : TIME := T#10S;
END_VAR
VAR
    auiConsec : ARRAY[0..247] OF UINT;
    atLastTry : ARRAY[0..247] OF TIME;
END_VAR

METHOD FailedCount : UINT
VAR
    i : UINT;
END_VAR
FailedCount := 0;
IF uiFailLimit = 0 THEN
    RETURN;
END_IF
FOR i := 1 TO 247 DO
    IF auiConsec[i] >= uiFailLimit THEN
        FailedCount := FailedCount + 1;
    END_IF
END_FOR
END_METHOD

METHOD IsBlocked : BOOL
VAR_INPUT
    byUnit : BYTE;
END_VAR
VAR
    tNow : TIME;
END_VAR
IsBlocked := FALSE;
IF byUnit = 0 OR byUnit > 247 OR uiFailLimit = 0 THEN
    RETURN;
END_IF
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
VAR_INPUT
    byUnit : BYTE;
END_VAR
IsFailed := (byUnit > 0) AND (byUnit <= 247) AND (uiFailLimit > 0) AND (auiConsec[byUnit] >= uiFailLimit);
END_METHOD

METHOD Report
VAR_INPUT
    byUnit : BYTE;
    xAlive : BOOL;   // FALSE nur bei Timeout (keine Antwort)
END_VAR
IF byUnit = 0 OR byUnit > 247 THEN
    RETURN;
END_IF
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
VAR
    i : UINT;
END_VAR
FOR i := 0 TO 247 DO
    auiConsec[i] := 0;
END_FOR
END_METHOD
END_FUNCTION_BLOCK
