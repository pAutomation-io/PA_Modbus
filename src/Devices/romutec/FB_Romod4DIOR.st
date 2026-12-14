// romod 4DIO-R (5504): 4 Digitaleingaenge, 4 Relaisausgaenge mit Handschaltern (Auto-Aus-Ein).
// R121 Ansteuerung DO (schreiben bei Aenderung), R111 Istzustand DO, R153 Schalterstellungen,
// R101 Zustand DI (einzeln lesen), R10051..R10058 Zaehler 32 Bit (Rohwert, nur DC-Signale).
// Hinweis: Ist ein DO in R2001..R2004 als "folgt DI permanent" (Bits 9-12) konfiguriert,
// nimmt das Modul fuer diesen DO keine Busbefehle mehr an.
// Steht ein Handschalter nicht auf AUTO, folgt der Ausgang dem Schalter (axDOState zeigt das).
FUNCTION_BLOCK FB_Romod4DIOR EXTENDS FB_RomodBase
VAR_INPUT
    axDO              : ARRAY[1..4] OF BOOL;                    // Sollzustand DO 1..4
    xRewrite          : BOOL;                                   // Flanke: Ausgaenge erneut senden
    xReadCounters     : BOOL;                                   // Zaehler mitlesen
    tCounterInterval  : TIME := T#1S;
    eCounterByteOrder : PAMB.E_MbByteOrder := PAMB.E_MbByteOrder.BIG_ENDIAN;  // Wortfolge der Zaehler, ggf. anpassen
    stConfig          : ST_Romod4DIORCfg;                       // schreiben mit Flanke xWriteConfig
END_VAR
VAR_OUTPUT
    axDI          : ARRAY[1..4] OF BOOL;    // DI 1..4
    axDOState     : ARRAY[1..4] OF BOOL;    // Istzustand (Bus, Handschalter oder DI-Kopplung)
    axSwitchAuto  : ARRAY[1..4] OF BOOL;    // Schalter auf AUTO
    axSwitchManOn : ARRAY[1..4] OF BOOL;    // Schalter auf Hand EIN
    xManualActive : BOOL;                   // mindestens ein Schalter nicht auf AUTO
    audiCounter   : ARRAY[1..4] OF UDINT;   // Zaehler DI 1..4 (Rohwert, nur bei xReadCounters)
    stConfigActual: ST_Romod4DIORCfg;       // im Modul gelesene Konfiguration
END_VAR
VAR
    fbCmd    : PAMB.FB_MbValue;
    fbState  : PAMB.FB_MbValue;
    fbSwitch : PAMB.FB_MbValue;
    fbDI     : PAMB.FB_MbValue;
    fbCnt    : PAMB.FB_MbValue;
    wCmd     : WORD;
    wState   : WORD;
    wSwitch  : WORD;
    wDI      : WORD;
    i        : INT;
END_VAR
uiTypeA := 5504;
uiTypeB := 5504;
// Index 4..40 (CFG_MAX), Reihenfolge = Schreibreihenfolge
CfgSet(4, 1100, WORD_TO_UINT(stConfig.wInvert));
CfgSet(5, 1101, WORD_TO_UINT(stConfig.wDelayMask));
CfgSet(6, 1111, stConfig.uiDelayTime);
CfgSet(7, 1335, WORD_TO_UINT(stConfig.wLedMaskRed));
CfgSet(8, 1336, WORD_TO_UINT(stConfig.wLedMaskGreen));
CfgSet(9, 1341, WORD_TO_UINT(stConfig.wLedColorRed));
CfgSet(10, 1342, WORD_TO_UINT(stConfig.wLedColorGreen));
CfgSet(11, 2135, WORD_TO_UINT(stConfig.wSafeMask));
CfgSet(12, 2121, WORD_TO_UINT(stConfig.wSafeState));
FOR i := 1 TO 4 DO
    CfgSet(INT_TO_UINT(12 + i), INT_TO_UINT(2000 + i),  WORD_TO_UINT(stConfig.awDiCoupling[i]));
    CfgSet(INT_TO_UINT(16 + i), INT_TO_UINT(3500 + i),  WORD_TO_UINT(stConfig.awInterlock[i]));
    CfgSet(INT_TO_UINT(20 + i), INT_TO_UINT(3200 + i),  stConfig.auiOnDelay[i]);
    CfgSet(INT_TO_UINT(24 + i), INT_TO_UINT(3210 + i),  stConfig.auiOffDelay[i]);
    CfgSet(INT_TO_UINT(28 + i), INT_TO_UINT(3100 + i),  stConfig.auiMinOff[i]);
    CfgSet(INT_TO_UINT(32 + i), INT_TO_UINT(3110 + i),  stConfig.auiMinOn[i]);
    CfgSet(INT_TO_UINT(36 + i), INT_TO_UINT(10200 + i), stConfig.auiPrescaler[i]);
