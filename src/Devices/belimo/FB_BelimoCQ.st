FUNCTION_BLOCK FB_BelimoCQ EXTENDS FB_BelimoCtrlBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_Belimo (Namespace PAMBB), benoetigt PA_Modbus (PAMB)
Baustein:		FB_BelimoCQ
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Belimo Zonenventil-Antrieb mit Modbus RTU: CQ24A-BAC, CV24A-BAC.
Grundlage: Belimo Modbus Interface Description "C..24A-BAC", V1.07.
Nur Register 1..6 im Betriebsbereich, kein Register 100.
Register 4 (Geraetetyp): Die Doku nennt keinen festen Wert fuer diese Reihe, deshalb ohne Typpruefung.
Zwangssteuerung: nur NONE, OPEN, CLOSE und MAX_POS aus E_BelimoOverride sind zulaessig.
Befehl: nur ADAPTION und SYNC aus E_BelimoCommand.
Register 105: Bit 8 interne Aktivitaet, Bit 10 Bus-Watchdog ausgeloest (= Stoerung).

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR_INPUT
    eOverride : E_BelimoOverride := E_BelimoOverride.NONE;
    eCommand  : E_BelimoCommand := E_BelimoCommand.NONE;
    stConfig  : ST_BelimoCqCfg;           // schreiben mit Flanke xWriteConfig
END_VAR
VAR_OUTPUT
    rRelPosition    : REAL;               // Stellung 0..100 % (Register 5)
    rAbsPosition    : REAL;               // Stellung in Grad (Register 6)
    xInternalActivity : BOOL;             // Register 105 Bit 8
    xBusWatchdog    : BOOL;               // Register 105 Bit 10
    stConfigActual  : ST_BelimoCqCfg;
END_VAR
VAR
    fbOp : PAMB.FB_MbValue;
    awOp : ARRAY[1..6] OF WORD;           // Register 1..6
END_VAR

// Geraeteparameter fuer die Basis (Typpruefung, Befehl, Stoermaske, Zwangssteuerung)
xSvcFrom100 := FALSE;
xCheckType  := FALSE;
xHasCommand := TRUE;
wFaultMask  := 16#0400;
uiOvrValue  := INT_TO_UINT(eOverride);
uiCmdValue  := INT_TO_UINT(eCommand);

// Konfigurationsliste: Index, Registernummer, Sollwert. Geschrieben wird nur auf Flanke xWriteConfig
CfgSet(1, 107, PctToReg(LIMIT(30.0, stConfig.rMax, 100.0)));
CfgSet(2, 109, PctToReg(stConfig.rBusFailPos));
CfgSet(3, 110, MIN(stConfig.uiWatchdog, 3600));

// Basis aufrufen (Service-Register, Konfigurationsablauf, gemeinsame Schreib- und Lesezugriffe)
SUPER^();

// Gelesene Ist-Konfiguration in Anwendereinheiten zurueckrechnen
stConfigActual.rMax        := UINT_TO_REAL(CfgAct(1)) * 0.01;
stConfigActual.rBusFailPos := UINT_TO_REAL(CfgAct(2)) * 0.01;
stConfigActual.uiWatchdog  := CfgAct(3);

// Register 1..6 lesen (zyklisch)
fbOp(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := awOp,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(1),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := tInterval);

// Rohwerte uebernehmen und skalieren
IF fbOp.udiOkCount > 0 THEN
    wTypeRaw := awOp[4]; xTypeRead := TRUE;
    rRelPosition := RegToPct(awOp[5]);
    rAbsPosition := RegU16(awOp[6], 0.01);
END_IF

// Einzelbits aus Register 105
xInternalActivity := (wMalfunction AND 16#0100) <> 0;
xBusWatchdog      := (wMalfunction AND 16#0400) <> 0;

// Sammelfehler: Kommunikationsfehler dieses Bausteins ergaenzen
xError := xError OR (xEnable AND fbOp.xError);

METHOD GetData : ST_BelimoValveData
// Prozessdaten fuer eine GVL
GetData := GetValveData();
GetData.uiOverride   := INT_TO_UINT(eOverride);
GetData.rRelPosition := rRelPosition;
END_METHOD
END_FUNCTION_BLOCK
