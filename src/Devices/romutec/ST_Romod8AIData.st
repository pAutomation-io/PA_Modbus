// Prozessdaten romod 8AI
TYPE ST_Romod8AIData :
STRUCT
    stStatus : ST_RomodStatus;
    arValue  : ARRAY[1..8] OF REAL;              // skaliert: V, Ohm oder Grad C
    aiRaw    : ARRAY[1..8] OF INT;               // Rohwert
    aeSensor : ARRAY[1..8] OF E_RomodAiSensor;   // im Modul eingestellter Fuehlertyp
END_STRUCT
END_TYPE
