FUNCTION_BLOCK FB_Fbx8UX2DOR EXTENDS FB_RomodBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_Romutec (Namespace PAMBR), benoetigt PA_Modbus (PAMB)
Baustein:		FB_Fbx8UX2DOR
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
romutec FBX-8UX2DO-R (Modul-Typ 25510): 8 universelle I/O (AI/AO/DI) + 2 Relais-DO, Modbus RTU.
Dip 3 = ON (Modbus), Dip 4: OFF = 8N1, ON = 8E1. Adressen laut Datenblatt (5500 ff.).
Kanalbetriebsart steht in stConfig.aeMode (Schreiben mit Flanke xWriteConfig).
AO-Vorgaben werden nur fuer Kanaele geschrieben, die im Modul als AO konfiguriert sind.
Alle Kanaele lassen sich in der Steuerung ueber astDi, astDo, astAi und astAo aufbereiten.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung
1.1.0			27.12.2026		Jens Pasch (pAutomation.io)						Signalaufbereitung ergaenzt (ab PA_Modbus 1.1.0.0)

####################################################################################################################*)
VAR_INPUT
    axDO          : ARRAY[1..2] OF BOOL;      // Relais DO1/DO2
    auiAO         : ARRAY[1..8] OF UINT;      // AO-Vorgabe: 0..10000 (0..10 V) bzw. 0..20000 (0..20 mA)
    xRewrite      : BOOL;                     // Flanke: DO/AO erneut senden
    xReadCounters : BOOL;                     // Zaehler mitlesen
    tCounterInterval : TIME := T#5S;
    stConfig      : ST_Fbx8UX2DORCfg;
    astDi : ARRAY[1..8] OF PAMB.ST_MbBinCfg;   // Aufbereitung je DI: Negation, Verzoegerung, Softwarehand
    astDo : ARRAY[1..2] OF PAMB.ST_MbBinCfg;   // Aufbereitung je DO: Negation, Verzoegerung, Softwarehand
    astAi : ARRAY[1..8] OF PAMB.ST_MbAnaCfg;   // Aufbereitung je AI, wirkt auf arValue
    astAo : ARRAY[1..8] OF PAMB.ST_MbAnaCfg;   // Aufbereitung je AO, Ergebnis in 0..10000 bzw. 0..20000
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
    axLimitAlarmAi  : ARRAY[1..8] OF BOOL;   // Grenzwert verletzt: AI
    axLimitAlarmAo  : ARRAY[1..8] OF BOOL;   // Grenzwert verletzt: AO
    xOverrideActive : BOOL;                  // mindestens ein Kanal auf Softwarehand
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
    afbSigDi : ARRAY[1..8] OF PAMB.FB_MbBinSignal;
    afbSigDo : ARRAY[1..2] OF PAMB.FB_MbBinSignal;
    axDoOut  : ARRAY[1..2] OF BOOL;   // aufbereitete Relais
    afbSigAi : ARRAY[1..8] OF PAMB.FB_MbAnaSignal;
    afbSigAo : ARRAY[1..8] OF PAMB.FB_MbAnaSignal;
    arAo     : ARRAY[1..8] OF REAL;   // aufbereitete AO-Vorgaben
END_VAR

// Geraeteparameter fuer die Basis: Modultyp, Typ- und Firmwareregister der FBX-Reihe,
// kein Lampentest und keine gemeinsamen Register der Basis
uiTypeA    := 25510 ;
uiTypeB    := 25510 ;
uiTypeReg  := 5527 ;
uiFwReg    := 5528 ;
uiLampReg  := 0 ; // Lampentest hier statisch auf 5657
xCommonCfg := FALSE ;

// Konfiguration (Index 1..37), je Kanal: Betriebsart, COV-Schwelle, Sicherheitswert AO.
// Geschrieben wird nur auf Flanke xWriteConfig
FOR i := 1 TO 8 DO
    CfgSet ( INT_TO_UINT ( i ) , INT_TO_UINT ( 5608 + i ) , INT_TO_UINT ( stConfig . aeMode[i] ) ) ;
    CfgSet ( INT_TO_UINT ( 8 + i ) , INT_TO_UINT ( 5616 + i ) , stConfig . auiCovInc[i] ) ;
    CfgSet ( INT_TO_UINT ( 19 + i ) , INT_TO_UINT ( 5627 + i ) , stConfig . auiSafeAo[i] ) ;
