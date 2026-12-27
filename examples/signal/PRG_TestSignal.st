PROGRAM PRG_TestSignal
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Baustein:		PRG_TestSignal
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Prueft FB_MbAnaSignal und FB_MbBinSignal ohne Geraete. Laeuft nach dem Start von selbst, Dauer etwa 3 s.
axOk zeigt jeden Fall, xAllOk das Gesamtergebnis (gueltig mit xDone).

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			27.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR
    axOk     : ARRAY[1..20] OF BOOL;
    xAllOk   : BOOL;
    xDone    : BOOL;
    fbA      : PAMB.FB_MbAnaSignal;       // Kette ohne Zeitverhalten
    stA      : PAMB.ST_MbAnaCfg;
    stLeer   : PAMB.ST_MbAnaCfg;          // Vorgabewerte
    fbF      : PAMB.FB_MbAnaSignal;       // Filter
    stF      : PAMB.ST_MbAnaCfg;
    fbB      : PAMB.FB_MbBinSignal;       // Kette ohne Zeitverhalten
    stB      : PAMB.ST_MbBinCfg;
    stLeerB  : PAMB.ST_MbBinCfg;          // Vorgabewerte
    fbD      : PAMB.FB_MbBinSignal;       // Verzoegerung
    stD      : PAMB.ST_MbBinCfg;
    xIn      : BOOL;
    tonStep  : TON;
    uiStep   : UINT;
    uiI      : UINT;
END_VAR
CASE uiStep OF
0:
    // Analog, Vorgabewerte: unveraendert
    fbA(rIn := 123.456, stCfg := stLeer);
    axOk[1] := fbA.rOut = 123.456 AND NOT fbA.xLimitAlarm AND NOT fbA.xManualActive;

    // Zwei-Punkt-Kennlinie 0..10 V auf -50..150 Grad
    stA := stLeer; stA.xTwoPoint := TRUE; stA.rX2 := 10.0; stA.rY1 := -50.0; stA.rY2 := 150.0;
    fbA(rIn := 5.0, stCfg := stA);
    axOk[2] := ABS(fbA.rOut - 50.0) < 0.001;

    // Kennlinie begrenzt
    stA.xTwoPointLimit := TRUE;
    fbA(rIn := 12.0, stCfg := stA);
    axOk[3] := ABS(fbA.rOut - 150.0) < 0.001;

    // rX1 = rX2: keine Division durch 0, Wert unveraendert
    stA.rX2 := 0.0;
    fbA(rIn := 7.0, stCfg := stA);
    axOk[4] := fbA.rOut = 7.0;

    // Offset
    stA := stLeer; stA.rOffset := -1.5;
    fbA(rIn := 20.0, stCfg := stA);
    axOk[5] := ABS(fbA.rOut - 18.5) < 0.001;

    // Grenzwert: begrenzen und melden
    stA := stLeer; stA.xLimit := TRUE; stA.rMin := 0.0; stA.rMax := 50.0;
    fbA(rIn := 60.0, stCfg := stA);
    axOk[6] := fbA.rOut = 50.0 AND fbA.xLimitAlarm;

    // Grenzwert: ungueltiger Wert loest keinen Alarm aus
    fbA(rIn := 60.0, xValid := FALSE, stCfg := stA);
    axOk[7] := NOT fbA.xLimitAlarm;

    // Grenzwert: Ersatzwert
    stA.eLimitMode := PAMB.E_MbLimitMode.REPLACEMENT; stA.rReplacement := 21.0;
    fbA(rIn := -5.0, xValid := TRUE, stCfg := stA);
    axOk[8] := fbA.rOut = 21.0 AND fbA.xLimitAlarm;

    // Grenzwert: letzter guter Wert
    stA.eLimitMode := PAMB.E_MbLimitMode.HOLD_LAST;
    fbA(rIn := 33.0, stCfg := stA);
    fbA(rIn := 999.9, stCfg := stA);
    axOk[9] := fbA.rOut = 33.0 AND fbA.xLimitAlarm;

    // Grenzwert: nur melden
    stA.eLimitMode := PAMB.E_MbLimitMode.ALARM_ONLY;
    fbA(rIn := 60.0, stCfg := stA);
    axOk[10] := fbA.rOut = 60.0 AND fbA.xLimitAlarm;

    // Softwarehand hat Vorrang
    stA.xManual := TRUE; stA.rManValue := 42.0;
    fbA(rIn := 60.0, stCfg := stA);
    axOk[11] := fbA.rOut = 42.0 AND fbA.xManualActive;

    // Binaer, Vorgabewerte: unveraendert
    fbB(xIn := TRUE, stCfg := stLeerB);
    axOk[12] := fbB.xOut AND NOT fbB.xManualActive;
    fbB(xIn := FALSE, stCfg := stLeerB);
    axOk[12] := axOk[12] AND NOT fbB.xOut;

    // Negation
    stB.xInvert := TRUE;
    fbB(xIn := FALSE, stCfg := stB);
    axOk[13] := fbB.xOut;

    // Softwarehand AUS und EIN
    stB.eManual := PAMB.E_MbManual.OFF;
    fbB(xIn := FALSE, stCfg := stB);
    axOk[14] := NOT fbB.xOut AND fbB.xManualActive;
    stB.xInvert := FALSE; stB.eManual := PAMB.E_MbManual.ON;
    fbB(xIn := FALSE, stCfg := stB);
    axOk[15] := fbB.xOut AND fbB.xManualActive;

    // Filter startet mit dem ersten gueltigen Wert, danach Sprung auf 100
    stF.xFilter := TRUE; stF.tFilter := T#1S;
    fbF(rIn := 10.0, stCfg := stF);
    axOk[16] := fbF.rOut = 10.0;
    stD.tOnDelay := T#500MS;
    xIn := TRUE;
    uiStep := 1;
1:
    // Einschaltverzoegerung 500 ms: nach 300 ms noch aus
    IF tonStep.ET >= T#300MS AND tonStep.ET < T#450MS THEN
        axOk[17] := NOT fbD.xOut;
    END_IF
    // nach 1 s: Verzoegerung abgelaufen, Filter bei 63 % des Sprungs (10 -> 100: etwa 66,9)
    IF tonStep.Q THEN
        axOk[18] := fbD.xOut;
        axOk[19] := fbF.rOut > 62.0 AND fbF.rOut < 71.0;
        xIn := FALSE;
        uiStep := 2;
    END_IF
2:
    // ohne Ausschaltverzoegerung sofort aus
    axOk[20] := NOT fbD.xOut;
    xAllOk := TRUE;
    FOR uiI := 1 TO 20 DO
        xAllOk := xAllOk AND axOk[uiI];
    END_FOR
    xDone := TRUE;
    uiStep := 3;
END_CASE

// Bausteine mit Zeitverhalten laufen in jedem Zyklus
tonStep(IN := uiStep = 1, PT := T#1S);
fbD(xIn := xIn, stCfg := stD);
IF uiStep = 1 THEN
    fbF(rIn := 100.0, stCfg := stF);
END_IF
END_PROGRAM
