// Konfiguration romod 8AO (Vorgabe = Werkseinstellung). Bit 0 = AO1 ... Bit 7 = AO8.
TYPE ST_Romod8AOCfg :
STRUCT
    wSafeMask   : WORD := 16#0000;            // R2535 1 = AO nimmt bei Bus-Timeout aiSafeValue an
    aiSafeValue : ARRAY[1..8] OF INT;         // R2521..R2528 Wert bei Bus-Timeout (0..1000 = 0..10 V)
END_STRUCT
END_TYPE
