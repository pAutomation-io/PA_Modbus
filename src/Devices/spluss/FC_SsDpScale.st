// Rohwert eines PREMASGARD-Differenzdruckkanals skalieren.
// SI:       500 Pa -> 0,1 Pa je Digit,     7000 Pa -> 1 Pa je Digit       (Ergebnis in Pa)
// imperial: 500 Pa -> 0,001 inWC je Digit, 7000 Pa -> 0,01 inWC je Digit  (Ergebnis in inWC)
FUNCTION FC_SsDpScale : REAL
VAR_INPUT
    iRaw      : INT;
    eRange    : E_SsDpRange;
    xImperial : BOOL;
END_VAR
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