END_FOR

// Konfiguration Modul: Sicherheitsverhalten, Invertierung, Baudrate, Bus-Timeout, Loop-Power
CfgSet ( 17 , 5625 , WORD_TO_UINT ( stConfig . wSafeDoMask ) ) ;
CfgSet ( 18 , 5626 , WORD_TO_UINT ( stConfig . wSafeDoState ) ) ;
CfgSet ( 19 , 5627 , WORD_TO_UINT ( stConfig . wSafeAoMask ) ) ;
CfgSet ( 28 , 5636 , WORD_TO_UINT ( stConfig . wDiInvert ) ) ;
CfgSet ( 29 , 5653 , stConfig . uiBaudrate ) ;
CfgSet ( 30 , 5655 , stConfig . uiBusTimeout ) ;
CfgSet ( 31 , 5658 , WORD_TO_UINT ( stConfig . wDoInvert ) ) ;
CfgSet ( 32 , 5695 , WORD_TO_UINT ( stConfig . wLoopPowerDi ) ) ;
CfgSet ( 33 , 5696 , WORD_TO_UINT ( stConfig . wLoopPowerAi ) ) ;

// Basis aufrufen (Typ, Firmware, Konfigurationsablauf)
SUPER^ () ;

// Gelesene Ist-Konfiguration je Kanal zurueckgeben, Betriebsart fuer Skalierung und AO merken
FOR i := 1 TO 8 DO
    stConfigActual . aeMode[i]    := UINT_TO_INT ( CfgAct ( INT_TO_UINT ( i ) ) ) ;
    stConfigActual . auiCovInc[i] := CfgAct ( INT_TO_UINT ( 8 + i ) ) ;
    stConfigActual . auiSafeAo[i] := CfgAct ( INT_TO_UINT ( 19 + i ) ) ;
    aeMode[i]                     := stConfigActual . aeMode[i] ;
END_FOR

// Gelesene Ist-Konfiguration des Moduls zurueckgeben
stConfigActual . wSafeDoMask  := UINT_TO_WORD ( CfgAct ( 17 ) ) ;
stConfigActual . wSafeDoState := UINT_TO_WORD ( CfgAct ( 18 ) ) ;
stConfigActual . wSafeAoMask  := UINT_TO_WORD ( CfgAct ( 19 ) ) ;
stConfigActual . wDiInvert    := UINT_TO_WORD ( CfgAct ( 28 ) ) ;
stConfigActual . uiBaudrate   := CfgAct ( 29 ) ;
stConfigActual . uiBusTimeout := CfgAct ( 30 ) ;
stConfigActual . wDoInvert    := UINT_TO_WORD ( CfgAct ( 31 ) ) ;
stConfigActual . wLoopPowerDi := UINT_TO_WORD ( CfgAct ( 32 ) ) ;
stConfigActual . wLoopPowerAi := UINT_TO_WORD ( CfgAct ( 33 ) ) ;

// Eingaenge in einem Telegramm: 5501..5510 (zyklisch)
fbInputs (
    itfMaster := itfMaster ,
    xEnable   := xEnable ,
    anyValue  := awInputs ,
    byUnitId  := byUnitId ,
    uiAddress := RegAdr ( 5501 ) ,
    eDataType := PAMB . E_MbDataType . WORD_ ,
    eMode     := PAMB . E_MbMode . READ_CYCLIC ,
    tInterval := tInterval ) ;

// DI-Zustaende aus Register 5501 in Bits zerlegen
WordToBits ( wValue := awInputs[0] , pBits := ADR ( axDI[1] ) , uiCount := 8 ) ;

// Digitaleingaenge aufbereiten (Vorgabe: unveraendert)
xOverrideActive := FALSE;
FOR i := 1 TO 8 DO
    afbSigDi[i](
        xIn   := axDI[i],
        stCfg := astDi[i],
        xOut  => axDI[i]);
    xOverrideActive := xOverrideActive OR afbSigDi[i].xManualActive;
