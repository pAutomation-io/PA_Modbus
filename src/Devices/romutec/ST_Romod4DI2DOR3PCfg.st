// Konfiguration romod 4DI2DO-R-3P (Vorgabe = Werkseinstellung). Index 1 = Jalousie 1, 2 = Jalousie 2.
// Zeiten in Sekunden bei Vorteiler 10 (Vorteiler 1 = Zehntelsekunden).
TYPE ST_Romod4DI2DOR3PCfg :
STRUCT
    wEnable          : WORD := 16#00FF;           // R1900 Freigabe: Bit0 Jal.1, Bit1 Jal.2 (00FF = beide)
    auiPrescaler     : ARRAY[1..2] OF UINT := [2(UINT#10)];  // R1910/R1911 Timer-Vorteiler
    auiRunOpen       : ARRAY[1..2] OF UINT := [2(UINT#60)];  // R1920/R1921 Laufzeit AUF
    auiRunClose      : ARRAY[1..2] OF UINT := [2(UINT#60)];  // R1930/R1931 Laufzeit ZU
    auiOverrun       : ARRAY[1..2] OF UINT;             // R1940/R1941 Uebersteuern Richtung AUF
    auiUnderrun      : ARRAY[1..2] OF UINT;             // R1950/R1951 Untersteuern Richtung ZU
    auiDelayOnOff    : ARRAY[1..2] OF UINT := [2(UINT#2)];   // R1970/R1971 Pause AUS -> EIN
    auiDelayReverse  : ARRAY[1..2] OF UINT := [2(UINT#2)];   // R1980/R1981 Pause Richtungswechsel
    wEndstopMask     : WORD := 16#0000;           // R1990 DI als Endlagenschalter (Bit0 ZU J1, Bit1 AUF J1, Bit2 ZU J2, Bit3 AUF J2)
    wDiControlMask   : WORD := 16#0000;           // R1991 DI steuern AUF/ZU (Bit0 J1 auf, Bit1 J1 zu, Bit2 J2 auf, Bit3 J2 zu)
    wInvert          : WORD := 16#0000;           // R1100 Eingaenge invertieren
    wDelayMask       : WORD := 16#0000;           // R1101 Eingaenge verzoegert (AC)
    uiDelayTime      : UINT := 10;                // R1111 Verzoegerung x 10 ms
END_STRUCT
END_TYPE
