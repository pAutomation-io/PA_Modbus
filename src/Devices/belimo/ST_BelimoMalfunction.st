// Stoer- und Serviceinformation Register 105 (Bitmaske)
TYPE ST_BelimoMalfunction :
STRUCT
    xTravelIncreased   : BOOL;   // Bit 1: Antrieb ausserhalb des adaptierten Bereichs bewegt
    xCannotMove        : BOOL;   // Bit 2: mechanische Ueberlast, z. B. blockiert
    xInternalActivity  : BOOL;   // Bit 8: Testlauf, Adaption usw.
    xGearDisengaged    : BOOL;   // Bit 9: Getriebeausrastung gedrueckt
    xBusWatchdog       : BOOL;   // Bit 10: Bus-Watchdog ausgeloest
END_STRUCT
END_TYPE
