PROGRAM PRG_Simulation
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Baustein:		PRG_Simulation
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Bildet die Anlage hinter den Modbus-Registern nach: Klappen, Ventilator, Heizventil, Pumpe und Zulufttemperatur.
Liest die Befehle aus den Registern der nachgebildeten Geraete und schreibt die Rueckmeldungen hinein.
Bedient wird ueber GVL_Sim. Mit GVL_Param.xSimulation = FALSE ohne Wirkung, an der Anlage kann der Baustein entfallen.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			27.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR
    xInit          : BOOL;
    tJetzt         : TIME;
    tLetzter       : TIME;
    rDt            : REAL;                           // Zeit seit dem letzten Aufruf in s
    arKlappe       : ARRAY[1..2] OF REAL;            // Stellung 0 = zu, 100 = auf
    tonVentilator  : TON;                            // Hochlauf bis zur Rueckmeldung
    rVentil        : REAL;                           // Stellung in %
    xPumpe         : BOOL;
    rZuluft        : REAL := 20.0;                   // Grad C
    rZiel          : REAL;
    wRelais        : WORD;
    wDI            : WORD;
    wSteuer        : WORD;
    wStatus        : WORD;
    i              : UINT;
END_VAR
VAR CONSTANT
    KLAPPENZEIT    : REAL := 5.0;                    // Laufzeit einer Klappe in s
    VENTILZEIT     : REAL := 5.0;                    // Laufzeit des Ventils in s
    TRAEGHEIT      : REAL := 10.0;                   // Zeitkonstante der Zulufttemperatur in s
    HEIZLEISTUNG   : REAL := 45.0;                   // Erwaermung bei ganz offenem Ventil in K
END_VAR

IF NOT GVL_Param.xSimulation THEN
    RETURN;
END_IF

