// Aufbereitung eines Analogsignals. Vorgabewerte: Signal geht unveraendert durch.
TYPE ST_MbAnaCfg :
STRUCT
    // Zwei-Punkt-Kennlinie: rX1 wird zu rY1, rX2 wird zu rY2
    xTwoPoint      : BOOL;
    rX1            : REAL := 0.0;
    rX2            : REAL := 100.0;
    rY1            : REAL := 0.0;
    rY2            : REAL := 100.0;
    xTwoPointLimit : BOOL;                 // Ergebnis auf rY1..rY2 begrenzen
    // Offset, wird addiert
    rOffset        : REAL := 0.0;
    // Grenzwerte
    xLimit         : BOOL;
    rMin           : REAL := 0.0;
    rMax           : REAL := 100.0;
    eLimitMode     : E_MbLimitMode := E_MbLimitMode.CLAMP;
    rReplacement   : REAL := 0.0;          // Ersatzwert bei REPLACEMENT
    // Filter 1. Ordnung
    xFilter        : BOOL;
    tFilter        : TIME := T#10S;        // Zeitkonstante (63 % nach tFilter)
    // Softwarehand, hat Vorrang vor allem anderen
    xManual        : BOOL;
    rManValue      : REAL := 0.0;
END_STRUCT
END_TYPE
