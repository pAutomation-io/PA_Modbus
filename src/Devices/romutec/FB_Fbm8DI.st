FUNCTION_BLOCK FB_Fbm8DI EXTENDS FB_RomodBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_Romutec (Namespace PAMBR), benoetigt PA_Modbus (PAMB)
Baustein:		FB_Fbm8DI
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
romutec FBM-8DI (Modultyp 25508) und FBM-4DI (25507), Varianten .24 und .230.
Digitaleingaenge mit 32-Bit-Zaehlern, alles in einem Telegramm (R5501..R5517). Am FBM-4DI sind die Kanaele 5..8 ohne Funktion.
Das Aenderungsflag R5500 wird nicht gelesen, weil das Lesen es loescht.
Lampentest gibt es an den FBM-Modulen nicht, xLampTest ist ohne Wirkung.
Kopf an itfMaster: PAMB.FB_MbRtuMaster direkt oder PAMB.FB_MbTcpMaster ueber ein Gateway Modbus TCP/RTU.
Digitaleingaenge lassen sich ueber astDi aufbereiten (Negation, Verzoegerung, Softwarehand).

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			27.12.2026		Jens Pasch (pAutomation.io)						Erstellung
1.1.0			27.12.2026		Jens Pasch (pAutomation.io)						Signalaufbereitung ergaenzt (ab PA_Modbus 1.1.0.0)

####################################################################################################################*)
VAR_INPUT
    xResetCounters : BOOL;                      // Flanke: alle Zaehler auf 0
    stConfig       : ST_Fbm8DICfg;              // schreiben mit Flanke xWriteConfig
    astDi : ARRAY[1..8] OF PAMB.ST_MbBinCfg;   // Aufbereitung je DI: Negation, Verzoegerung, Softwarehand
END_VAR
VAR_OUTPUT
    axDI           : ARRAY[1..8] OF BOOL;       // DI 1..8
    audiCounter    : ARRAY[1..8] OF UDINT;      // Zaehler (nur DC-Signale, nicht nullspannungssicher)
    stConfigActual : ST_Fbm8DICfg;              // im Modul gelesene Konfiguration
    xOverrideActive : BOOL;   // mindestens ein Kanal auf Softwarehand
END_VAR
VAR
    fbRead   : PAMB.FB_MbValue;
    awRead   : ARRAY[0..16] OF WORD;            // R5501..R5517
    fbModCmd : PAMB.FB_MbValue;
    wModCmd  : WORD := 30;                      // R6: alle Zaehler auf 0
    uiCount  : UINT;
    uiN      : UINT;
    afbSigDi : ARRAY[1..8] OF PAMB.FB_MbBinSignal;
END_VAR

// Geraeteparameter fuer die Basis, kein Lampentest, Konfiguration mit FC 16 schreiben
uiTypeA   := 25508;
uiTypeB   := 25507;
uiLampReg := 0;
fbCfgWr.xForceMultiple := TRUE;

// Konfigurationsliste: Index, Registernummer, Sollwert. Geschrieben wird nur auf Flanke xWriteConfig
CfgSet(4, 1100, WORD_TO_UINT(stConfig.wInvert));
CfgSet(5, 1101, WORD_TO_UINT(stConfig.wDelayMask));
CfgSet(6, 1111, stConfig.uiDelayTime);

// Basis aufrufen (Typ, Firmware, Konfigurationsablauf)
SUPER^();

// Gelesene Ist-Konfiguration zurueckgeben
stConfigActual.wInvert     := UINT_TO_WORD(CfgAct(4));
stConfigActual.wDelayMask  := UINT_TO_WORD(CfgAct(5));
stConfigActual.uiDelayTime := CfgAct(6);

// Eingaenge und Zaehler als Block lesen
fbRead(
    itfMaster := itfMaster,
    xEnable   := xEnable AND xTypeOk,
    anyValue  := awRead,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(5501),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := tInterval);

// Eingaenge in Bits zerlegen, Zaehler 32 Bit mit unterem Wort zuerst. FBM-4DI hat nur 4 Kanaele
uiCount := SEL(uiModuleType = 25507, UINT#8, UINT#4);
WordToBits(wValue := awRead[0], pBits := ADR(axDI[1]), uiCount := uiCount);
FOR uiN := 1 TO uiCount DO
    audiCounter[uiN] := WORD_TO_UDINT(awRead[2 * uiN - 1]) + SHL(WORD_TO_UDINT(awRead[2 * uiN]), 16);
END_FOR

// Digitaleingaenge aufbereiten (Vorgabe: unveraendert)
xOverrideActive := FALSE;
FOR uiN := 1 TO uiCount DO
    afbSigDi[uiN](
        xIn   := axDI[uiN],
        stCfg := astDi[uiN],
        xOut  => axDI[uiN]);
    xOverrideActive := xOverrideActive OR afbSigDi[uiN].xManualActive;
END_FOR

// Zaehler zuruecksetzen: Befehl 30 an R6 (FC 06)
fbModCmd(
    itfMaster := itfMaster,
    xEnable   := xEnable AND xTypeOk,
    anyValue  := wModCmd,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(6),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.WRITE_TRIGGER,
    xExecute  := xResetCounters);

// Sammelfehler: Kommunikationsfehler dieses Bausteins ergaenzen
xError := xError OR (xEnable AND (fbRead.xError OR fbModCmd.xError));

// Liefert die Prozessdaten fuer GVL / Visualisierung
METHOD GetData : ST_Fbm8DIData
GetData.stStatus    := GetStatus();
GetData.axDI        := axDI;
GetData.audiCounter := audiCounter;
END_METHOD
END_FUNCTION_BLOCK
