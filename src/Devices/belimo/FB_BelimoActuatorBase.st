FUNCTION_BLOCK FB_BelimoActuatorBase EXTENDS FB_BelimoBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_Belimo (Namespace PAMBB), benoetigt PA_Modbus (PAMB)
Baustein:		FB_BelimoActuatorBase
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Gemeinsame Basis der Belimo-Antriebe mit Modbus-Registersatz "Operation" (Register 1..13, 105).
Gilt fuer Luft-/Wasserantriebe ..24A-MOD, PR..-Antriebe, VAV-Compact und 2-Weg-EPIV.
Register 1 Sollwert (0..10000 = 0..100 %, bezogen auf Min..Max), 2 Zwangssteuerung, 3 Befehl,
4 Antriebstyp, 5 relative Stellung, 6 absolute Stellung, 9 Sensorwert 1, 13 analoger Sollwert,
105 Stoer- und Serviceinformation.
Bus-Watchdog: Ist Register 110 > 0, muss Sollwert oder Zwangssteuerung innerhalb dieser Zeit
erneut geschrieben werden. Dafuer tRefresh kleiner als den Watchdog setzen.
Der Sollwert laesst sich ueber stSigSetpoint aufbereiten (Kennlinie, Offset, Grenzwert, Filter, Softwarehand).

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung
1.1.0			27.12.2026		Jens Pasch (pAutomation.io)						Signalaufbereitung ergaenzt (ab PA_Modbus 1.1.0.0)

####################################################################################################################*)
VAR_INPUT
    rSetpoint   : REAL;                         // Sollwert 0..100 %
    eOverride   : E_BelimoOverride := E_BelimoOverride.NONE;
    eCommand    : E_BelimoCommand := E_BelimoCommand.NONE;
    xCommand    : BOOL;                         // Flanke: eCommand senden
    xRewrite    : BOOL;                         // Flanke: Sollwert und Zwangssteuerung erneut senden
    tRefresh    : TIME := T#0S;                 // zyklisch neu schreiben (Bus-Watchdog), 0 = nur bei Aenderung
    stSigSetpoint : PAMB.ST_MbAnaCfg;   // Aufbereitung des Sollwerts
END_VAR
VAR_OUTPUT
    rRelPosition    : REAL;                     // relative Stellung 0..100 %
    uiAbsPosition   : UINT;                     // absolute Stellung in Grad bzw. mm
    eActuatorType   : E_BelimoActuatorType;     // Register 4
    rAnalogSetpoint : REAL;                     // Sollwert bei analoger Ansteuerung 0..100 %
    wSensor1Raw     : WORD;                     // Rohwert Sensor 1 (Register 9)
    wMalfunction    : WORD;                     // Register 105 roh
    stMalfunction   : ST_BelimoMalfunction;
    xFaultActive    : BOOL;                     // blockiert, Bereich ueberschritten oder Watchdog
    rSetpointOut    : REAL;   // aufbereiteter Sollwert, geht an das Geraet
    xLimSetpoint    : BOOL;   // Grenzwert verletzt: Sollwert
    xOverrideActive : BOOL;   // mindestens ein Signal auf Softwarehand
END_VAR
VAR
    eTypeA     : E_BelimoActuatorType := E_BelimoActuatorType.AIR_WATER;   // setzt die Ableitung
    eTypeB     : E_BelimoActuatorType := E_BelimoActuatorType.AIR_WATER;   // zweiter zulaessiger Typ
    fbOp       : PAMB.FB_MbValue;
    awOp       : ARRAY[1..13] OF WORD;          // Register 1..13
    fbSet      : PAMB.FB_MbValue;
    fbOvr      : PAMB.FB_MbValue;
    fbCmd      : PAMB.FB_MbValue;
    fbMal      : PAMB.FB_MbValue;
    uiSetReg   : UINT;
    uiOvrReg   : UINT;
    uiCmdReg   : UINT;
    tonRefresh : TON;
    xRefresh   : BOOL;
    fbSigSetpoint : PAMB.FB_MbAnaSignal;
END_VAR

