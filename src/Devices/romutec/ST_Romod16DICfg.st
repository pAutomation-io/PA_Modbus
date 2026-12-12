// Konfiguration romod 16DI (Vorgabe = Werkseinstellung). Bit 0 = DI1 ... Bit 15 = DI16.
TYPE ST_Romod16DICfg :
STRUCT
    wInvert        : WORD := 16#0000;   // R1100 Eingaenge invertieren
    wDelayMask     : WORD := 16#0000;   // R1101 Eingaenge mit Verzoegerung/Glaettung (fuer AC-Signale)
    uiDelayTime    : UINT := 10;        // R1111 Verzoegerung x 10 ms (min. 4 bei 50 Hz AC)
    wLedMaskRed    : WORD := 16#FFFF;   // R1235 1 = LED rot folgt Klemme, 0 = per Bus (R1221)
    wLedMaskGreen  : WORD := 16#FFFF;   // R1236 1 = LED gruen folgt Klemme, 0 = per Bus (R1222)
    wLedColorRed   : WORD := 16#0000;   // R1241 LED leuchtet rot bei Klemmenansteuerung
    wLedColorGreen : WORD := 16#FFFF;   // R1242 LED leuchtet gruen bei Klemmenansteuerung
    auiPrescaler   : ARRAY[1..16] OF UINT := [16(UINT#1)];   // R10201..R10216 Vorteiler Zaehler
END_STRUCT
END_TYPE
