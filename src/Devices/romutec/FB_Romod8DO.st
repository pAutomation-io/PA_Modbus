// romod 8DO (5008) und 8DO-R (5508): 8 Digitalausgaenge mit Handschaltern.
// R121 Ansteuerung DO (schreiben bei Aenderung), R111 Istzustand DO, R153 Schalterstellungen.
// Hinweis: Steht ein Handschalter nicht auf AUTO, folgt der Ausgang dem Schalter (axDOState zeigt das).
FUNCTION_BLOCK FB_Romod8DO EXTENDS FB_RomodBase
VAR_INPUT
    axDO      : ARRAY[1..8] OF BOOL;        // Sollzustand DO 1..8
    xRewrite  : BOOL;                       // Flanke: Ausgaenge erneut senden
    stConfig  : ST_Romod8DOCfg;             // schreiben mit Flanke xWriteConfig
END_VAR
VAR_OUTPUT
    axDOState     : ARRAY[1..8] OF BOOL;    // Istzustand (Bus oder Handschalter)
    axSwitchAuto  : ARRAY[1..8] OF BOOL;    // Schalter auf AUTO
    axSwitchManOn : ARRAY[1..8] OF BOOL;    // Schalter auf Hand EIN
    xManualActive : BOOL;                   // mindestens ein Schalter nicht auf AUTO
    stConfigActual: ST_Romod8DOCfg;         // im Modul gelesene Konfiguration
END_VAR
VAR
    fbCmd    : PAMB.FB_MbValue;
    fbState  : PAMB.FB_MbValue;
    fbSwitch : PAMB.FB_MbValue;
    wCmd     : WORD;
    wState   : WORD;
    wSwitch  : WORD;
END_VAR
uiTypeA := 5008;
uiTypeB := 5508;
CfgSet(4, 2135, WORD_TO_UINT(stConfig.wSafeMask));
CfgSet(5, 2121, WORD_TO_UINT(stConfig.wSafeState));
CfgSet(6, 1335, WORD_TO_UINT(stConfig.wLedMaskRed));
CfgSet(7, 1336, WORD_TO_UINT(stConfig.wLedMaskGreen));
CfgSet(8, 1341, WORD_TO_UINT(stConfig.wLedColorRed));
CfgSet(9, 1342, WORD_TO_UINT(stConfig.wLedColorGreen));
SUPER^();
stConfigActual.wSafeMask      := UINT_TO_WORD(CfgAct(4));
stConfigActual.wSafeState     := UINT_TO_WORD(CfgAct(5));
stConfigActual.wLedMaskRed    := UINT_TO_WORD(CfgAct(6));
stConfigActual.wLedMaskGreen  := UINT_TO_WORD(CfgAct(7));
stConfigActual.wLedColorRed   := UINT_TO_WORD(CfgAct(8));
stConfigActual.wLedColorGreen := UINT_TO_WORD(CfgAct(9));

wCmd := BitsToWord(pBits := ADR(axDO[1]), uiCount := 8);
fbCmd(itfMaster := itfMaster, xEnable := xEnable, anyValue := wCmd, byUnitId := byUnitId,
      uiAddress := RegAdr(121), eDataType := PAMB.E_MbDataType.WORD_,
      eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := xRewrite);

fbState(itfMaster := itfMaster, xEnable := xEnable, anyValue := wState, byUnitId := byUnitId,
        uiAddress := RegAdr(111), eDataType := PAMB.E_MbDataType.WORD_,
        eMode := PAMB.E_MbMode.READ_CYCLIC, tInterval := tInterval);
WordToBits(wValue := wState, pBits := ADR(axDOState[1]), uiCount := 8);

fbSwitch(itfMaster := itfMaster, xEnable := xEnable, anyValue := wSwitch, byUnitId := byUnitId,
         uiAddress := RegAdr(153), eDataType := PAMB.E_MbDataType.WORD_,
         eMode := PAMB.E_MbMode.READ_CYCLIC, tInterval := T#1S);
WordToBits(wValue := wSwitch, pBits := ADR(axSwitchAuto[1]), uiCount := 8);                       // Low-Byte
WordToBits(wValue := SHR(wSwitch, 8), pBits := ADR(axSwitchManOn[1]), uiCount := 8);              // High-Byte
xManualActive := fbSwitch.udiOkCount > 0 AND ((wSwitch AND 16#00FF) <> 16#00FF);

xError := xError OR (xEnable AND (fbCmd.xError OR fbState.xError OR fbSwitch.xError));
END_FUNCTION_BLOCK
