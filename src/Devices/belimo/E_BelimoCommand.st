// Befehl Register 3. Das Geraet setzt das Register nach Ausfuehrung selbst auf NONE zurueck.
{attribute 'qualified_only'}
TYPE E_BelimoCommand :
(
    NONE     := 0,
    ADAPTION := 1,   // nicht bei PR..-Antrieben
    TEST     := 2,
    SYNC     := 3,
    RESET    := 4    // setzt Stoer- und Serviceinformation (Register 105) zurueck
) INT;
END_TYPE