END_FOR

// Rohwerte und Zuverlaessigkeit uebernehmen, nach Betriebsart skalieren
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

// Messwerte aufbereiten (Vorgabe: unveraendert), kein Grenzwertalarm bei gestoertem Fuehler
FOR i := 1 TO 8 DO
    afbSigAi[i](
        rIn         := arValue[i],
        xValid      := xOnline AND abyReliability[i] = 0,
        stCfg       := astAi[i],
        rOut        => arValue[i],
        xLimitAlarm => axLimitAlarmAi[i]);
    xOverrideActive := xOverrideActive OR afbSigAi[i].xManualActive;
END_FOR

// Zaehler 5511..5526, 32 Bit, unteres Wort zuerst (nur bei xReadCounters)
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

// Ausgaenge aufbereiten (Vorgabe: unveraendert)
FOR i := 1 TO 2 DO
    afbSigDo[i](
        xIn   := axDO[i],
        stCfg := astDo[i],
        xOut  => axDoOut[i]);
    xOverrideActive := xOverrideActive OR afbSigDo[i].xManualActive;
END_FOR

// Relais DO1/DO2 in ein Wort packen und 5600 bei Aenderung schreiben
wDO := BitsToWord ( pBits := ADR ( axDoOut[1] ) , uiCount := 2 ) ;
fbDO (
    itfMaster := itfMaster ,
    xEnable   := xEnable ,
    anyValue  := wDO ,
    byUnitId  := byUnitId ,
    uiAddress := RegAdr ( 5600 ) ,
    eDataType := PAMB . E_MbDataType . WORD_ ,
    eMode     := PAMB . E_MbMode . WRITE_ON_CHANGE ,
    xExecute  := xRewrite ) ;

// AO-Vorgaben aufbereiten (Vorgabe: unveraendert)
FOR i := 1 TO 8 DO
    afbSigAo[i](
        rIn         := UINT_TO_REAL(auiAO[i]),
        xValid      := TRUE,
        stCfg       := astAo[i],
        rOut        => arAo[i],
        xLimitAlarm => axLimitAlarmAo[i]);
    xOverrideActive := xOverrideActive OR afbSigAo[i].xManualActive;
END_FOR

// Analogausgaenge, nur fuer Kanaele, die als AO konfiguriert sind.
// Zuerst die Fehler der bisherigen Telegramme sammeln
xErr := fbInputs . xError OR fbCnt . xError OR fbDO . xError ;

FOR i := 1 TO 8 DO
    // Kanal ist AO, wenn die gelesene Betriebsart AO 0..10 V oder AO 0..20 mA ist
    xAO := xConfigValid AND (aeMode[i] = E_FbxChannelMode . AO_0_10V OR aeMode[i] = E_FbxChannelMode . AO_0_20MA) ;

    // Vorgabe begrenzen: 10000 bei 0..10 V, sonst 20000
    IF aeMode[i] = E_FbxChannelMode . AO_0_10V THEN
        auiAOLim[i] := REAL_TO_UINT ( LIMIT ( 0.0 , arAo[i] , 10000.0 ) ) ;
    ELSE
        auiAOLim[i] := REAL_TO_UINT ( LIMIT ( 0.0 , arAo[i] , 20000.0 ) ) ;
    END_IF

    // AO-Vorgabe 5601..5608 bei Aenderung schreiben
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

// Lampentest statisch auf 5657 (1 = an, 0 = aus)
wLampFbx := BOOL_TO_WORD ( xLampTest ) ;
fbLampFbx (
    itfMaster := itfMaster ,
    xEnable   := xEnable AND xOnline ,
    anyValue  := wLampFbx ,
    byUnitId  := byUnitId ,
    uiAddress := RegAdr ( 5657 ) ,
    eDataType := PAMB . E_MbDataType . WORD_ ,
    eMode     := PAMB . E_MbMode . WRITE_ON_CHANGE ) ;

// Sammelfehler: Kommunikationsfehler dieses Bausteins ergaenzen
xLampTestOn := xLampTest ;
xError      := xError OR (xEnable AND xErr) ;

END_FUNCTION_BLOCK
