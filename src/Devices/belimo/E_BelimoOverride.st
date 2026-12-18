// Zwangssteuerung Register 2 (Belimo Modbus-Schnittstellenbeschreibung)
{attribute 'qualified_only'}
TYPE E_BelimoOverride :
(
    NONE       := 0,   // keine Zwangssteuerung, Sollwert Register 1 gilt
    OPEN       := 1,
    CLOSE      := 2,
    MIN        := 3,
    MID        := 4,
    MAX        := 5,
    FAST_OPEN  := 6,   // nur fuer zeitkritische Faelle (Frostschutz), erhoehte Belastung
    FAST_CLOSE := 7
) INT;
END_TYPE
