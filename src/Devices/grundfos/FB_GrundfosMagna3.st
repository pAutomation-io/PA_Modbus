FUNCTION_BLOCK FB_GrundfosMagna3
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_Grundfos (Namespace PAMBG), benoetigt PA_Modbus (PAMB)
Baustein:		FB_GrundfosMagna3
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Grundfos MAGNA3 (Einzelpumpe) ueber CIM 200 (Modbus RTU) oder CIM 500 (Modbus TCP).
Grundlage: Grundfos-Funktionsprofil "Modbus for Grundfos pumps" (CIM/CIU 200 Modbus RTU,
CIM/CIU 500 Modbus TCP), 98367081 05.2025. Alle Bloecke sind Holding Register (FC 03/16).
Registernummern wie im Profil (00101 ...); Telegrammadresse = Nummer - 1 + iAddrOffset.
Geraetekennung: UnitFamily (00030) = 1, UnitType (00031) = 10.
Lesen:     00021..00037 CIM-Status, Geraetekennung, Softwarestand (alle 10 s),
           00201..00225 Pumpenstatus, 00301..00362 Messwerte (im Intervall tInterval).
Schreiben: 00101..00104 Steuerwort, Regelungsart, Betriebsart, Sollwert (bei Aenderung und
           zusaetzlich alle tRefresh, damit die Pumpe nach Spannungsausfall die Vorgaben wieder hat).
