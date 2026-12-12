// Konfiguration FBX-8UX2DO-R. Bit 0 = Kanal/DO 1.
// Achtung: Werkseinstellung der Kanaele ist im Datenblatt nicht angegeben -> vor dem Schreiben pruefen,
// am besten erst stConfigActual ansehen und von dort uebernehmen.
TYPE ST_Fbx8UX2DORCfg :
STRUCT
    aeMode        : ARRAY[1..8] OF E_FbxChannelMode := [8(E_FbxChannelMode.UNUSED)];  // 5609..5616
    auiCovInc     : ARRAY[1..8] OF UINT;      // 5617..5624 Delta fuer Aenderungsflag (0 = aus)
    wSafeDoMask   : WORD := 16#0000;          // 5625 Safe State aktiv DO1/DO2
    wSafeDoState  : WORD := 16#0000;          // 5626 Zustand bei Safe State
    wSafeAoMask   : WORD := 16#0000;          // 5627 Safe State aktiv AO1..AO8
    auiSafeAo     : ARRAY[1..8] OF UINT;      // 5628..5635 AO-Wert bei Safe State
    wDiInvert     : WORD := 16#0000;          // 5636 DI invertieren
    uiBaudrate    : UINT := 0;                // 5653 0 Autobaud, 1 9600, 2 19200, 3 38400, 4 57600, 5 76800, 6 115200, 7 230400
    uiBusTimeout  : UINT := 60;               // 5655 Sekunden bis Safe State
    wDoInvert     : WORD := 16#0000;          // 5658 DO invertieren
    wLoopPowerDi  : WORD := 16#0000;          // 5695 Loop-powered fuer DI (potentialfreier Kontakt gegen AGND)
    wLoopPowerAi  : WORD := 16#0000;          // 5696 Loop-powered fuer AI 0..20 mA (Sensor-Speisung)
END_STRUCT
END_TYPE
