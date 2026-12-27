FUNCTION_BLOCK FB_BelimoCtrlBase EXTENDS FB_BelimoBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_Belimo (Namespace PAMBB), benoetigt PA_Modbus (PAMB)
Baustein:		FB_BelimoCtrlBase
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Basis der Belimo-Geraete mit Registersatz "Firmware 4 / BAC" (2-Weg-EPIV FW 4.x, 6-Weg-EPIV,
Energy Valve, CQ24A-BAC, VAV-Universal VRU). Diese Geraete haben eigene Belegungen ab
Register 5, deshalb liest jede Ableitung ihren Prozessblock selbst.
Gemeinsam: Register 1 Sollwert (0..10000 = 0..100 %), 2 Zwangssteuerung, 3 Befehl (optional),
4 Geraetetyp, 105 Stoer- und Serviceinformation.
Die Ableitung setzt vor SUPER^(): uiOvrValue, uiCmdValue, xHasCommand, wFaultMask, eTypeA/B,
xCheckType, xSvcFrom100. Nach dem eigenen Lesen traegt sie wTypeRaw und xTypeRead ein.
Bus-Watchdog: Sollwert oder Zwangssteuerung muessen innerhalb Register 110 erneut geschrieben
werden. Dafuer tRefresh kleiner als den Watchdog setzen.
Der Sollwert laesst sich ueber stSigSetpoint aufbereiten (Kennlinie, Offset, Grenzwert, Filter, Softwarehand).

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung
1.1.0			27.12.2026		Jens Pasch (pAutomation.io)						Signalaufbereitung ergaenzt (ab PA_Modbus 1.1.0.0)

####################################################################################################################*)
VAR_INPUT
    rSetpoint : REAL;                   // Sollwert 0..100 %
    xCommand  : BOOL;                   // Flanke: Befehl (eCommand der Ableitung) senden
    xRewrite  : BOOL;                   // Flanke: Sollwert und Zwangssteuerung erneut senden
    tRefresh  : TIME := T#0S;           // zyklisch neu schreiben (Bus-Watchdog), 0 = nur bei Aenderung
    stSigSetpoint : PAMB.ST_MbAnaCfg;   // Aufbereitung des Sollwerts
END_VAR
VAR_OUTPUT
    wMalfunction : WORD;                // Register 105 roh, Bitbelegung je Geraet (siehe Ableitung)
    xFaultActive : BOOL;                // ein Bit aus wFaultMask ist gesetzt
    rSetpointOut    : REAL;   // aufbereiteter Sollwert, geht an das Geraet
    xLimSetpoint    : BOOL;   // Grenzwert verletzt: Sollwert
    xOverrideActive : BOOL;   // mindestens ein Signal auf Softwarehand
END_VAR
VAR
    eTypeA      : E_BelimoActuatorType := E_BelimoActuatorType.VAV_EPIV;
    eTypeB      : E_BelimoActuatorType := E_BelimoActuatorType.VAV_EPIV;
    xCheckType  : BOOL := TRUE;         // FALSE: Register 4 nicht pruefen
    wTypeRaw    : WORD;                 // Register 4, traegt die Ableitung ein
    xTypeRead   : BOOL;                 // Register 4 wurde gelesen
    uiOvrValue  : UINT;                 // Zwangssteuerung, setzt die Ableitung aus ihrem Enum
    uiCmdValue  : UINT;                 // Befehl, setzt die Ableitung aus ihrem Enum
    xHasCommand : BOOL := TRUE;         // FALSE: Geraet hat kein Register 3
    wFaultMask  : WORD;                 // Bits aus Register 105, die als Stoerung gelten
    fbSet       : PAMB.FB_MbValue;
    fbOvr       : PAMB.FB_MbValue;
    fbCmd       : PAMB.FB_MbValue;
    fbMal       : PAMB.FB_MbValue;
    uiSetReg    : UINT;
    tonRefresh  : TON;
    xRefresh    : BOOL;
    fbSigSetpoint : PAMB.FB_MbAnaSignal;
END_VAR

// Typpruefung ueber Register 4 (bis zum ersten Lesen gilt der Typ als passend)
xTypeOk := NOT xCheckType OR NOT xTypeRead
           OR WORD_TO_INT(wTypeRaw) = eTypeA OR WORD_TO_INT(wTypeRaw) = eTypeB;
xFault := xFaultActive;

// Basis aufrufen (Service-Register, Konfigurationsablauf, gemeinsame Schreib- und Lesezugriffe)
SUPER^();

// Zyklisches Neuschreiben fuer den Bus-Watchdog (tRefresh = 0: nur bei Aenderung)
tonRefresh(IN := tRefresh > T#0S AND NOT tonRefresh.Q, PT := tRefresh);
xRefresh := tonRefresh.Q;

// Sollwert aufbereiten (Vorgabe: unveraendert)
fbSigSetpoint(
    rIn         := rSetpoint,
    xValid      := TRUE,
    stCfg       := stSigSetpoint,
    rOut        => rSetpointOut,
    xLimitAlarm => xLimSetpoint);
xOverrideActive := fbSigSetpoint.xManualActive;

// Sollwert 0..100 % in Registerwert 0..10000
uiSetReg := PctToReg(rSetpointOut);

// Sollwert Register 1 schreiben (bei Aenderung)
fbSet(
    itfMaster := itfMaster,
    xEnable   := xEnable AND xTypeOk,
    anyValue  := uiSetReg,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(1),
    eDataType := PAMB.E_MbDataType.UINT_,
    eMode     := PAMB.E_MbMode.WRITE_ON_CHANGE,
    xExecute  := xRewrite OR xRefresh);

// Zwangssteuerung Register 2 schreiben (bei Aenderung)
fbOvr(
    itfMaster := itfMaster,
    xEnable   := xEnable AND xTypeOk,
    anyValue  := uiOvrValue,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(2),
    eDataType := PAMB.E_MbDataType.UINT_,
    eMode     := PAMB.E_MbMode.WRITE_ON_CHANGE,
    xExecute  := xRewrite);

// Befehl Register 3 schreiben (auf Flanke)
fbCmd(
    itfMaster := itfMaster,
    xEnable   := xEnable AND xTypeOk AND xHasCommand,
    anyValue  := uiCmdValue,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(3),
    eDataType := PAMB.E_MbDataType.UINT_,
    eMode     := PAMB.E_MbMode.WRITE_TRIGGER,
    xExecute  := xCommand);

// Stoer- und Serviceinformation Register 105 lesen (zyklisch)
fbMal(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := wMalfunction,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(105),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := T#2S);
IF wMalfunction = 16#FFFF THEN
    wMalfunction := 0;
END_IF

// Stoerung, wenn ein Bit der geraetespezifischen Maske gesetzt ist
xFaultActive := (wMalfunction AND wFaultMask) <> 0;

// Sammelfehler: Kommunikationsfehler dieses Bausteins ergaenzen
xError := xError OR (xEnable AND (fbSet.xError OR fbOvr.xError
                     OR (xHasCommand AND fbCmd.xError) OR fbMal.xError));

METHOD GetValveData : ST_BelimoValveData
// Prozessdaten fuer eine GVL (gemeinsamer Teil, die Ableitung ergaenzt Stellung und Durchfluss)
GetValveData.stStatus     := GetStatus();
GetValveData.rSetpoint    := rSetpoint;
GetValveData.wMalfunction := wMalfunction;
GetValveData.xFaultActive := xFaultActive;
END_METHOD
END_FUNCTION_BLOCK
