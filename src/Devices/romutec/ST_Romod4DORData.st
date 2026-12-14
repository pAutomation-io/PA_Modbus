// Prozessdaten romod 4DO-R
TYPE ST_Romod4DORData :
STRUCT
    stStatus        : ST_RomodStatus;
    axDO            : ARRAY[1..4] OF BOOL;   // SOLL (Anwendung schreibt)
    axSetAuto       : ARRAY[1..4] OF BOOL;   // SOLL: Flanke setzt Kanal auf Automatik
    axDOState       : ARRAY[1..4] OF BOOL;   // Istzustand (Bus oder Hand)
    axAuto          : ARRAY[1..4] OF BOOL;   // Kanal in Automatik
    axManualValue   : ARRAY[1..4] OF BOOL;   // Wert im Handbetrieb
    axButtonPressed : ARRAY[1..4] OF BOOL;   // Taster momentan gedrueckt
    xManualActive   : BOOL;
END_STRUCT
END_TYPE