// Einmal beim Start: Geraetekennungen und feste Werte. Adresse = Adresse im Telegramm
IF NOT xInit THEN
    PRG_Kommunikation.fbSimTcp.SetHolding(uiUnit := GVL_Param.UNIT_BSK, uiAdresse := 10, wWert := 25504);     // Modultyp
    PRG_Kommunikation.fbSimTcp.SetHolding(uiUnit := GVL_Param.UNIT_BSK, uiAdresse := 5504, wWert := 16#0003); // beide Taster auf Automatik
    PRG_Kommunikation.fbSimRtu.SetHolding(uiUnit := GVL_Param.UNIT_IO, uiAdresse := 10, wWert := 5504);       // Modultyp
    PRG_Kommunikation.fbSimRtu.SetHolding(uiUnit := GVL_Param.UNIT_IO, uiAdresse := 153, wWert := 16#000F);   // alle Schalter auf AUTO
    PRG_Kommunikation.fbSimRtu.SetHolding(uiUnit := GVL_Param.UNIT_AI, uiAdresse := 10, wWert := 5308);       // Modultyp
    PRG_Kommunikation.fbSimRtu.SetHolding(uiUnit := GVL_Param.UNIT_VENTIL, uiAdresse := 3, wWert := 1);       // Luft-/Wasserantrieb
    PRG_Kommunikation.fbSimRtu.SetHolding(uiUnit := GVL_Param.UNIT_VENTIL, uiAdresse := 103, wWert := 302);   // Firmware 3.02
    PRG_Kommunikation.fbSimRtu.SetHolding(uiUnit := GVL_Param.UNIT_PUMPE, uiAdresse := 29, wWert := 1);       // MAGNA3: Familie 1
    PRG_Kommunikation.fbSimRtu.SetHolding(uiUnit := GVL_Param.UNIT_PUMPE, uiAdresse := 30, wWert := 10);      // MAGNA3: Typ 10
    PRG_Kommunikation.fbSimRtu.SetHolding(uiUnit := GVL_Param.UNIT_PUMPE, uiAdresse := 321, wWert := 33315);  // Medium 60 Grad C in 0,01 K
    tLetzter := TIME();
    xInit := TRUE;
END_IF

// Zeit seit dem letzten Aufruf
tJetzt := TIME();
rDt := MIN(TIME_TO_REAL(tJetzt - tLetzter) / 1000.0, 1.0);
tLetzter := tJetzt;

// Brandschutzklappen: Relais auf = Klappe faehrt auf, sonst schliesst die Feder
wRelais := PRG_Kommunikation.fbSimTcp.GetHolding(uiUnit := GVL_Param.UNIT_BSK, uiAdresse := 121);
wDI := 0;
FOR i := 1 TO 2 DO
    IF (wRelais AND SHL(WORD#1, i - 1)) <> 0 AND NOT (i = 1 AND GVL_Sim.xKlappeFaellt) THEN
        arKlappe[i] := MIN(arKlappe[i] + 100.0 * rDt / KLAPPENZEIT, 100.0);
    ELSE
        arKlappe[i] := MAX(arKlappe[i] - 100.0 * rDt / KLAPPENZEIT, 0.0);
    END_IF
    // Endlagen: DI1/DI3 = ZU, DI2/DI4 = AUF
    IF arKlappe[i] <= 0.0 THEN
        wDI := wDI OR SHL(WORD#1, 2 * i - 2);
    ELSIF arKlappe[i] >= 100.0 THEN
        wDI := wDI OR SHL(WORD#1, 2 * i - 1);
    END_IF
END_FOR
PRG_Kommunikation.fbSimTcp.SetHolding(uiUnit := GVL_Param.UNIT_BSK, uiAdresse := 5505, wWert := wRelais);
PRG_Kommunikation.fbSimTcp.SetHolding(uiUnit := GVL_Param.UNIT_BSK, uiAdresse := 5506, wWert := wDI);

// Ventilator an DO1: Rueckmeldung nach 2 s an DI1. Filterwaechter ist ein Oeffner an DI2
wRelais := PRG_Kommunikation.fbSimRtu.GetHolding(uiUnit := GVL_Param.UNIT_IO, uiAdresse := 121);
tonVentilator(IN := (wRelais AND 16#0001) <> 0 AND NOT GVL_Sim.xVentilatorDefekt, PT := T#2S);
wDI := 0;
wDI.0 := tonVentilator.Q;
wDI.1 := NOT GVL_Sim.xFilterVoll;
PRG_Kommunikation.fbSimRtu.SetHolding(uiUnit := GVL_Param.UNIT_IO, uiAdresse := 111, wWert := wRelais);
PRG_Kommunikation.fbSimRtu.SetHolding(uiUnit := GVL_Param.UNIT_IO, uiAdresse := 101, wWert := wDI);

// Aussenfuehler: -50..150 Grad C = 0..10000 mV
PRG_Kommunikation.fbSimRtu.SetHolding(
    uiUnit    := GVL_Param.UNIT_AI,
    uiAdresse := 501,
    wWert     := REAL_TO_WORD(LIMIT(0.0, (GVL_Sim.rAussen + 50.0) * 50.0, 10000.0)));

// Heizventil folgt dem Sollwert, 0..10000 = 0..100 %
rZiel := WORD_TO_REAL(PRG_Kommunikation.fbSimRtu.GetHolding(uiUnit := GVL_Param.UNIT_VENTIL, uiAdresse := 0)) / 100.0;
rVentil := LIMIT(rVentil - 100.0 * rDt / VENTILZEIT, rZiel, rVentil + 100.0 * rDt / VENTILZEIT);
PRG_Kommunikation.fbSimRtu.SetHolding(uiUnit := GVL_Param.UNIT_VENTIL, uiAdresse := 4, wWert := REAL_TO_WORD(rVentil * 100.0));

// Pumpe laeuft mit Busfuehrung (Bit 0) und Einschaltbefehl (Bit 1)
wSteuer := PRG_Kommunikation.fbSimRtu.GetHolding(uiUnit := GVL_Param.UNIT_PUMPE, uiAdresse := 100);
xPumpe := wSteuer.0 AND wSteuer.1;
wStatus := 0;
wStatus.6 := xPumpe;             // dreht
wStatus.8 := wSteuer.0;          // wird ueber den Bus gefuehrt
wStatus.9 := xPumpe;             // eingeschaltet
PRG_Kommunikation.fbSimRtu.SetHolding(uiUnit := GVL_Param.UNIT_PUMPE, uiAdresse := 200, wWert := wStatus);
PRG_Kommunikation.fbSimRtu.SetHolding(uiUnit := GVL_Param.UNIT_PUMPE, uiAdresse := 312, wWert := SEL(xPumpe, WORD#0, WORD#85));    // W
PRG_Kommunikation.fbSimRtu.SetHolding(uiUnit := GVL_Param.UNIT_PUMPE, uiAdresse := 303, wWert := SEL(xPumpe, WORD#0, WORD#2400));  // 1/min

// Zulufttemperatur: mit Ventilator Aussenluft plus Heizregister, ohne Ventilator langsam auf 20 Grad C
IF tonVentilator.Q THEN
    rZiel := GVL_Sim.rAussen;
    IF xPumpe THEN
        rZiel := rZiel + HEIZLEISTUNG * rVentil / 100.0;
    END_IF
ELSE
    rZiel := 20.0;
END_IF
rZuluft := rZuluft + (rZiel - rZuluft) * rDt / (TRAEGHEIT + rDt);
FOR i := 0 TO 2 DO
    PRG_Kommunikation.fbSimRtu.SetInput(uiUnit := GVL_Param.UNIT_ZULUFT, uiAdresse := i, wWert := INT_TO_WORD(REAL_TO_INT(rZuluft * 10.0)));
END_FOR
END_PROGRAM
