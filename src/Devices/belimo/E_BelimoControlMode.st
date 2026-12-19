// Regelart Register 117 (VAV-Compact, EPIV, Energy Valve)
{attribute 'qualified_only'}
TYPE E_BelimoControlMode :
(
    POSITION := 0,   // Sollwert = Stellung
    FLOW     := 1,   // Sollwert = Volumenstrom zwischen Vmin und Vmax
    POWER    := 2,   // nur Energy Valve: Sollwert = Leistung
    DIFF_PRESSURE := 3   // nur Energy Valve mit Differenzdrucksensor
) INT;
END_TYPE