END_FOR
SUPER^();
stConfigActual.wInvert        := UINT_TO_WORD(CfgAct(4));
stConfigActual.wDelayMask     := UINT_TO_WORD(CfgAct(5));
stConfigActual.uiDelayTime    := CfgAct(6);
stConfigActual.wLedMaskRed    := UINT_TO_WORD(CfgAct(7));
stConfigActual.wLedMaskGreen  := UINT_TO_WORD(CfgAct(8));
stConfigActual.wLedColorRed   := UINT_TO_WORD(CfgAct(9));
stConfigActual.wLedColorGreen := UINT_TO_WORD(CfgAct(10));
stConfigActual.wSafeMask      := UINT_TO_WORD(CfgAct(11));
stConfigActual.wSafeState     := UINT_TO_WORD(CfgAct(12));
FOR i := 1 TO 4 DO
    stConfigActual.awDiCoupling[i] := UINT_TO_WORD(CfgAct(INT_TO_UINT(12 + i)));
    stConfigActual.awInterlock[i]  := UINT_TO_WORD(CfgAct(INT_TO_UINT(16 + i)));
    stConfigActual.auiOnDelay[i]   := CfgAct(INT_TO_UINT(20 + i));
    stConfigActual.auiOffDelay[i]  := CfgAct(INT_TO_UINT(24 + i));
    stConfigActual.auiMinOff[i]    := CfgAct(INT_TO_UINT(28 + i));
    stConfigActual.auiMinOn[i]     := CfgAct(INT_TO_UINT(32 + i));
    stConfigActual.auiPrescaler[i] := CfgAct(INT_TO_UINT(36 + i));
END_FOR

wCmd := BitsToWord(pBits := ADR(axDO[1]), uiCount := 4);
fbCmd(itfMaster := itfMaster, xEnable := xEnable, anyValue := wCmd, byUnitId := byUnitId,
      uiAddress := RegAdr(121), eDataType := PAMB.E_MbDataType.WORD_,
      eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := xRewrite);

fbState(itfMaster := itfMaster, xEnable := xEnable, anyValue := wState, byUnitId := byUnitId,
        uiAddress := RegAdr(111), eDataType := PAMB.E_MbDataType.WORD_,
        eMode := PAMB.E_MbMode.READ_CYCLIC, tInterval := tInterval);
WordToBits(wValue := wState, pBits := ADR(axDOState[1]), uiCount := 4);

fbDI(itfMaster := itfMaster, xEnable := xEnable, anyValue := wDI, byUnitId := byUnitId,
     uiAddress := RegAdr(101), eDataType := PAMB.E_MbDataType.WORD_,
     eMode := PAMB.E_MbMode.READ_CYCLIC, tInterval := tInterval);
WordToBits(wValue := wDI, pBits := ADR(axDI[1]), uiCount := 4);

fbSwitch(itfMaster := itfMaster, xEnable := xEnable, anyValue := wSwitch, byUnitId := byUnitId,
         uiAddress := RegAdr(153), eDataType := PAMB.E_MbDataType.WORD_,
         eMode := PAMB.E_MbMode.READ_CYCLIC, tInterval := T#1S);
WordToBits(wValue := wSwitch, pBits := ADR(axSwitchAuto[1]), uiCount := 4);                       // Low-Byte
WordToBits(wValue := SHR(wSwitch, 8), pBits := ADR(axSwitchManOn[1]), uiCount := 4);              // High-Byte
xManualActive := fbSwitch.udiOkCount > 0 AND ((wSwitch AND 16#000F) <> 16#000F);

fbCnt(itfMaster := itfMaster, xEnable := xEnable AND xReadCounters, anyValue := audiCounter, byUnitId := byUnitId,
      uiAddress := RegAdr(10051), eDataType := PAMB.E_MbDataType.UDINT_, eByteOrder := eCounterByteOrder,
      eMode := PAMB.E_MbMode.READ_CYCLIC, tInterval := tCounterInterval);

xError := xError OR (xEnable AND (fbCmd.xError OR fbState.xError OR fbDI.xError
                                  OR fbSwitch.xError OR fbCnt.xError));
END_FUNCTION_BLOCK
