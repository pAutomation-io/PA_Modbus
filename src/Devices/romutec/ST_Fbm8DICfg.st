// Konfiguration FBM-8DI und FBM-4DI (Vorgabe = Werkseinstellung). Bit 0 = DI 1.
TYPE ST_Fbm8DICfg :
STRUCT
    wInvert     : WORD := 16#0000;    // R1100 Eingaenge invertieren
    wDelayMask  : WORD := 16#0000;    // R1101 Eingaenge mit Verzoegerung (fuer AC-Signale)
    uiDelayTime : UINT := 10;         // R1111 Verzoegerung x 10 ms (min. 4 bei 50 Hz AC)
END_STRUCT
END_TYPE
