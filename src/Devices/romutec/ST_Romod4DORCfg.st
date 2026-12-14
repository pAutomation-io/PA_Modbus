// Konfiguration romod 4DO-R (Vorgabe = Werkseinstellung). Kanalmasken: Bit 0 = DO1 ... Bit 3 = DO4.
// LED-Masken (R1335..R1342): Bit 0..7 = LED 1..8 (je Kanal Automatik/Hand-LED und Status-LED).
TYPE ST_Romod4DORCfg :
STRUCT
    uiLongPress    : UINT := 30;        // R10170 Zeit langer Tastendruck x 0,1 s (30 = 3 s)
    wDefaultAuto   : WORD := 16#000F;   // R10173 Kanaele starten nach Kaltstart/Reset in Automatik (Doku: "00 15", gemeint alle vier)
    uiSwitchDelay  : UINT := 10;        // R10411 Mindestabstand zwischen zwei Schaltvorgaengen x 10 ms
    wSafeMask      : WORD := 16#0000;   // R2135 1 = DO nimmt bei Bus-Timeout wSafeState an, 0 = behaelt Zustand
    wSafeState     : WORD := 16#0000;   // R2121 Zustand bei Bus-Timeout (Zeit: stCommonCfg.uiBusTimeout)
    wLedMaskRed    : WORD := 16#00FF;   // R1335 1 = LED rot automatisch, 0 = per Bus (R1321)
    wLedMaskGreen  : WORD := 16#00FF;   // R1336 1 = LED gruen automatisch, 0 = per Bus (R1322)
    wLedColorRed   : WORD := 16#0000;   // R1341 LED rot bei automatischer Ansteuerung
    wLedColorGreen : WORD := 16#00FF;   // R1342 LED gruen bei automatischer Ansteuerung
END_STRUCT
END_TYPE
