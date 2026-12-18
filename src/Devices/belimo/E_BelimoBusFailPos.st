// Stellung bei Busausfall Register 109 (wirkt nur mit Watchdog Register 110 > 0)
{attribute 'qualified_only'}
TYPE E_BelimoBusFailPos :
(
    NONE       := 0,   // letzter Sollwert bleibt
    FAST_CLOSE := 1,
    FAST_OPEN  := 2,
    MID_POS    := 3    // parametrierte Mittelstellung
) INT;
END_TYPE
