// Prozessdaten Raumbediengeraet fuer eine anlagenspezifische GVL
TYPE ST_BelimoRoomUnitData :
STRUCT
    stStatus        : ST_BelimoStatus;
    rRoomTemp       : REAL;                // Grad C
    rHumidity       : REAL;                // % r. F.
    uiCo2           : UINT;                // ppm
    rDewPoint       : REAL;                // Grad C
    uiAirQuality    : UINT;                // 0 aus, 1 gut, 2 maessig, 3 schlecht
    xDigitalInput   : BOOL;                // Kontakt geschlossen
    rSetpointActual : REAL;                // Raumsollwert im Geraet (inkl. Verstellung am Geraet)
    rVentActual     : REAL;                // Lueftungsstufe im Geraet in %
    eOpModeActual   : E_BelimoRoomOpMode;  // Betriebsart im Geraet
END_STRUCT
END_TYPE
