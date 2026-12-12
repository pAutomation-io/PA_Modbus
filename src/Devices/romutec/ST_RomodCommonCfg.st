// Konfiguration, die in jedem romod-Modul vorhanden ist (Vorgabe = Werkseinstellung)
TYPE ST_RomodCommonCfg :
STRUCT
    uiAutobaud   : UINT := 255;   // R3: 0 aus (feste Baudrate R2), 1 nur 5 min nach Kaltstart, 255 immer
    uiBaudrate   : UINT := 4;     // R2: 1 = 57600, 2 = 38400, 3 = 19200, 4 = 9600 (nur wirksam bei R3 = 0)
    uiBusTimeout : UINT := 60;    // R4: Sekunden ohne Telegramm bis Safe State, 0 = aus
END_STRUCT
END_TYPE
