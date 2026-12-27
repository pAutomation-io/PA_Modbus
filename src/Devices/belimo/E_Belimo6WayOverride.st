// Zwangssteuerung Register 2 fuer 6-Weg-EPIV EP..R-R6+BAC
{attribute 'qualified_only'}
TYPE E_Belimo6WayOverride :
(
    NONE      := 0,
    OPEN_SEQ1 := 1,   // Sequenz 1 voll offen
    OPEN_SEQ2 := 2,   // Sequenz 2 voll offen
    CLOSE     := 3,
    VMAX_SEQ1 := 4,   // Sequenz 1 auf Vmax
    VMAX_SEQ2 := 5    // Sequenz 2 auf Vmax
) INT;
END_TYPE
