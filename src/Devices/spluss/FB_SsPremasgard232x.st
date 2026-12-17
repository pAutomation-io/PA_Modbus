// PREMASGARD 2327-Modbus / 2328-Modbus (-T3, LCD) (Druck- und Differenzdruckmessumformer, S+S Regeltechnik)
// 2327 = +-7000 Pa, 2328 = +-500 Pa. Nach S+S-Anleitung 35800 (232x-Modbus-T3).
//   FC 04  3x0001..3x0003  Differenzdruck ohne Filter / 1 s / 10 s (Signed 16 Bit, Aufloesung je Messbereich)
//   FC 05  0x0001 Autozero, 0x0002 Einheitensystem 0 = SI (Pa), 1 = imperial (inWC)
FUNCTION_BLOCK FB_SsPremasgard232x EXTENDS FB_SsBase
VAR_INPUT
    eRange    : E_SsDpRange := E_SsDpRange.PA_500;   // 2328 = PA_500, 2327 = PA_7000
    eUnits    : E_SsSwitch := E_SsSwitch.OFF;        // OFF = SI (Default), ON = imperial, KEEP = nicht schreiben
    xAutozero : BOOL;                                // Flanke: Nullpunktabgleich (Schlaeuche vorher abziehen!)
END_VAR
VAR_OUTPUT
    rDp    : REAL;   // Differenzdruck ohne Filterung [Pa | inWC]
    rDp1s  : REAL;   // Differenzdruck, Filter 1 s
    rDp10s : REAL;   // Differenzdruck, Filter 10 s
    aiRaw  : ARRAY[1..3] OF INT;
END_VAR
VAR
    fbIr    : PAMB.FB_MbValue;
    fbUnits : PAMB.FB_MbValue;
    trUnits : FB_SsTrigger;
    fbAz    : PAMB.FB_MbValue;
    xUnits  : BOOL;
END_VAR
SUPER^();
fbIr(itfMaster := itfMaster, xEnable := xEnable, anyValue := aiRaw, byUnitId := byUnitId,
     eArea := PAMB.E_MbArea.INPUT_REGISTER, uiAddress := RegAdr(1), eDataType := PAMB.E_MbDataType.INT_,
     eMode := PAMB.E_MbMode.READ_CYCLIC, tInterval := tInterval);
xUnits := eUnits = E_SsSwitch.ON;
trUnits(xRequest := xResend, xBusy := fbUnits.xBusy);
fbUnits(itfMaster := itfMaster, xEnable := xEnable AND eUnits <> E_SsSwitch.KEEP, anyValue := xUnits, byUnitId := byUnitId,
        eArea := PAMB.E_MbArea.COIL, uiAddress := RegAdr(2), eDataType := PAMB.E_MbDataType.BOOL_,
        eMode := PAMB.E_MbMode.WRITE_ON_CHANGE, xExecute := trUnits.xExecute);
fbAz(itfMaster := itfMaster, xEnable := xEnable, anyValue := xTrue, byUnitId := byUnitId,
     eArea := PAMB.E_MbArea.COIL, uiAddress := RegAdr(1), eDataType := PAMB.E_MbDataType.BOOL_,
     eMode := PAMB.E_MbMode.WRITE_TRIGGER, xExecute := xAutozero);

rDp    := FC_SsDpScale(aiRaw[1], eRange, xUnits);
rDp1s  := FC_SsDpScale(aiRaw[2], eRange, xUnits);
rDp10s := FC_SsDpScale(aiRaw[3], eRange, xUnits);

Track(fbUnits);
Track(fbAz);
SetOnline(fbIr);
END_FUNCTION_BLOCK
