FUNCTION_BLOCK FB_Romod16DI EXTENDS FB_RomodBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_Romutec (Namespace PAMBR), benoetigt PA_Modbus (PAMB)
Baustein:		FB_Romod16DI
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
romod 16DI (Modultyp 5116): 16 Digitaleingaenge, optional 32-Bit-Zaehler.
R101 Zustand DI (einzeln lesen), R10051..R10082 Zaehler 32 Bit (max. 8 Werte je Telegramm).
Kanaele lassen sich in der Steuerung ueber astDi aufbereiten (Negation, Verzoegerung, Softwarehand).

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung
1.1.0			27.12.2026		Jens Pasch (pAutomation.io)						Signalaufbereitung ergaenzt (ab PA_Modbus 1.1.0.0)

####################################################################################################################*)
VAR_INPUT
    xReadCounters     : BOOL;                                   // Zaehler mitlesen
    tCounterInterval  : TIME := T#1S;
    eCounterByteOrder : PAMB.E_MbByteOrder := PAMB.E_MbByteOrder.BIG_ENDIAN;  // Wortfolge der Zaehler, ggf. anpassen
    stConfig          : ST_Romod16DICfg;                        // schreiben mit Flanke xWriteConfig
    astDi : ARRAY[1..16] OF PAMB.ST_MbBinCfg;   // Aufbereitung je DI: Negation, Verzoegerung, Softwarehand
END_VAR
VAR_OUTPUT
    axDI        : ARRAY[1..16] OF BOOL;     // DI 1..16
    wDI         : WORD;                     // Rohwert R101
    audiCounter : ARRAY[1..16] OF UDINT;    // Zaehler DI 1..16 (Rohwert, nur DC-Signale)
    stConfigActual : ST_Romod16DICfg;       // im Modul gelesene Konfiguration
    xOverrideActive : BOOL;   // mindestens ein Kanal auf Softwarehand
END_VAR
VAR
    fbDI    : PAMB.FB_MbValue;
    fbCnt1  : PAMB.FB_MbValue;
    fbCnt2  : PAMB.FB_MbValue;
    audiCnt1 : ARRAY[1..8] OF UDINT;
    audiCnt2 : ARRAY[1..8] OF UDINT;
    i : INT;
    afbSigDi : ARRAY[1..16] OF PAMB.FB_MbBinSignal;
END_VAR

// Geraeteparameter fuer die Basis (erwarteter Modultyp)
uiTypeA := 5116;
uiTypeB := 5116;

// Konfigurationsliste: Index, Registernummer, Sollwert. Geschrieben wird nur auf Flanke xWriteConfig
CfgSet(4,  1100, WORD_TO_UINT(stConfig.wInvert));
CfgSet(5,  1101, WORD_TO_UINT(stConfig.wDelayMask));
CfgSet(6,  1111, stConfig.uiDelayTime);
CfgSet(7,  1235, WORD_TO_UINT(stConfig.wLedMaskRed));
CfgSet(8,  1236, WORD_TO_UINT(stConfig.wLedMaskGreen));
CfgSet(9,  1241, WORD_TO_UINT(stConfig.wLedColorRed));
CfgSet(10, 1242, WORD_TO_UINT(stConfig.wLedColorGreen));
FOR i := 1 TO 16 DO
    CfgSet(INT_TO_UINT(10 + i), INT_TO_UINT(10200 + i), stConfig.auiPrescaler[i]);
END_FOR

// Basis aufrufen (Typ, Firmware, Lampentest, Konfigurationsablauf)
SUPER^();

// Gelesene Ist-Konfiguration zurueckgeben
stConfigActual.wInvert        := UINT_TO_WORD(CfgAct(4));
stConfigActual.wDelayMask     := UINT_TO_WORD(CfgAct(5));
stConfigActual.uiDelayTime    := CfgAct(6);
stConfigActual.wLedMaskRed    := UINT_TO_WORD(CfgAct(7));
stConfigActual.wLedMaskGreen  := UINT_TO_WORD(CfgAct(8));
stConfigActual.wLedColorRed   := UINT_TO_WORD(CfgAct(9));
stConfigActual.wLedColorGreen := UINT_TO_WORD(CfgAct(10));
FOR i := 1 TO 16 DO
    stConfigActual.auiPrescaler[i] := CfgAct(INT_TO_UINT(10 + i));
END_FOR

// Digitaleingaenge R101 lesen (zyklisch) und in Bits zerlegen
fbDI(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := wDI,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(101),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := tInterval);
WordToBits(wValue := wDI, pBits := ADR(axDI[1]), uiCount := 16);

// Digitaleingaenge aufbereiten (Vorgabe: unveraendert)
xOverrideActive := FALSE;
FOR i := 1 TO 16 DO
    afbSigDi[i](
        xIn   := axDI[i],
        stCfg := astDi[i],
        xOut  => axDI[i]);
    xOverrideActive := xOverrideActive OR afbSigDi[i].xManualActive;
END_FOR

// Zaehler DI 1..8 lesen (R10051 ff., nur bei xReadCounters)
fbCnt1(
    itfMaster  := itfMaster,
    xEnable    := xEnable AND xReadCounters,
    anyValue   := audiCnt1,
    byUnitId   := byUnitId,
    uiAddress  := RegAdr(10051),
    eDataType  := PAMB.E_MbDataType.UDINT_,
    eByteOrder := eCounterByteOrder,
    eMode      := PAMB.E_MbMode.READ_CYCLIC,
    tInterval  := tCounterInterval);

// Zaehler DI 9..16 lesen (R10067 ff., nur bei xReadCounters)
fbCnt2(
    itfMaster  := itfMaster,
    xEnable    := xEnable AND xReadCounters,
    anyValue   := audiCnt2,
    byUnitId   := byUnitId,
    uiAddress  := RegAdr(10067),
    eDataType  := PAMB.E_MbDataType.UDINT_,
    eByteOrder := eCounterByteOrder,
    eMode      := PAMB.E_MbMode.READ_CYCLIC,
    tInterval  := tCounterInterval);

// Zaehlerwerte in ein Ausgangsarray uebernehmen
FOR i := 1 TO 8 DO
    audiCounter[i]     := audiCnt1[i];
    audiCounter[i + 8] := audiCnt2[i];
END_FOR

// Sammelfehler: Kommunikationsfehler dieses Bausteins ergaenzen
xError := xError OR (xEnable AND (fbDI.xError OR fbCnt1.xError OR fbCnt2.xError));
END_FUNCTION_BLOCK
