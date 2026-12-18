// Aktion bei Busausfall Register 109 fuer 2-Weg-EPIV Firmware 4.x und Energy Valve
// (wirkt nach Ablauf des Bus-Watchdogs Register 110)
{attribute 'qualified_only'}
TYPE E_BelimoValveBusFail :
(
    NONE     := 0,   // letzter Sollwert bleibt
    OPEN     := 1,
    CLOSE    := 2,
    MAX_FLOW := 3,
    MIN_FLOW := 4,
    STOP     := 6    // nur EPIV Firmware 4.x
) INT;
END_TYPE
