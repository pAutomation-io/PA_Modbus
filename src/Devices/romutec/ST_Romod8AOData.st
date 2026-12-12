// Prozessdaten romod 8AO
TYPE ST_Romod8AOData :
STRUCT
    stStatus      : ST_RomodStatus;
    aiSetpoint    : ARRAY[1..8] OF INT;    // SOLL (Anwendung schreibt): 0..1000 = 0..10 V
    aiActual      : ARRAY[1..8] OF INT;    // Istwert 0..1000
    aiPoti        : ARRAY[1..8] OF INT;    // Potistellung 0..1000
    axSwitchAuto  : ARRAY[1..8] OF BOOL;   // Schalter auf AUTO
    xManualActive : BOOL;                  // mindestens ein Schalter nicht auf AUTO
END_STRUCT
END_TYPE
