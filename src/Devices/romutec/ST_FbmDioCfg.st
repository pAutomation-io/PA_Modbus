// Konfiguration FBM-4DI2DO-R, 4DI4DO-RS und 2DI1DO-R (Vorgabe = Werkseinstellung, soweit in der Doku angegeben).
// Masken: Bit 0 = Kanal 1. Eintraege fuer Kanaele, die das Modul nicht hat, werden nicht uebertragen.
TYPE ST_FbmDioCfg :
STRUCT
    wInvert        : WORD := 16#0000;            // R1100 Eingaenge invertieren
    wDelayMask     : WORD := 16#0000;            // R1101 Eingaenge mit Verzoegerung (fuer AC-Signale)
    uiDelayTime    : UINT := 10;                 // R1111 Verzoegerung x 10 ms (min. 4 bei 50 Hz AC)
    wSafeMask      : WORD := 16#0000;            // R2135 1 = DO nimmt bei Bus-Timeout wSafeState an, 0 = behaelt Zustand
    wSafeState     : WORD := 16#0000;            // R2121 Zustand bei Bus-Timeout (Zeit: stCommonCfg.uiBusTimeout)
    uiLongPress    : UINT := 20;                 // R10170 langer Tastendruck Auto/Hand x 0,1 s
    wBskMonitor    : WORD := 16#0000;            // R2900 Laufzeitmessung und Ueberwachung: Bit 0 = BSK 1, Bit 1 = BSK 2
    auiBskTimer    : ARRAY[1..2] OF UINT := [2(UINT#10)];     // R2910/R2911 Zeiteinheit x 0,1 s (10 = Sekunden)
    auiMaxClose    : ARRAY[1..2] OF UINT := [2(UINT#100)];    // R2950/R2951 max. Laufzeit ZU ab Schalten des DO
    auiMaxOpen     : ARRAY[1..2] OF UINT := [2(UINT#100)];    // R2960/R2961 max. Laufzeit AUF ab Schalten des DO
    auiMaxOpenDead : ARRAY[1..2] OF UINT := [2(UINT#10)];     // R2970/R2971 max. Totzeit Richtung AUF
    auiMaxCloseDead: ARRAY[1..2] OF UINT := [2(UINT#10)];     // R2980/R2981 max. Totzeit Richtung ZU
    awDiCoupling   : ARRAY[1..4] OF WORD;        // R2001..R2004 DO x folgt DI: Bit 0..3 toggelt, Bit 8..11 statisch (dann keine Busansteuerung!)
    awInterlock    : ARRAY[1..4] OF WORD;        // R3501..R3504 DO x wird durch andere DOs verriegelt (eigenes Bit ungueltig)
    auiOnDelay     : ARRAY[1..4] OF UINT;        // R3201..R3204 Einschaltverzoegerung s
    auiOffDelay    : ARRAY[1..4] OF UINT;        // R3211..R3214 Ausschaltverzoegerung s
    auiMinOff      : ARRAY[1..4] OF UINT;        // R3101..R3104 Mindestzeit AUS s
    auiMinOn       : ARRAY[1..4] OF UINT;        // R3111..R3114 Mindestzeit EIN s
END_STRUCT
END_TYPE
