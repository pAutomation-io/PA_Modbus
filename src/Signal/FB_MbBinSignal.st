FUNCTION_BLOCK FB_MbBinSignal
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus (Namespace PAMB)
Baustein:		FB_MbBinSignal
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Bereitet ein Binaersignal auf, fuer Eingaenge und Ausgaenge gleichermassen.
Reihenfolge: Negation, Ein-/Ausschaltverzoegerung, Softwarehand.
Mit den Vorgabewerten von ST_MbBinCfg geht das Signal unveraendert durch.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			27.12.2026		Jens Pasch (pAutomation.io)						Erstellung (Stand PA_Modbus 1.1.0.0)

####################################################################################################################*)
VAR_INPUT
    xIn   : BOOL;                  // Rohsignal
    stCfg : ST_MbBinCfg;           // Einstellungen
END_VAR
VAR_OUTPUT
    xOut          : BOOL;          // aufbereitetes Signal
    xManualActive : BOOL;          // Softwarehand aktiv
END_VAR
VAR
    xVal     : BOOL;               // Signal nach der Negation
    xDelayed : BOOL;               // Signal nach der Verzoegerung
    tNow     : TIME;
    tChange  : TIME;               // Zeitpunkt, seit dem xVal von xDelayed abweicht
    xPending : BOOL;               // Wechsel steht an, Verzoegerung laeuft
    tDelay   : TIME;               // wirksame Verzoegerung fuer den anstehenden Wechsel
END_VAR
// Negation
xVal := xIn XOR stCfg.xInvert;

// Verzoegerung: der Wechsel wird erst uebernommen, wenn er lange genug ansteht (0 = sofort)
tNow := TIME();
IF xVal = xDelayed THEN
    xPending := FALSE;
ELSE
    IF NOT xPending THEN
        xPending := TRUE;
        tChange  := tNow;
    END_IF
    tDelay := SEL(xVal, stCfg.tOffDelay, stCfg.tOnDelay);
    IF tNow - tChange >= tDelay THEN
        xDelayed := xVal;
        xPending := FALSE;
    END_IF
END_IF

// Softwarehand hat Vorrang
xManualActive := stCfg.eManual <> E_MbManual.AUTO;
IF xManualActive THEN
    xOut := stCfg.eManual = E_MbManual.ON;
ELSE
    xOut := xDelayed;
END_IF
END_FUNCTION_BLOCK
