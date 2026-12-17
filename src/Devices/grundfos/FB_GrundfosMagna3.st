// Grundfos MAGNA3 (Einzelpumpe) ueber CIM 200 (Modbus RTU) oder CIM 500 (Modbus TCP).
// Registerbelegung nach Grundfos-Funktionsprofil "Modbus for Grundfos pumps"
// (CIM/CIU 200 Modbus RTU, CIM/CIU 500 Modbus TCP). Alle Bloecke sind Holding Register (FC 03/16).
// Registernummern wie im Profil (00101 ...); Telegrammadresse = Nummer - 1 + iAddrOffset.
//
// Lesen:     00021..00032 CIM-Status und Geraetekennung (alle 10 s)
//            00201..00211 Pumpenstatus, 00301..00356 Messwerte (im Intervall tInterval)
// Schreiben: 00101..00104 Steuerwort, Regelungsart, Betriebsart, Sollwert (bei Aenderung
//            und zusaetzlich alle tRefresh, damit die Pumpe nach Spannungsausfall die Vorgaben wieder hat)
// Mit xReadOnly := TRUE schreibt der Baustein nichts (nur Ueberwachung).
FUNCTION_BLOCK FB_GrundfosMagna3
VAR_INPUT
    itfMaster      : PAMB.I_MbMaster;               // Kopf (RTU oder TCP)
    xEnable        : BOOL := TRUE;
    byUnitId       : BYTE := 1;                     // Modbus-Adresse am CIM (Drehschalter bzw. Software-Adresse)
    tInterval      : TIME := T#1S;                  // Abfragezyklus Status und Messwerte
    iAddrOffset    : INT := 0;                      // = CIM-Register 00002 RegisterOffset, falls dort gesetzt
    xReadOnly      : BOOL;                          // TRUE: nur lesen, nie schreiben
    // Vorgaben (wirken nur mit xRemote)
    xRemote        : BOOL;                          // Bus fuehrt die Pumpe (RemoteAccessReq); FALSE = Pumpe lokal
    xOn            : BOOL;                          // Pumpe ein (OnOffReq)
    eControlMode   : E_GfControlMode := E_GfControlMode.AUTOADAPT;
    eOperationMode : E_GfOperationMode := E_GfOperationMode.AUTO;
    rSetpoint      : REAL;                          // 0..100 % des Sollwertbereichs (Konstantdrehzahl: % Drehzahl)
    xResetAlarm    : BOOL;                          // Flanke: Alarm quittieren
    tRefresh       : TIME := T#10S;                 // Vorgaben zusaetzlich zyklisch schreiben, T#0S = nur bei Aenderung
END_VAR
VAR_OUTPUT
    xOnline        : BOOL;                          // CIM antwortet
    xTypeOk        : BOOL;                          // Geraetekennung = MAGNA3
    xError         : BOOL;                          // Kommunikations- oder Typfehler
    xWriteError    : BOOL;                          // letzter Schreibauftrag mit Fehler
    xWriteAccess   : BOOL;                          // CIM erlaubt Schreiben (00029 Bit 1, PIN-Schutz)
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
    eActControlMode   : E_GfControlMode;
    eActOperationMode : E_GfOperationMode;
    uiAlarmCode    : UINT;                          // 0 = kein Alarm (Codes siehe Grundfos-Profil)
    uiWarningCode  : UINT;                          // 0 = keine Warnung
    rProcessFeedback : REAL;                        // %
    eSensorUnit    : E_GfSensorUnit;                // Einheit des Rueckfuehrsensors
    // Messwerte (nicht verfuegbar = 0, siehe IsAvailable)
    rHead          : REAL;                          // bar      (00301)
    rFlow          : REAL;                          // m3/h     (00302, Schaetzwert)
    rRelPerformance: REAL;                          // %        (00303)
    rSpeed         : REAL;                          // 1/min    (00304)
    rFrequency     : REAL;                          // Hz       (00305)
    rActualSetpoint: REAL;                          // %        (00308)
    rMotorCurrent  : REAL;                          // A        (00309)
    rMotorVoltage  : REAL;                          // V        (00311)
    rPower         : REAL;                          // W        (00312/00313)
    rRemoteTemp    : REAL;                          // Grad C   (00320)
    rLiquidTemp    : REAL;                          // Grad C   (00322)
    uiSpecificEnergy : UINT;                        // Wh/m3    (00326)
    udiOperatingHours: UDINT;                       // h        (00327/00328)
    udiPoweredHours  : UDINT;                       // h        (00329/00330)
    udiEnergy      : UDINT;                         // kWh      (00332/00333)
    udiStarts      : UDINT;                         //          (00334/00335)
    rVolume        : REAL;                          // m3       (00336)
    rRemoteTemp2   : REAL;                          // Grad C   (00337)
    rDiffPressure  : REAL;                          // bar      (00339)
    udiHeatEnergy  : UDINT;                         // kWh      (00352/00353)
    rHeatPower     : REAL;                          // W        (00354/00355)
    rHeatDiffTemp  : REAL;                          // K        (00356)
    // Rohdaten
    awCim          : ARRAY[21..32] OF WORD;         // CIM-Status 00021..00032
    awStatus       : ARRAY[201..211] OF WORD;       // Pumpenstatus 00201..00211
    awData         : ARRAY[301..356] OF WORD;       // Messwerte 00301..00356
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
END_VAR
VAR CONSTANT
    NA        : WORD := 16#FFFF;                    // "nicht verfuegbar"
    K_OFFSET  : REAL := 273.15;
