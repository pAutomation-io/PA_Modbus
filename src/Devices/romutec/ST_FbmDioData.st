// Prozessdaten FBM-4DI2DO-R, 4DI4DO-RS und 2DI1DO-R (fuer GVL und Visualisierung)
TYPE ST_FbmDioData :
STRUCT
    stStatus      : ST_RomodStatus;
    axDI          : ARRAY[1..4] OF BOOL;
    axDOState     : ARRAY[1..4] OF BOOL;     // Istzustand der Relais
    axAuto        : ARRAY[1..2] OF BOOL;     // Kanal auf Automatik
    axManualOn    : ARRAY[1..2] OF BOOL;     // Kanal von Hand eingeschaltet
    xManualActive : BOOL;                    // mindestens ein Kanal auf Hand
    audiCounter   : ARRAY[1..4] OF UDINT;
    astBsk        : ARRAY[1..2] OF ST_FbmBskData;
END_STRUCT
END_TYPE
