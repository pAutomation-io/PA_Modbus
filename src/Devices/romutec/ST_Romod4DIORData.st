// Prozessdaten romod 4DIO-R
TYPE ST_Romod4DIORData :
STRUCT
    stStatus      : ST_RomodStatus;
    axDO          : ARRAY[1..4] OF BOOL;   // SOLL (Anwendung schreibt)
    axDI          : ARRAY[1..4] OF BOOL;
    axDOState     : ARRAY[1..4] OF BOOL;   // Istzustand (Bus, Handschalter oder DI-Kopplung)
    axSwitchAuto  : ARRAY[1..4] OF BOOL;   // Schalter auf AUTO
    axSwitchManOn : ARRAY[1..4] OF BOOL;   // Schalter auf Hand EIN
    xManualActive : BOOL;
    audiCounter   : ARRAY[1..4] OF UDINT;  // nur bei xReadCounters
END_STRUCT
END_TYPE
