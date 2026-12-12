// Prozessdaten romod 16DI
TYPE ST_Romod16DIData :
STRUCT
    stStatus    : ST_RomodStatus;
    axDI        : ARRAY[1..16] OF BOOL;
    wDI         : WORD;
    audiCounter : ARRAY[1..16] OF UDINT;   // nur bei xReadCounters
END_STRUCT
END_TYPE
