// Befehl Register 3 fuer 2-Weg-EPIV Firmware 4.x und Energy Valve. Das Geraet setzt das Register
// nach Ausfuehrung selbst auf NONE zurueck.
{attribute 'qualified_only'}
TYPE E_BelimoValveCommand :
(
    NONE := 0,
    SYNC := 2    // Synchronisation
) INT;
END_TYPE
