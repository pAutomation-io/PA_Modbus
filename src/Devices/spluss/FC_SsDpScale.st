FUNCTION FC_SsDpScale : REAL
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_SplusS (Namespace PAMBS), benoetigt PA_Modbus (PAMB)
Baustein:		FC_SsDpScale
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Rohwert eines PREMASGARD-Differenzdruckkanals skalieren.
SI:       500 Pa -> 0,1 Pa je Digit,     7000 Pa -> 1 Pa je Digit       (Ergebnis in Pa)
imperial: 500 Pa -> 0,001 inWC je Digit, 7000 Pa -> 0,01 inWC je Digit  (Ergebnis in inWC)

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR_INPUT
    iRaw      : INT;
    eRange    : E_SsDpRange;
    xImperial : BOOL;
END_VAR
// Skalierung je Messbereich und Einheitensystem
IF eRange = E_SsDpRange.PA_500 THEN
    IF xImperial THEN
        FC_SsDpScale := INT_TO_REAL(iRaw) * 0.001;
    ELSE
        FC_SsDpScale := INT_TO_REAL(iRaw) * 0.1;
    END_IF
ELSE
    IF xImperial THEN
        FC_SsDpScale := INT_TO_REAL(iRaw) * 0.01;
    ELSE
        FC_SsDpScale := INT_TO_REAL(iRaw);
    END_IF
END_IF
END_FUNCTION
