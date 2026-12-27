// Zustand, Fehler und Laufzeiten einer Brandschutzklappe am FBM-Modul.
// Fehler und Laufzeiten liefert das Modul nur, wenn die Klappe in stConfig.wBskMonitor eingeschaltet ist.
TYPE ST_FbmBskData :
STRUCT
    eState          : E_FbmBskState;
    xClosed         : BOOL;     // Endlage ZU (BSK 1: DI1, BSK 2: DI3)
    xOpened         : BOOL;     // Endlage AUF (BSK 1: DI2, BSK 2: DI4)
    xFallen         : BOOL;     // war offen und ist trotz eingeschaltetem Relais zu
    xFault          : BOOL;     // Modul meldet mindestens einen Fehler (gespeichert, loeschen mit xClearFaults)
    xFaultSwitches  : BOOL;     // beide Endlagen gleichzeitig gemeldet
    xFaultOpenTime  : BOOL;     // maximale Laufzeit AUF ueberschritten
    xFaultCloseTime : BOOL;     // maximale Laufzeit ZU ueberschritten
    xFaultOpenDead  : BOOL;     // maximale Totzeit Richtung AUF ueberschritten
    xFaultCloseDead : BOOL;     // maximale Totzeit Richtung ZU ueberschritten
    rOpenTime       : REAL;     // aktuelle/letzte Laufzeit AUF in s
    rCloseTime      : REAL;     // aktuelle/letzte Laufzeit ZU in s
    rOpenDead       : REAL;     // aktuelle/letzte Totzeit Richtung AUF in s
    rCloseDead      : REAL;     // aktuelle/letzte Totzeit Richtung ZU in s
END_STRUCT
END_TYPE
