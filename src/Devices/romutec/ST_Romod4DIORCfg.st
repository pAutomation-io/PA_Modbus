// Konfiguration romod 4DIO-R (Vorgabe = Werkseinstellung, soweit in der Doku angegeben).
// DI/DO-Masken: Bit 0 = Kanal 1 ... Bit 3 = Kanal 4.
// LED-Masken (R1335..R1342): Bit 0..3 = LED DO 1..4, Bit 4..7 = LED DI 1..4.
// Zeiten R3101..R3214 in Millisekunden, wirken nur bei Ansteuerung ueber Bus.
TYPE ST_Romod4DIORCfg :
STRUCT
    wInvert        : WORD := 16#0000;   // R1100 Eingaenge invertieren
    wDelayMask     : WORD := 16#0000;   // R1101 Eingaenge mit Verzoegerung/Glaettung (fuer AC-Signale)
    uiDelayTime    : UINT := 10;        // R1111 Verzoegerung x 10 ms (min. 4 bei 50 Hz AC)
    wLedMaskRed    : WORD := 16#00FF;   // R1335 1 = LED rot automatisch, 0 = per Bus (R1321)
    wLedMaskGreen  : WORD := 16#00FF;   // R1336 1 = LED gruen automatisch, 0 = per Bus (R1322)
    wLedColorRed   : WORD := 16#0000;   // R1341 LED rot bei automatischer Ansteuerung (Doku ohne Default, unbestaetigt)
    wLedColorGreen : WORD := 16#00FF;   // R1342 LED gruen bei automatischer Ansteuerung (Doku ohne Default, unbestaetigt)
    wSafeMask      : WORD := 16#0000;   // R2135 1 = DO nimmt bei Bus-Timeout wSafeState an, 0 = behaelt Zustand
    wSafeState     : WORD := 16#0000;   // R2121 Zustand bei Bus-Timeout (Zeit: stCommonCfg.uiBusTimeout)
    awDiCoupling   : ARRAY[1..4] OF WORD;               // R2001..R2004 DO x folgt DI: Bit 0..3 DI1..4 toggelt, Bit 8..11 DI1..4 statisch (dann keine Busansteuerung!)
    awInterlock    : ARRAY[1..4] OF WORD;               // R3501..R3504 DO x wird durch andere DOs verriegelt (eigenes Bit ungueltig)
    auiOnDelay     : ARRAY[1..4] OF UINT;               // R3201..R3204 Einschaltverzoegerung ms
    auiOffDelay    : ARRAY[1..4] OF UINT;               // R3211..R3214 Ausschaltverzoegerung ms
    auiMinOff      : ARRAY[1..4] OF UINT;               // R3101..R3104 Mindestzeit AUS ms
    auiMinOn       : ARRAY[1..4] OF UINT;               // R3111..R3114 Mindestzeit EIN ms
    auiPrescaler   : ARRAY[1..4] OF UINT := [4(UINT#1)];  // R10201..R10204 Vorteiler Zaehler
END_STRUCT
END_TYPE
