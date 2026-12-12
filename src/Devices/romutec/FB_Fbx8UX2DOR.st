// romutec FBX-8UX2DO-R (Modul-Typ 25510): 8 universelle I/O (AI/AO/DI) + 2 Relais-DO, Modbus RTU.
// Dip 3 = ON (Modbus), Dip 4: OFF = 8N1, ON = 8E1. Adressen laut Datenblatt (5500 ff.).
// Kanalbetriebsart steht in stConfig.aeMode (Schreiben mit Flanke xWriteConfig).
// AO-Vorgaben werden nur fuer Kanaele geschrieben, die im Modul als AO konfiguriert sind.
FUNCTION_BLOCK FB_Fbx8UX2DOR EXTENDS FB_RomodBase
VAR_INPUT
    axDO          : ARRAY[1..2] OF BOOL;      // Relais DO1/DO2
    auiAO         : ARRAY[1..8] OF UINT;      // AO-Vorgabe: 0..10000 (0..10 V) bzw. 0..20000 (0..20 mA)
    xRewrite      : BOOL;                     // Flanke: DO/AO erneut senden
    xReadCounters : BOOL;                     // Zaehler mitlesen
    tCounterInterval : TIME := T#5S;
    stConfig      : ST_Fbx8UX2DORCfg;
END_VAR
VAR_OUTPUT
    axDI          : ARRAY[1..8] OF BOOL;      // Zustand der Kanaele als DI
    aiRaw         : ARRAY[1..8] OF INT;       // AI-Rohwert (mV, uA, Ohm oder 0,1 Grad C)
    arValue       : ARRAY[1..8] OF REAL;      // skaliert: V, mA, Ohm oder Grad C
    abyReliability: ARRAY[1..8] OF BYTE;      // 0 ok, 1 Kurzschluss, 2 Drahtbruch, 3 ausserhalb Bereich
    audiCounter   : ARRAY[1..8] OF UDINT;     // Zaehler DI1..DI8
    aeMode        : ARRAY[1..8] OF E_FbxChannelMode;   // im Modul eingestellte Betriebsart
    stConfigActual: ST_Fbx8UX2DORCfg;
    xLampTestOn   : BOOL;                     // (Eingang ueber xLampTest der Basis: statisch, solange TRUE)
END_VAR
VAR
    fbInputs  : PAMB.FB_MbValue;
    awInputs  : ARRAY[0..9] OF WORD;          // 5501..5510: DI, AI1..AI8, Reliability
    fbCnt     : PAMB.FB_MbValue;
    fbDO      : PAMB.FB_MbValue;
    wDO       : WORD;
    afbAO     : ARRAY[1..8] OF PAMB.FB_MbValue;
    auiAOLim  : ARRAY[1..8] OF UINT;
    fbLampFbx : PAMB.FB_MbValue;
    wLampFbx  : WORD;
    i         : INT;
    xAO       : BOOL;
    xErr      : BOOL;
END_VAR

uiTypeA    := 25510 ;
uiTypeB    := 25510 ;
uiTypeReg  := 5527 ;
uiFwReg    := 5528 ;
uiLampReg  := 0 ; // Lampentest hier statisch auf 5657
xCommonCfg := FALSE ;
// Konfiguration (Index 1..37)

FOR i := 1 TO 8 DO
    CfgSet ( INT_TO_UINT ( i ) , INT_TO_UINT ( 5608 + i ) , INT_TO_UINT ( stConfig . aeMode[i] ) ) ;
    CfgSet ( INT_TO_UINT ( 8 + i ) , INT_TO_UINT ( 5616 + i ) , stConfig . auiCovInc[i] ) ;
    CfgSet ( INT_TO_UINT ( 19 + i ) , INT_TO_UINT ( 5627 + i ) , stConfig . auiSafeAo[i] ) ;
END_FOR

CfgSet ( 17 , 5625 , WORD_TO_UINT ( stConfig . wSafeDoMask ) ) ;
CfgSet ( 18 , 5626 , WORD_TO_UINT ( stConfig . wSafeDoState ) ) ;
CfgSet ( 19 , 5627 , WORD_TO_UINT ( stConfig . wSafeAoMask ) ) ;
CfgSet ( 28 , 5636 , WORD_TO_UINT ( stConfig . wDiInvert ) ) ;
CfgSet ( 29 , 5653 , stConfig . uiBaudrate ) ;
CfgSet ( 30 , 5655 , stConfig . uiBusTimeout ) ;
CfgSet ( 31 , 5658 , WORD_TO_UINT ( stConfig . wDoInvert ) ) ;
CfgSet ( 32 , 5695 , WORD_TO_UINT ( stConfig . wLoopPowerDi ) ) ;
CfgSet ( 33 , 5696 , WORD_TO_UINT ( stConfig . wLoopPowerAi ) ) ;
SUPER^ () ;

FOR i := 1 TO 8 DO
    stConfigActual . aeMode[i]    := UINT_TO_INT ( CfgAct ( INT_TO_UINT ( i ) ) ) ;
    stConfigActual . auiCovInc[i] := CfgAct ( INT_TO_UINT ( 8 + i ) ) ;
    stConfigActual . auiSafeAo[i] := CfgAct ( INT_TO_UINT ( 19 + i ) ) ;
    aeMode[i]                     := stConfigActual . aeMode[i] ;
END_FOR

