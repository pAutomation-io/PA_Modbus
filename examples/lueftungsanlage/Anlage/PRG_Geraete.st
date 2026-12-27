PROGRAM PRG_Geraete
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Baustein:		PRG_Geraete
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Alle Modbus-Geraete der Anlage. Jedes Geraet ist ein Baustein und haengt ueber itfMaster an seinem Kopf.
Bibliotheken: PA_Modbus_Romutec (PAMBR) fuer die Module, PA_Modbus_Devices (PAMBD) fuer Fuehler, Ventil und Pumpe.
Die Signalaufbereitung (Kennlinie, Offset, Grenzwert, Filter, Negation) wird einmal beim Start eingestellt.
Einstellungen in den Geraeten (stConfig) schreibt erst GVL_Anlage.xKonfigSchreiben.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			27.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR_OUTPUT
    fbBsk     : PAMBR.FB_Fbm4DI2DOR;      // zwei Brandschutzklappen, DI1/DI3 = ZU, DI2/DI4 = AUF, DO1/DO2 = Antrieb
    fbIO      : PAMBR.FB_Romod4DIOR;      // DO1 Ventilator, DI1 Rueckmeldung, DI2 Filterwaechter (Oeffner)
    fbAI      : PAMBR.FB_Romod8AI;        // AI1 Aussenfuehler 0..10 V
    fbZuluft  : PAMBD.FB_SsThermasgard;   // Zulufttemperatur
    fbVentil  : PAMBD.FB_BelimoActuator;  // Heizventil
    fbPumpe   : PAMBD.FB_GrundfosMagna3;  // Heizungspumpe
END_VAR
VAR
    xInit     : BOOL;
    xKonfig   : BOOL;                     // einen Zyklus TRUE: Einstellungen schreiben
END_VAR

// Einmal beim Start: Signalaufbereitung und Geraeteeinstellungen vorgeben
IF NOT xInit THEN
    // Aussenfuehler: 0..10 V = -50..150 Grad C, Abgleich, geglaettet, ausserhalb -40..60 Grad C gilt 5 Grad C
    fbAI.astAi[1].xTwoPoint    := TRUE;
    fbAI.astAi[1].rX1          := 0.0;
    fbAI.astAi[1].rX2          := 10.0;
    fbAI.astAi[1].rY1          := -50.0;
    fbAI.astAi[1].rY2          := 150.0;
    fbAI.astAi[1].rOffset      := -0.3;
    fbAI.astAi[1].xLimit       := TRUE;
    fbAI.astAi[1].rMin         := -40.0;
    fbAI.astAi[1].rMax         := 60.0;
    fbAI.astAi[1].eLimitMode   := PAMB.E_MbLimitMode.REPLACEMENT;
    fbAI.astAi[1].rReplacement := 5.0;
    fbAI.astAi[1].xFilter      := TRUE;
    fbAI.astAi[1].tFilter      := T#5S;

    // Filterwaechter ist ein Oeffner: negieren, Meldung erst nach 5 s
    fbIO.astDi[2].xInvert      := TRUE;
    fbIO.astDi[2].tOnDelay     := T#5S;

    // Ventil auf 0..100 % begrenzen
    fbVentil.stSigSetpoint.xLimit := TRUE;
    fbVentil.stSigSetpoint.rMin   := 0.0;
    fbVentil.stSigSetpoint.rMax   := 100.0;

    // Klappenmodul: beide Klappen ueberwachen (Zeiten in s), ohne Bus nach 60 s beide Relais aus = Klappen zu
    fbBsk.stConfig.wBskMonitor    := 16#0003;
    fbBsk.stConfig.auiMaxOpen[1]  := 150;
    fbBsk.stConfig.auiMaxOpen[2]  := 150;
    fbBsk.stConfig.auiMaxClose[1] := 30;
    fbBsk.stConfig.auiMaxClose[2] := 30;
    fbBsk.stConfig.wSafeMask      := 16#0003;
    fbBsk.stConfig.wSafeState     := 16#0000;

    // E/A-Modul: ohne Bus nach 60 s Ventilator aus
    fbIO.stConfig.wSafeMask       := 16#0001;
    fbIO.stConfig.wSafeState      := 16#0000;

    // Ventil: ohne Bus nach 120 s schliessen
    fbVentil.stConfig.uiWatchdog  := 120;
    fbVentil.stConfig.eBusFailPos := PAMBD.E_BelimoBusFailPos.FAST_CLOSE;
    xInit := TRUE;
END_IF

// Einstellungen schreiben, sobald kein Geraet mehr mit Lesen oder Schreiben beschaeftigt ist
xKonfig := GVL_Anlage.xKonfigSchreiben
    AND NOT (fbBsk.xConfigBusy OR fbIO.xConfigBusy OR fbAI.xConfigBusy OR fbVentil.xConfigBusy);
IF xKonfig THEN
    GVL_Anlage.xKonfigSchreiben := FALSE;
END_IF

// Brandschutzklappen am TCP-Kopf
fbBsk.axDO[1] := GVL_Anlage.xKlappenAuf;
fbBsk.axDO[2] := GVL_Anlage.xKlappenAuf;
fbBsk(
    itfMaster    := PRG_Kommunikation.itfTcp,
    byUnitId     := GVL_Param.UNIT_BSK,
    tInterval    := T#500MS,
    xClearFaults := GVL_Anlage.xQuittieren,
    xWriteConfig := xKonfig);

// Digitale Ein- und Ausgaenge am RTU-Kopf
fbIO.axDO[1] := GVL_Anlage.xVentilatorEin;
fbIO(
    itfMaster    := PRG_Kommunikation.itfRtu,
    byUnitId     := GVL_Param.UNIT_IO,
    tInterval    := T#500MS,
    xWriteConfig := xKonfig);

// Analogeingaenge
fbAI(
    itfMaster    := PRG_Kommunikation.itfRtu,
    byUnitId     := GVL_Param.UNIT_AI,
    tInterval    := T#1S,
    xWriteConfig := xKonfig);

// Zuluftfuehler
fbZuluft(
    itfMaster    := PRG_Kommunikation.itfRtu,
    byUnitId     := GVL_Param.UNIT_ZULUFT,
    tInterval    := T#1S);

// Heizventil, Sollwert alle 30 s neu fuer die Busueberwachung im Antrieb
fbVentil(
    itfMaster    := PRG_Kommunikation.itfRtu,
    byUnitId     := GVL_Param.UNIT_VENTIL,
    tInterval    := T#1S,
    rSetpoint    := GVL_Anlage.rVentilSoll,
    tRefresh     := T#30S,
    xWriteConfig := xKonfig);

// Heizungspumpe, Proportionaldruck
fbPumpe(
    itfMaster    := PRG_Kommunikation.itfRtu,
    byUnitId     := GVL_Param.UNIT_PUMPE,
    tInterval    := T#1S,
    xRemote      := TRUE,
    xOn          := GVL_Anlage.xPumpeEin,
    eControlMode := PAMBD.E_GfControlMode.PROP_PRESSURE,
    rSetpoint    := 50.0,
    xResetAlarm  := GVL_Anlage.xQuittieren);
END_PROGRAM
