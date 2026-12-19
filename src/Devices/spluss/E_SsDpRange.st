// Messbereich eines PREMASGARD-Differenzdruckkanals (bestimmt die Skalierung des Rohwerts).
// 500 Pa:  Rohwert 0,1 Pa  (imperial 0,001 inWC)
// 7000 Pa: Rohwert 1 Pa    (imperial 0,01 inWC)
{attribute 'qualified_only'}
{attribute 'strict'}
TYPE E_SsDpRange :
(
    PA_500  := 0,   // z. B. 7148, 8148, 2328, 7245
    PA_7000 := 1    // z. B. 7147, 8147, 2327, 7247
) INT;
END_TYPE
