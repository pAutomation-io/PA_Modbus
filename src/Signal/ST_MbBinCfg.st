// Aufbereitung eines Binaersignals. Vorgabewerte: Signal geht unveraendert durch.
TYPE ST_MbBinCfg :
STRUCT
    xInvert   : BOOL;                              // Signal negieren
    tOnDelay  : TIME := T#0S;                      // Einschaltverzoegerung (nach der Negation)
    tOffDelay : TIME := T#0S;                      // Ausschaltverzoegerung (nach der Negation)
    eManual   : E_MbManual := E_MbManual.AUTO;     // Softwarehand, hat Vorrang vor allem anderen
END_STRUCT
END_TYPE
