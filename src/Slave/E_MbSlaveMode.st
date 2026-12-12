{attribute 'qualified_only'}
{attribute 'strict'}
TYPE E_MbSlaveMode :
(
    TO_MASTER   := 0,   // Steuerung liefert den Wert, Master liest ihn (jeder Bereich)
    FROM_MASTER := 1    // Master schreibt den Wert, Steuerung uebernimmt ihn (nur Coils / Holding Register)
);
END_TYPE
