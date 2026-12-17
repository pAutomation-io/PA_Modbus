// Vorgabe fuer eine Ein/Aus-Einstellung im Geraet (Coil).
// KEEP: Baustein schreibt nichts, die Einstellung im Geraet bleibt wie sie ist.
{attribute 'qualified_only'}
{attribute 'strict'}
TYPE E_SsSwitch :
(
    KEEP := 0,   // nicht schreiben (Default)
    OFF  := 1,   // Coil = 0 schreiben
    ON   := 2    // Coil = 1 schreiben
) INT;
END_TYPE
