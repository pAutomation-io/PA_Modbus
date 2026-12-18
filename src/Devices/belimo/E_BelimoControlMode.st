// Regelart Register 117 (VAV-Compact)
{attribute 'qualified_only'}
TYPE E_BelimoControlMode :
(
    POSITION := 0,   // Sollwert = Stellung
    FLOW     := 1    // Sollwert = Volumenstrom zwischen Vmin und Vmax
) INT;
END_TYPE
