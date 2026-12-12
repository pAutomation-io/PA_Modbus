// Konfiguration romod 8DO / 8DO-R (Vorgabe = Werkseinstellung). Bit 0 = DO1 ... Bit 7 = DO8.
TYPE ST_Romod8DOCfg :
STRUCT
    wSafeMask      : WORD := 16#0000;   // R2135 1 = DO nimmt bei Bus-Timeout wSafeState an, 0 = behaelt Zustand
    wSafeState     : WORD := 16#0000;   // R2121 Zustand bei Bus-Timeout (Zeit: stCommonCfg.uiBusTimeout)
    wLedMaskRed    : WORD := 16#00FF;   // R1335 1 = LED rot automatisch, 0 = per Bus (R1321)
    wLedMaskGreen  : WORD := 16#00FF;   // R1336 1 = LED gruen automatisch, 0 = per Bus (R1322)
    wLedColorRed   : WORD := 16#0000;   // R1341 LED rot bei automatischer Ansteuerung
    wLedColorGreen : WORD := 16#00FF;   // R1342 LED gruen bei automatischer Ansteuerung
END_STRUCT
END_TYPE
