// Prozessdaten FBM-8DI und FBM-4DI (fuer GVL und Visualisierung)
TYPE ST_Fbm8DIData :
STRUCT
    stStatus    : ST_RomodStatus;
    axDI        : ARRAY[1..8] OF BOOL;
    audiCounter : ARRAY[1..8] OF UDINT;
END_STRUCT
END_TYPE