stConfigActual . wSafeDoMask  := UINT_TO_WORD ( CfgAct ( 17 ) ) ;
stConfigActual . wSafeDoState := UINT_TO_WORD ( CfgAct ( 18 ) ) ;
stConfigActual . wSafeAoMask  := UINT_TO_WORD ( CfgAct ( 19 ) ) ;
stConfigActual . wDiInvert    := UINT_TO_WORD ( CfgAct ( 28 ) ) ;
stConfigActual . uiBaudrate   := CfgAct ( 29 ) ;
stConfigActual . uiBusTimeout := CfgAct ( 30 ) ;
stConfigActual . wDoInvert    := UINT_TO_WORD ( CfgAct ( 31 ) ) ;
stConfigActual . wLoopPowerDi := UINT_TO_WORD ( CfgAct ( 32 ) ) ;
stConfigActual . wLoopPowerAi := UINT_TO_WORD ( CfgAct ( 33 ) ) ;

// Eingaenge in einem Telegramm: 5501..5510

fbInputs (
    itfMaster := itfMaster ,
    xEnable   := xEnable ,
    anyValue  := awInputs ,
    byUnitId  := byUnitId ,
    uiAddress := RegAdr ( 5501 ) ,
    eDataType := PAMB . E_MbDataType . WORD_ ,
    eMode     := PAMB . E_MbMode . READ_CYCLIC ,
    tInterval := tInterval ) ;

WordToBits ( wValue := awInputs[0] , pBits := ADR ( axDI[1] ) , uiCount := 8 ) ;

FOR i := 1 TO 8 DO
    aiRaw[i]          := WORD_TO_INT ( awInputs[i] ) ;
    abyReliability[i] := WORD_TO_BYTE ( SHR ( awInputs[9] , (i - 1) * 2 ) AND 16#0003 ) ;

    CASE aeMode[i] OF
        E_FbxChannelMode . AI_0_10V: arValue[i]                            := INT_TO_REAL ( aiRaw[i] ) / 1000.0 ; // V
        E_FbxChannelMode . AI_0_20MA: arValue[i]                           := INT_TO_REAL ( aiRaw[i] ) / 1000.0 ; // mA
        E_FbxChannelMode . AI_R_0_10K: arValue[i]                          := WORD_TO_REAL ( awInputs[i] ) ;      // Ohm
        E_FbxChannelMode . AI_PT100..E_FbxChannelMode . AI_A99: arValue[i] := INT_TO_REAL ( aiRaw[i] ) / 10.0 ;   // Grad C
        ELSE
            arValue[i] := INT_TO_REAL ( aiRaw[i] ) ;
    END_CASE
END_FOR

// Zaehler 5511..5526, 32 Bit, unteres Wort zuerst

fbCnt (
    itfMaster  := itfMaster ,
    xEnable    := xEnable AND xReadCounters ,
    anyValue   := audiCounter ,
    byUnitId   := byUnitId ,
    uiAddress  := RegAdr ( 5511 ) ,
    eDataType  := PAMB . E_MbDataType . UDINT_ ,
    eByteOrder := PAMB . E_MbByteOrder . LITTLE_ENDIAN_BYTE_SWAP ,
    eMode      := PAMB . E_MbMode . READ_CYCLIC ,
    tInterval  := tCounterInterval ) ;

// Relais

wDO := BitsToWord ( pBits := ADR ( axDO[1] ) , uiCount := 2 ) ;
fbDO (
    itfMaster := itfMaster ,
    xEnable   := xEnable ,
    anyValue  := wDO ,
    byUnitId  := byUnitId ,
    uiAddress := RegAdr ( 5600 ) ,
    eDataType := PAMB . E_MbDataType . WORD_ ,
    eMode     := PAMB . E_MbMode . WRITE_ON_CHANGE ,
    xExecute  := xRewrite ) ;

// Analogausgaenge, nur fuer Kanaele, die als AO konfiguriert sind

xErr := fbInputs . xError OR fbCnt . xError OR fbDO . xError ;

FOR i := 1 TO 8 DO
    xAO := xConfigValid AND (aeMode[i] = E_FbxChannelMode . AO_0_10V OR aeMode[i] = E_FbxChannelMode . AO_0_20MA) ;

    IF aeMode[i] = E_FbxChannelMode . AO_0_10V THEN
        auiAOLim[i] := MIN ( auiAO[i] , 10000 ) ;
    ELSE
        auiAOLim[i] := MIN ( auiAO[i] , 20000 ) ;
    END_IF

    afbAO[i] (
        itfMaster := itfMaster ,
        xEnable   := xEnable AND xAO ,
        anyValue  := auiAOLim[i] ,
        byUnitId  := byUnitId ,
        uiAddress := RegAdr ( INT_TO_UINT ( 5600 + i ) ) ,
        eDataType := PAMB . E_MbDataType . UINT_ ,
        eMode     := PAMB . E_MbMode . WRITE_ON_CHANGE ,
        xExecute  := xRewrite ) ;

    xErr := xErr OR afbAO[i] . xError ;
END_FOR

// Lampentest statisch (1 = an, 0 = aus)

wLampFbx := BOOL_TO_WORD ( xLampTest ) ;
fbLampFbx (
    itfMaster := itfMaster ,
    xEnable   := xEnable AND xOnline ,
    anyValue  := wLampFbx ,
    byUnitId  := byUnitId ,
    uiAddress := RegAdr ( 5657 ) ,
    eDataType := PAMB . E_MbDataType . WORD_ ,
    eMode     := PAMB . E_MbMode . WRITE_ON_CHANGE ) ;

xLampTestOn := xLampTest ;
xError      := xError OR (xEnable AND xErr) ;

END_FUNCTION_BLOCK
