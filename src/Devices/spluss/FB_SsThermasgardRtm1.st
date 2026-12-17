// THERMASGARD RTM 1-Modbus / RTM 1-Modbus P (Raumtemperaturfuehler, S+S Regeltechnik)
// Nach S+S-Anleitung 32400.
//   FC 04  3x0001..3x0004  Temperatur 4 s / 32 s, Sollwert-Potentiometer (0..100 %), Taupunkt (Signed 16 Bit, 0,1)
//   FC 05  0x0002          Einheitensystem 0 = SI, 1 = imperial
FUNCTION_BLOCK FB_SsThermasgardRtm1 EXTENDS FB_SsBase
VAR_INPUT
    eUnits : E_SsSwitch := E_SsSwitch.OFF;   // OFF = SI (Default), ON = imperial, KEEP = nicht schreiben
END_VAR
VAR_OUTPUT
    rTemp        : REAL;   // Temperatur, Abtastung 4 s [Grad C | Grad F]
    rTemp32s     : REAL;   // Temperatur, Filter 32 s
    rSetpointPot : REAL;   // Sollwert-Potentiometer 0..100 % (nur Variante P)
    rDewPoint    : REAL;   // Taupunkt (berechnet)
    aiRaw        : ARRAY[1..4] OF INT;   // Rohwerte 3x0001..3x0004
END_VAR
VAR
    fbIr    : PAMB.FB_MbValue;
    fbUnits : PAMB.FB_MbValue;
    trUnits : FB_SsTrigger;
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

rTemp        := Scale(aiRaw[1], 0.1);
rTemp32s     := Scale(aiRaw[2], 0.1);
rSetpointPot := Scale(aiRaw[3], 0.1);
rDewPoint    := Scale(aiRaw[4], 0.1);

Track(fbUnits);
SetOnline(fbIr);
END_FUNCTION_BLOCK