END_VAR

// ---- Lesen ----
fbCim(itfMaster := itfMaster, xEnable := xEnable, anyValue := awCim, byUnitId := byUnitId,
      uiAddress := RegAdr(21), eDataType := PAMB.E_MbDataType.WORD_,
      eMode := PAMB.E_MbMode.READ_CYCLIC, tInterval := T#10S);
fbStatus(itfMaster := itfMaster, xEnable := xEnable, anyValue := awStatus, byUnitId := byUnitId,
         uiAddress := RegAdr(201), eDataType := PAMB.E_MbDataType.WORD_,
         eMode := PAMB.E_MbMode.READ_CYCLIC, tInterval := tInterval);
fbData(itfMaster := itfMaster, xEnable := xEnable, anyValue := awData, byUnitId := byUnitId,
       uiAddress := RegAdr(301), eDataType := PAMB.E_MbDataType.WORD_,
       eMode := PAMB.E_MbMode.READ_CYCLIC, tInterval := tInterval);

xOnline := xEnable AND fbCim.udiOkCount > 0 AND NOT fbCim.xError;
uiUnitFamily  := WORD_TO_UINT(awCim[30]);
uiUnitType    := WORD_TO_UINT(awCim[31]);
uiUnitVersion := WORD_TO_UINT(awCim[32]);
xTypeOk := uiUnitFamily = 1 AND uiUnitType = 10;
xWriteAccess := awCim[29].1;

// ---- Schreiben ----
tpReset(IN := xResetAlarm, PT := T#2S);             // Bit so lange halten, bis es sicher geschrieben ist
awCtrl[101] := 0;
awCtrl[101].0 := xRemote;
awCtrl[101].1 := xOn;
awCtrl[101].2 := tpReset.Q;
awCtrl[102] := UINT_TO_WORD(eControlMode);
awCtrl[103] := UINT_TO_WORD(eOperationMode);
awCtrl[104] := REAL_TO_WORD(LIMIT(0.0, rSetpoint, 100.0) * 100.0);

rtOnline(CLK := xOnline AND xTypeOk);
xRefresh := FALSE;
IF tRefresh > T#0S THEN
    tonRefresh(IN := NOT tonRefresh.Q, PT := tRefresh);
    xRefresh := tonRefresh.Q;
END_IF
fbCtrl(itfMaster := itfMaster, xEnable := xEnable AND NOT xReadOnly AND xOnline AND xTypeOk,
       anyValue := awCtrl, byUnitId := byUnitId,
       uiAddress := RegAdr(101), eDataType := PAMB.E_MbDataType.WORD_,
       eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xForceMultiple := TRUE,
       xExecute := xRefresh OR rtOnline.Q);
xWriteError := fbCtrl.xError;

// ---- Status 00201..00211 ----
wSt := awStatus[201];
xAtMaxPower   := wSt.5;
xRunning      := wSt.6;
xRemoteActive := wSt.8;
xPumpOn       := wSt.9;
xAlarm        := wSt.10;
xWarning      := wSt.11;
xAtMaxSpeed   := wSt.13;
xAtMinSpeed   := wSt.15;
rProcessFeedback  := Scale(awStatus[202], 0.01);
eActControlMode   := WORD_TO_UINT(awStatus[203]);
eActOperationMode := WORD_TO_UINT(awStatus[204]);
uiAlarmCode   := SEL(awStatus[205] = NA, WORD_TO_UINT(awStatus[205]), 0);
uiWarningCode := SEL(awStatus[206] = NA, WORD_TO_UINT(awStatus[206]), 0);
eSensorUnit   := WORD_TO_UINT(awStatus[209]);

// ---- Messwerte 00301..00356 ----
rHead           := Scale(awData[301], 0.001);
rFlow           := Scale(awData[302], 0.1);
rRelPerformance := Scale(awData[303], 0.01);
rSpeed          := Scale(awData[304], 1.0);
rFrequency      := Scale(awData[305], 0.1);
rActualSetpoint := Scale(awData[308], 0.01);
rMotorCurrent   := Scale(awData[309], 0.1);
rMotorVoltage   := Scale(awData[311], 0.1);
rPower          := UDINT_TO_REAL(U32(312));
rRemoteTemp     := Temp(awData[320]);
rLiquidTemp     := Temp(awData[322]);
uiSpecificEnergy:= SEL(awData[326] = NA, WORD_TO_UINT(awData[326]), 0);
udiOperatingHours := U32(327);
udiPoweredHours   := U32(329);
udiEnergy         := U32(332);
udiStarts         := U32(334);
rVolume         := Scale(awData[336], 0.01);
rRemoteTemp2    := Temp(awData[337]);
rDiffPressure   := Scale(awData[339], 0.001);
udiHeatEnergy   := U32(352);
rHeatPower      := UDINT_TO_REAL(U32(354));
rHeatDiffTemp   := Scale(awData[356], 0.01);

xError := xEnable AND (fbCim.xError OR fbStatus.xError OR fbData.xError
                       OR (fbCim.udiOkCount > 0 AND NOT xTypeOk));

// Prozessabbild fuer GVL / Visualisierung
METHOD GetData : ST_GfMagna3Data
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
GetData.rMotorVoltage  := rMotorVoltage;
GetData.rPower         := rPower;
GetData.rLiquidTemp    := rLiquidTemp;
GetData.rRemoteTemp    := rRemoteTemp;
GetData.rRemoteTemp2   := rRemoteTemp2;
GetData.rHeatPower     := rHeatPower;
GetData.rHeatDiffTemp  := rHeatDiffTemp;
GetData.udiEnergy      := udiEnergy;
GetData.udiHeatEnergy  := udiHeatEnergy;
GetData.udiOperatingHours := udiOperatingHours;
GetData.udiPoweredHours   := udiPoweredHours;
GetData.udiStarts      := udiStarts;
GetData.rVolume        := rVolume;
GetData.uiSpecificEnergy := uiSpecificEnergy;
END_METHOD

// TRUE, wenn die Pumpe fuer das Register einen Wert liefert (nicht 16#FFFF)
METHOD IsAvailable : BOOL
VAR_INPUT
    uiReg : UINT;      // Registernummer laut Profil, z. B. 322
END_VAR
IF uiReg >= 201 AND uiReg <= 211 THEN
    IsAvailable := awStatus[uiReg] <> NA;
ELSIF uiReg >= 301 AND uiReg <= 356 THEN
    IsAvailable := awData[uiReg] <> NA;
END_IF
END_METHOD

// Telegrammadresse aus der Registernummer des Profils
METHOD PRIVATE RegAdr : UINT
VAR_INPUT
    uiReg : UINT;
END_VAR
RegAdr := INT_TO_UINT(UINT_TO_INT(uiReg) - 1 + iAddrOffset);
END_METHOD

// 16-Bit-Wert skalieren, 16#FFFF -> 0
METHOD PRIVATE Scale : REAL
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

// Temperatur 0,01 K -> Grad C, 16#FFFF -> 0
METHOD PRIVATE Temp : REAL
VAR_INPUT
    wRaw : WORD;
END_VAR
IF wRaw = NA THEN
    Temp := 0.0;
ELSE
    Temp := WORD_TO_REAL(wRaw) * 0.01 - K_OFFSET;
END_IF
END_METHOD

// 32-Bit-Wert aus HI (uiReg) und LO (uiReg + 1), nicht verfuegbar -> 0
METHOD PRIVATE U32 : UDINT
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
