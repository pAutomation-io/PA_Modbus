// Prozessdaten eines Belimo-Antriebs fuer eine anlagenspezifische GVL
TYPE ST_BelimoActuatorData :
STRUCT
    stStatus      : ST_BelimoStatus;
    rSetpoint     : REAL;                 // SOLL (Anwendung schreibt): 0..100 %
    eOverride     : E_BelimoOverride;     // SOLL Zwangssteuerung
    rRelPosition  : REAL;                 // Stellung 0..100 %
    rSensor1      : REAL;                 // Sensor 1 skaliert (mV, Ohm, 0/1 oder Grad)
    stMalfunction : ST_BelimoMalfunction;
END_STRUCT
END_TYPE
