FUNCTION_BLOCK FB_MbAnaSignal
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus (Namespace PAMB)
Baustein:		FB_MbAnaSignal
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Bereitet ein Analogsignal auf, fuer Messwerte und Sollwerte gleichermassen.
Reihenfolge: Zwei-Punkt-Kennlinie, Offset, Grenzwert, Filter, Softwarehand.
Mit den Vorgabewerten von ST_MbAnaCfg geht das Signal unveraendert durch.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			27.12.2026		Jens Pasch (pAutomation.io)						Erstellung (Stand PA_Modbus 1.1.0.0)

####################################################################################################################*)
VAR_INPUT
    rIn    : REAL;                 // Rohsignal
    xValid : BOOL := TRUE;         // Rohsignal gueltig (Geraet online); FALSE: kein Grenzwertalarm
    stCfg  : ST_MbAnaCfg;          // Einstellungen
END_VAR
VAR_OUTPUT
    rOut          : REAL;          // aufbereitetes Signal
    xLimitAlarm   : BOOL;          // Grenzwert verletzt
    xManualActive : BOOL;          // Softwarehand aktiv
END_VAR
VAR
    rVal        : REAL;            // Zwischenwert der Kette
    rRaw        : REAL;            // Zwischenwert vor dem Grenzwert
    rLastGood   : REAL;            // letzter Wert innerhalb der Grenzen
    xGoodKnown  : BOOL;            // rLastGood gueltig
    rFiltered   : REAL;            // Filterzustand
    xFilterInit : BOOL;            // Filter mit gueltigem Wert vorbelegt
    tNow        : TIME;
    tLast       : TIME;            // Zeitpunkt des letzten Aufrufs
    rDt         : REAL;            // Zeit seit dem letzten Aufruf [ms]
END_VAR
// Zeit seit dem letzten Aufruf bestimmen
tNow  := TIME();
rDt   := TIME_TO_REAL(tNow - tLast);
tLast := tNow;

// Zwei-Punkt-Kennlinie (bei rX1 = rX2 nicht definiert, dann ohne Wirkung)
rVal := rIn;
IF stCfg.xTwoPoint AND stCfg.rX1 <> stCfg.rX2 THEN
    rVal := stCfg.rY1 + (rIn - stCfg.rX1) * (stCfg.rY2 - stCfg.rY1) / (stCfg.rX2 - stCfg.rX1);
    IF stCfg.xTwoPointLimit THEN
        rVal := LIMIT(MIN(stCfg.rY1, stCfg.rY2), rVal, MAX(stCfg.rY1, stCfg.rY2));
    END_IF
END_IF

// Offset nur rechnen, wenn eingestellt (Rohwert bleibt sonst bitgenau)
IF stCfg.rOffset <> 0.0 THEN
    rVal := rVal + stCfg.rOffset;
END_IF

// Grenzwerte pruefen und je nach Einstellung eingreifen
xLimitAlarm := FALSE;
IF stCfg.xLimit THEN
    rRaw := rVal;
    IF rRaw < stCfg.rMin OR rRaw > stCfg.rMax THEN
        xLimitAlarm := xValid;
        CASE stCfg.eLimitMode OF
        E_MbLimitMode.CLAMP:
            rVal := LIMIT(stCfg.rMin, rRaw, stCfg.rMax);
        E_MbLimitMode.REPLACEMENT:
            rVal := stCfg.rReplacement;
        E_MbLimitMode.HOLD_LAST:
            IF xGoodKnown THEN
                rVal := rLastGood;
            ELSE
                rVal := LIMIT(stCfg.rMin, rRaw, stCfg.rMax);
            END_IF
        END_CASE
    ELSIF xValid THEN
        rLastGood  := rRaw;
        xGoodKnown := TRUE;
    END_IF
ELSE
    xGoodKnown := FALSE;
END_IF

// Filter 1. Ordnung, startet mit dem ersten gueltigen Wert
IF stCfg.xFilter AND stCfg.tFilter > T#0S THEN
    IF xFilterInit THEN
        rFiltered := rFiltered + (rVal - rFiltered) * rDt / (TIME_TO_REAL(stCfg.tFilter) + rDt);
    ELSE
        rFiltered   := rVal;
        xFilterInit := xValid;
    END_IF
    rVal := rFiltered;
ELSE
    xFilterInit := FALSE;
END_IF

// Softwarehand hat Vorrang, der Filter laeuft im Hintergrund weiter
xManualActive := stCfg.xManual;
IF xManualActive THEN
    rVal := stCfg.rManValue;
END_IF
rOut := rVal;
END_FUNCTION_BLOCK
