// Prozessdaten romod 4DI2DO-R-3P
TYPE ST_Romod4DI2DOR3PData :
STRUCT
    stStatus     : ST_RomodStatus;
    auiTarget    : ARRAY[1..2] OF UINT;    // SOLL: Zielposition 0..100 %
    axMove       : ARRAY[1..2] OF BOOL;    // SOLL: Flanke sendet Zielposition
    axInitClose  : ARRAY[1..2] OF BOOL;    // SOLL: Flanke Initialfahrt 0 %
    axInitOpen   : ARRAY[1..2] OF BOOL;    // SOLL: Flanke Initialfahrt 100 %
    axDI         : ARRAY[1..4] OF BOOL;
    axDOState    : ARRAY[1..4] OF BOOL;    // DO1 J1 zu, DO2 J1 auf, DO3 J2 zu, DO4 J2 auf
    wSwitch      : WORD;                   // Low-Byte AUTO/ZU, High-Byte HAND/AUF
    auiPosition  : ARRAY[1..2] OF UINT;    // Istposition %
    awStatus     : ARRAY[1..2] OF WORD;
    auiOperation : ARRAY[1..2] OF UINT;    // 0 Pause, 1 Oeffnen, 2 Schliessen
END_STRUCT
END_TYPE