// Typpruefung ueber Register 4 (vor dem ersten Lesen gilt der Typ als passend)
xTypeOk := fbOp.udiOkCount = 0
           OR WORD_TO_INT(awOp[4]) = eTypeA OR WORD_TO_INT(awOp[4]) = eTypeB;
xFault := xFaultActive;

// Basis aufrufen (Service-Register, Konfigurationsablauf, gemeinsame Schreib- und Lesezugriffe)
SUPER^();

// Register 1..13 lesen (zyklisch)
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
    eActuatorType   := WORD_TO_INT(awOp[4]);
    rRelPosition    := RegToPct(awOp[5]);
    uiAbsPosition   := WORD_TO_UINT(awOp[6]);
    wSensor1Raw     := awOp[9];
    rAnalogSetpoint := RegToPct(awOp[13]);
END_IF

// zyklisches Neuschreiben fuer den Bus-Watchdog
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

// Zwangssteuerung als Registerwert
uiOvrReg := INT_TO_UINT(eOverride);

// Zwangssteuerung Register 2 schreiben (bei Aenderung)
fbOvr(
    itfMaster := itfMaster,
    xEnable   := xEnable AND xTypeOk,
    anyValue  := uiOvrReg,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(2),
    eDataType := PAMB.E_MbDataType.UINT_,
    eMode     := PAMB.E_MbMode.WRITE_ON_CHANGE,
    xExecute  := xRewrite);

// Befehl als Registerwert
uiCmdReg := INT_TO_UINT(eCommand);

// Befehl Register 3 schreiben (auf Flanke)
fbCmd(
    itfMaster := itfMaster,
    xEnable   := xEnable AND xTypeOk,
    anyValue  := uiCmdReg,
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

// Stoerbits einzeln auswerten (Bit 1, 2, 8, 9, 10)
stMalfunction.xTravelIncreased  := (wMalfunction AND 16#0002) <> 0;
stMalfunction.xCannotMove       := (wMalfunction AND 16#0004) <> 0;
stMalfunction.xInternalActivity := (wMalfunction AND 16#0100) <> 0;
stMalfunction.xGearDisengaged   := (wMalfunction AND 16#0200) <> 0;
stMalfunction.xBusWatchdog      := (wMalfunction AND 16#0400) <> 0;
xFaultActive := stMalfunction.xTravelIncreased OR stMalfunction.xCannotMove OR stMalfunction.xBusWatchdog;

// Sammelfehler: Kommunikationsfehler dieses Bausteins ergaenzen
xError := xError OR (xEnable AND (fbOp.xError OR fbSet.xError OR fbOvr.xError OR fbCmd.xError OR fbMal.xError));

METHOD PROTECTED Flow32 : REAL
// 32-Bit-Wert aus zwei Registern, niederwertiges Wort zuerst (Belimo: LSW first), Skalierung 0,001
VAR_INPUT
    wLow  : WORD;
    wHigh : WORD;
END_VAR
Flow32 := UDINT_TO_REAL(SHL(WORD_TO_UDINT(wHigh), 16) OR WORD_TO_UDINT(wLow)) * 0.001;
END_METHOD

METHOD PROTECTED SensorValue : REAL
// Sensorwert nach Fuehlertyp umrechnen: mV, Ohm, 0/1 oder Grad (0,1 Aufloesung).
// Temperaturen werden vorzeichenbehaftet ausgewertet, damit Werte unter 0 stimmen.
VAR_INPUT
    wRaw  : WORD;
    eType : E_BelimoSensorType;
END_VAR
IF wRaw = 16#FFFF THEN
    SensorValue := 0.0;
    RETURN;
END_IF
CASE eType OF
E_BelimoSensorType.PT1000_C, E_BelimoSensorType.NI1000_C, E_BelimoSensorType.NTC10K2_C,
E_BelimoSensorType.PT1000_F, E_BelimoSensorType.NI1000_F, E_BelimoSensorType.NTC10K2_F:
    SensorValue := INT_TO_REAL(WORD_TO_INT(wRaw)) * 0.1;
ELSE
    SensorValue := UINT_TO_REAL(WORD_TO_UINT(wRaw));
END_CASE
END_METHOD
END_FUNCTION_BLOCK
