// Prozessdaten romod 8DO / 8DO-R
TYPE ST_Romod8DOData :
STRUCT
    stStatus      : ST_RomodStatus;
    axDO          : ARRAY[1..8] OF BOOL;   // SOLL (Anwendung schreibt)
    axDOState     : ARRAY[1..8] OF BOOL;   // Istzustand (Bus oder Handschalter)
    axSwitchAuto  : ARRAY[1..8] OF BOOL;   // Schalter auf AUTO
    axSwitchManOn : ARRAY[1..8] OF BOOL;   // Schalter auf Hand EIN
    xManualActive : BOOL;
END_STRUCT
END_TYPE