Mit xReadOnly := TRUE schreibt der Baustein nichts (nur Ueberwachung).
Werte, die die Pumpe nicht liefert (16#FFFF), stehen auf 0; Pruefung mit IsAvailable().
Sollwert und Messwerte lassen sich ueber stSig... aufbereiten (Kennlinie, Offset, Grenzwert, Filter, Softwarehand).

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung
1.1.0			27.12.2026		Jens Pasch (pAutomation.io)						Signalaufbereitung ergaenzt (ab PA_Modbus 1.1.0.0)

####################################################################################################################*)
VAR_INPUT
    itfMaster      : PAMB.I_MbMaster;               // Kopf (RTU oder TCP)
    xEnable        : BOOL := TRUE;
    byUnitId       : BYTE := 1;                     // Modbus-Adresse am CIM (Drehschalter bzw. Software-Adresse)
    tInterval      : TIME := T#1S;                  // Abfragezyklus Status und Messwerte
    iAddrOffset    : INT := 0;                      // Korrektur der Telegrammadresse, normal 0
    xReadOnly      : BOOL;                          // TRUE: nur lesen, nie schreiben
    // Vorgaben (wirken nur mit xRemote)
    xRemote        : BOOL;                          // Bus fuehrt die Pumpe (RemoteAccessReq); FALSE = Pumpe lokal
    xOn            : BOOL;                          // Pumpe ein (OnOffReq)
    eControlMode   : E_GfControlMode := E_GfControlMode.AUTOADAPT;
    eOperationMode : E_GfOperationMode := E_GfOperationMode.AUTO;
    rSetpoint      : REAL;                          // 0..100 %: geregelt % des Sollwertbereichs, ungeregelt % der Nennfrequenz
    xResetAlarm    : BOOL;                          // Flanke: Alarm quittieren
    tRefresh       : TIME := T#10S;                 // Vorgaben zusaetzlich zyklisch schreiben, T#0S = nur bei Aenderung
    stSigHead           : PAMB.ST_MbAnaCfg;   // Aufbereitung Foerderhoehe
    stSigFlow           : PAMB.ST_MbAnaCfg;   // Aufbereitung Volumenstrom
    stSigLiquidTemp     : PAMB.ST_MbAnaCfg;   // Aufbereitung Medientemperatur
    stSigRemotePressure : PAMB.ST_MbAnaCfg;   // Aufbereitung externer Drucksensor
    stSigRemoteTemp2    : PAMB.ST_MbAnaCfg;   // Aufbereitung externer Temperatursensor
    stSigDiffPressure   : PAMB.ST_MbAnaCfg;   // Aufbereitung Differenzdruck
    stSigSetpoint : PAMB.ST_MbAnaCfg;   // Aufbereitung Sollwert (Vorgabe zur Pumpe)
END_VAR
VAR_OUTPUT
    xOnline        : BOOL;                          // CIM antwortet
    xTypeOk        : BOOL;                          // Geraetekennung = MAGNA3
    xError         : BOOL;                          // Kommunikations- oder Typfehler
    xWriteError    : BOOL;                          // letzter Schreibauftrag mit Fehler
    uiUnitFamily   : UINT;                          // 00030, MAGNA3: 1
    uiUnitType     : UINT;                          // 00031, MAGNA3: 10
    uiUnitVersion  : UINT;                          // 00032
    // Status
    xRemoteActive  : BOOL;                          // Pumpe wird ueber den Bus gefuehrt
    xPumpOn        : BOOL;
    xRunning       : BOOL;                          // Pumpe dreht
    xAlarm         : BOOL;
    xWarning       : BOOL;
    xAtMaxSpeed    : BOOL;
    xAtMinSpeed    : BOOL;
    xAtMaxPower    : BOOL;
    xForcedToLocal : BOOL;                          // Pumpe ist lokal erzwungen (Bus wirkt nicht)
    uiControlSource: UINT;                          // 00225: 1 Display, 2 Bus, 3 GO-App, 4 Digitaleingang, 5 Aus-Taste
    eActControlMode   : E_GfControlMode;
    eActOperationMode : E_GfOperationMode;
    uiAlarmCode    : UINT;                          // 0 = kein Alarm (Codes siehe Grundfos-Profil)
    uiWarningCode  : UINT;                          // 0 = keine Warnung
    rProcessFeedback : REAL;                        // %
    eSensorUnit    : E_GfSensorUnit;                // Einheit des Rueckfuehrsensors
    rSetpointRangeMin : REAL;                       // % vom Sensor-Maximum (00215)
    rSetpointRangeMax : REAL;                       // % vom Sensor-Maximum (00216)
    // Messwerte (nicht verfuegbar = 0, siehe IsAvailable)
    rHead          : REAL;                          // bar      (00301)
    rFlow          : REAL;                          // m3/h     (00302, Schaetzwert)
    rRelPerformance: REAL;                          // %        (00303)
    rSpeed         : REAL;                          // 1/min    (00304)
    rFrequency     : REAL;                          // Hz       (00305)
    rActualSetpoint: REAL;                          // %        (00308)
    rMotorCurrent  : REAL;                          // A        (00309)
    rDcLinkVoltage : REAL;                          // V        (00310)
    rPower         : REAL;                          // W        (00312/00313)
    rRemotePressure: REAL;                          // bar      (00316, nur mit Drucksensor am Analogeingang)
    rElectronicTemp: REAL;                          // Grad C   (00321)
    rLiquidTemp    : REAL;                          // Grad C   (00322)
    uiSpecificEnergy : UINT;                        // Wh/m3    (00326)
    udiOperatingHours: UDINT;                       // h        (00327/00328)
    udiPoweredHours  : UDINT;                       // h        (00329/00330)
    udiEnergy      : UDINT;                         // kWh      (00332/00333)
    udiStarts      : UDINT;                         //          (00334/00335)
    rRemoteTemp2   : REAL;                          // Grad C   (00337, nur mit Temperatursensor)
    rUserSetpoint  : REAL;                          // %        (00338, eingestellter Sollwert)
    rDiffPressure  : REAL;                          // bar      (00339)
    rMaxFlowLimit  : REAL;                          // m3/h     (00345)
    udiHeatEnergy  : UDINT;                         // kWh      (00352/00353, Richtung 1)
    rHeatPower     : REAL;                          // W        (00354/00355)
    rHeatDiffTemp  : REAL;                          // K        (00356)
    rVolume        : REAL;                          // m3       (00357/00358, Richtung 1)
    udiHeatEnergy2 : UDINT;                         // kWh      (00359/00360, Richtung 2)
    rVolume2       : REAL;                          // m3       (00361/00362, Richtung 2)
    // Rohdaten
    awCim          : ARRAY[21..37] OF WORD;         // CIM-Status 00021..00037
    awStatus       : ARRAY[201..225] OF WORD;       // Pumpenstatus 00201..00225
    awData         : ARRAY[301..362] OF WORD;       // Messwerte 00301..00362
    xLimHead           : BOOL;   // Grenzwert verletzt: Foerderhoehe
    xLimFlow           : BOOL;   // Grenzwert verletzt: Volumenstrom
    xLimLiquidTemp     : BOOL;   // Grenzwert verletzt: Medientemperatur
    xLimRemotePressure : BOOL;   // Grenzwert verletzt: externer Drucksensor
    xLimRemoteTemp2    : BOOL;   // Grenzwert verletzt: externer Temperatursensor
    xLimDiffPressure   : BOOL;   // Grenzwert verletzt: Differenzdruck
    xOverrideActive    : BOOL;   // mindestens ein Signal auf Softwarehand
    rSetpointOut : REAL;   // aufbereiteter Sollwert, geht an die Pumpe
    xLimSetpoint : BOOL;   // Grenzwert verletzt: Sollwert
END_VAR
VAR
    fbCim      : PAMB.FB_MbValue;
    fbStatus   : PAMB.FB_MbValue;
    fbData     : PAMB.FB_MbValue;
    fbCtrl     : PAMB.FB_MbValue;
    awCtrl     : ARRAY[101..104] OF WORD;           // 00101..00104
    tpReset    : TP;
    tonRefresh : TON;
    xRefresh   : BOOL;
    rtOnline   : R_TRIG;
    wSt        : WORD;
    fbSigHead           : PAMB.FB_MbAnaSignal;
    fbSigFlow           : PAMB.FB_MbAnaSignal;
    fbSigLiquidTemp     : PAMB.FB_MbAnaSignal;
    fbSigRemotePressure : PAMB.FB_MbAnaSignal;
    fbSigRemoteTemp2    : PAMB.FB_MbAnaSignal;
    fbSigDiffPressure   : PAMB.FB_MbAnaSignal;
    fbSigSetpoint : PAMB.FB_MbAnaSignal;
END_VAR
VAR CONSTANT
    NA        : WORD := 16#FFFF;                    // "nicht verfuegbar"
    K_OFFSET  : REAL := 273.15;
END_VAR


// CIM-Status und Geraetekennung 00021..00037 lesen (alle 10 s)
fbCim(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := awCim,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(21),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := T#10S);

// Pumpenstatus 00201..00225 lesen (zyklisch)
fbStatus(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := awStatus,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(201),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := tInterval);

// Messwerte 00301..00362 lesen (zyklisch)
fbData(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := awData,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(301),
    eDataType := PAMB.E_MbDataType.WORD_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := tInterval);

// Online- und Typpruefung (MAGNA3: UnitFamily 1, UnitType 10)
xOnline       := xEnable AND fbCim.udiOkCount > 0 AND NOT fbCim.xError;
uiUnitFamily  := WORD_TO_UINT(awCim[30]);
uiUnitType    := WORD_TO_UINT(awCim[31]);
uiUnitVersion := WORD_TO_UINT(awCim[32]);
xTypeOk       := uiUnitFamily = 1 AND uiUnitType = 10;

// Sollwert aufbereiten (Vorgabe: unveraendert)
fbSigSetpoint(
    rIn         := rSetpoint,
    xValid      := TRUE,
    stCfg       := stSigSetpoint,
    rOut        => rSetpointOut,
    xLimitAlarm => xLimSetpoint);

// Steuerregister 00101..00104 zusammenstellen
// ResetAlarm 2 s halten, damit das Bit sicher geschrieben wird (passt zu AutoAckControlBits 0 und 1)
tpReset(IN := xResetAlarm, PT := T#2S);
awCtrl[101]   := 0;
awCtrl[101].0 := xRemote;                           // RemoteAccessReq
awCtrl[101].1 := xOn;                               // OnOffReq
awCtrl[101].2 := tpReset.Q;                         // ResetAlarm
awCtrl[102]   := UINT_TO_WORD(eControlMode);
awCtrl[103]   := UINT_TO_WORD(eOperationMode);
awCtrl[104]   := REAL_TO_WORD(LIMIT(0.0, rSetpointOut, 100.0) * 100.0);   // 0,01 %

// Zusaetzliches Schreiben: alle tRefresh und nach Wiederkehr der Verbindung
rtOnline(CLK := xOnline AND xTypeOk);
xRefresh := FALSE;
IF tRefresh > T#0S THEN
    tonRefresh(IN := NOT tonRefresh.Q, PT := tRefresh);
    xRefresh := tonRefresh.Q;
END_IF

// Steuerregister 00101..00104 schreiben (bei Aenderung, FC 16)
fbCtrl(
    itfMaster      := itfMaster,
    xEnable        := xEnable AND NOT xReadOnly AND xOnline AND xTypeOk,
    anyValue       := awCtrl,
    byUnitId       := byUnitId,
    uiAddress      := RegAdr(101),
    eDataType      := PAMB.E_MbDataType.WORD_,
    eMode          := PAMB.E_MbMode.WRITE_ON_CHANGE,
    xForceMultiple := TRUE,
    xExecute       := xRefresh OR rtOnline.Q);
xWriteError := fbCtrl.xError;

// Statusbits 00201 auswerten
wSt := awStatus[201];
xAtMaxPower    := wSt.5;
xRunning       := wSt.6;
xRemoteActive  := wSt.8;
xPumpOn        := wSt.9;
xAlarm         := wSt.10;
xWarning       := wSt.11;
xForcedToLocal := wSt.12;
xAtMaxSpeed    := wSt.13;
xAtMinSpeed    := wSt.15;

// Weitere Statusregister 00202..00225 uebernehmen und skalieren
rProcessFeedback  := Scale(awStatus[202], 0.01);
eActControlMode   := WORD_TO_UINT(awStatus[203]);
eActOperationMode := WORD_TO_UINT(awStatus[204]);
uiAlarmCode       := SEL(awStatus[205] = NA, WORD_TO_UINT(awStatus[205]), 0);
uiWarningCode     := SEL(awStatus[206] = NA, WORD_TO_UINT(awStatus[206]), 0);
eSensorUnit       := WORD_TO_UINT(awStatus[209]);
rSetpointRangeMin := Scale(awStatus[215], 0.01);
rSetpointRangeMax := Scale(awStatus[216], 0.01);
uiControlSource   := SEL(awStatus[225] = NA, WORD_TO_UINT(awStatus[225]), 0);

// Messwerte 00301..00362 uebernehmen und skalieren (Temperaturen von 0,01 K in Grad C)
rHead             := Scale(awData[301], 0.001);
rFlow             := Scale(awData[302], 0.1);
rRelPerformance   := Scale(awData[303], 0.01);
rSpeed            := Scale(awData[304], 1.0);
rFrequency        := Scale(awData[305], 0.1);
rActualSetpoint   := Scale(awData[308], 0.01);
rMotorCurrent     := Scale(awData[309], 0.1);
rDcLinkVoltage    := Scale(awData[310], 0.1);
rPower            := UDINT_TO_REAL(U32(312));
rRemotePressure   := Scale(awData[316], 0.001);
rElectronicTemp   := Temp(awData[321]);
rLiquidTemp       := Temp(awData[322]);
uiSpecificEnergy  := SEL(awData[326] = NA, WORD_TO_UINT(awData[326]), 0);
udiOperatingHours := U32(327);
udiPoweredHours   := U32(329);
udiEnergy         := U32(332);
udiStarts         := U32(334);
rRemoteTemp2      := Temp(awData[337]);
rUserSetpoint     := Scale(awData[338], 0.01);
rDiffPressure     := Scale(awData[339], 0.001);
rMaxFlowLimit     := Scale(awData[345], 0.1);
udiHeatEnergy     := U32(352);
rHeatPower        := UDINT_TO_REAL(U32(354));
rHeatDiffTemp     := Scale(awData[356], 0.01);
rVolume           := UDINT_TO_REAL(U32(357)) * 0.01;
udiHeatEnergy2    := U32(359);
rVolume2          := UDINT_TO_REAL(U32(361)) * 0.01;

// Messwerte aufbereiten (Vorgabe: unveraendert)
fbSigHead(
    rIn         := rHead,
    xValid      := xOnline AND xTypeOk AND IsAvailable(301),
    stCfg       := stSigHead,
    rOut        => rHead,
    xLimitAlarm => xLimHead);
fbSigFlow(
    rIn         := rFlow,
    xValid      := xOnline AND xTypeOk AND IsAvailable(302),
    stCfg       := stSigFlow,
    rOut        => rFlow,
    xLimitAlarm => xLimFlow);
fbSigLiquidTemp(
    rIn         := rLiquidTemp,
    xValid      := xOnline AND xTypeOk AND IsAvailable(322),
    stCfg       := stSigLiquidTemp,
    rOut        => rLiquidTemp,
    xLimitAlarm => xLimLiquidTemp);
fbSigRemotePressure(
    rIn         := rRemotePressure,
    xValid      := xOnline AND xTypeOk AND IsAvailable(316),
    stCfg       := stSigRemotePressure,
    rOut        => rRemotePressure,
    xLimitAlarm => xLimRemotePressure);
fbSigRemoteTemp2(
    rIn         := rRemoteTemp2,
    xValid      := xOnline AND xTypeOk AND IsAvailable(337),
    stCfg       := stSigRemoteTemp2,
    rOut        => rRemoteTemp2,
    xLimitAlarm => xLimRemoteTemp2);
fbSigDiffPressure(
    rIn         := rDiffPressure,
    xValid      := xOnline AND xTypeOk AND IsAvailable(339),
    stCfg       := stSigDiffPressure,
    rOut        => rDiffPressure,
    xLimitAlarm => xLimDiffPressure);
xOverrideActive := fbSigSetpoint.xManualActive
                   OR fbSigHead.xManualActive
                   OR fbSigFlow.xManualActive
                   OR fbSigLiquidTemp.xManualActive
                   OR fbSigRemotePressure.xManualActive
                   OR fbSigRemoteTemp2.xManualActive
                   OR fbSigDiffPressure.xManualActive;

// Sammelfehler: Kommunikationsfehler oder falscher Geraetetyp
xError := xEnable AND (fbCim.xError OR fbStatus.xError OR fbData.xError
                       OR (fbCim.udiOkCount > 0 AND NOT xTypeOk));

METHOD GetData : ST_GfMagna3Data
// Prozessabbild fuer GVL / Visualisierung
GetData.xOnline        := xOnline;
GetData.xTypeOk        := xTypeOk;
GetData.xError         := xError;
GetData.xRemote        := xRemoteActive;
GetData.xOn            := xPumpOn;
GetData.xRunning       := xRunning;
GetData.xAlarm         := xAlarm;
GetData.xWarning       := xWarning;
GetData.xAtMaxSpeed    := xAtMaxSpeed;
GetData.xAtMinSpeed    := xAtMinSpeed;
GetData.xAtMaxPower    := xAtMaxPower;
GetData.eControlMode   := eActControlMode;
GetData.eOperationMode := eActOperationMode;
GetData.uiAlarmCode    := uiAlarmCode;
GetData.uiWarningCode  := uiWarningCode;
GetData.rProcessFeedback := rProcessFeedback;
GetData.rActualSetpoint  := rActualSetpoint;
GetData.rHead          := rHead;
GetData.rDiffPressure  := rDiffPressure;
GetData.rFlow          := rFlow;
GetData.rRelPerformance:= rRelPerformance;
GetData.rSpeed         := rSpeed;
GetData.rFrequency     := rFrequency;
GetData.rMotorCurrent  := rMotorCurrent;
GetData.rUserSetpoint  := rUserSetpoint;
GetData.rPower         := rPower;
GetData.rLiquidTemp    := rLiquidTemp;
GetData.rRemotePressure:= rRemotePressure;
GetData.rRemoteTemp2   := rRemoteTemp2;
GetData.rHeatPower     := rHeatPower;
GetData.rHeatDiffTemp  := rHeatDiffTemp;
GetData.udiEnergy      := udiEnergy;
GetData.udiHeatEnergy  := udiHeatEnergy;
GetData.udiHeatEnergy2 := udiHeatEnergy2;
GetData.xForcedToLocal := xForcedToLocal;
GetData.udiOperatingHours := udiOperatingHours;
GetData.udiPoweredHours   := udiPoweredHours;
GetData.udiStarts      := udiStarts;
GetData.rVolume        := rVolume;
GetData.uiSpecificEnergy := uiSpecificEnergy;
END_METHOD

METHOD IsAvailable : BOOL
// TRUE, wenn die Pumpe fuer das Register einen Wert liefert (nicht 16#FFFF)
VAR_INPUT
    uiReg : UINT;      // Registernummer laut Profil, z. B. 322
END_VAR
IF uiReg >= 201 AND uiReg <= 225 THEN
    IsAvailable := awStatus[uiReg] <> NA;
ELSIF uiReg >= 301 AND uiReg <= 362 THEN
    IsAvailable := awData[uiReg] <> NA;
END_IF
END_METHOD

METHOD PRIVATE RegAdr : UINT
// Telegrammadresse aus der Registernummer des Profils
VAR_INPUT
    uiReg : UINT;
END_VAR
RegAdr := INT_TO_UINT(UINT_TO_INT(uiReg) - 1 + iAddrOffset);
END_METHOD

METHOD PRIVATE Scale : REAL
// 16-Bit-Wert skalieren, 16#FFFF -> 0
VAR_INPUT
    wRaw   : WORD;
    rFactor: REAL;
END_VAR
IF wRaw = NA THEN
    Scale := 0.0;
ELSE
    Scale := WORD_TO_REAL(wRaw) * rFactor;
END_IF
END_METHOD

METHOD PRIVATE Temp : REAL
// Temperatur 0,01 K -> Grad C, 16#FFFF -> 0
VAR_INPUT
    wRaw : WORD;
END_VAR
IF wRaw = NA THEN
    Temp := 0.0;
ELSE
    Temp := WORD_TO_REAL(wRaw) * 0.01 - K_OFFSET;
END_IF
END_METHOD

METHOD PRIVATE U32 : UDINT
// 32-Bit-Wert aus HI (uiReg) und LO (uiReg + 1), nicht verfuegbar -> 0
VAR_INPUT
    uiReg : UINT;      // Register mit dem HI-Wort
END_VAR
IF awData[uiReg] = NA AND awData[uiReg + 1] = NA THEN
    U32 := 0;
ELSE
    U32 := SHL(WORD_TO_UDINT(awData[uiReg]), 16) OR WORD_TO_UDINT(awData[uiReg + 1]);
END_IF
END_METHOD
END_FUNCTION_BLOCK
