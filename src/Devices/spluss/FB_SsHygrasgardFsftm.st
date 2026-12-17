// HYGRASGARD FSFTM-Modbus / FSFTM-Modbus P (Raum-Feuchte/Temperatur fuer Schalterprogramme, S+S Regeltechnik)
// Nach S+S-Anleitung 35400.
//   FC 04  3x0001..3x0009  Temperatur 4 s / 32 s, rel. Feuchte 4 s / 32 s, Sollwert-Potentiometer,
//                          Taupunkt, absolute Feuchte, Mischungsverhaeltnis, Enthalpie (Signed 16 Bit, 0,1)
// rSetpointPot nur bei der Variante P (mit Potentiometer), sonst ohne Bedeutung.
FUNCTION_BLOCK FB_SsHygrasgardFsftm EXTENDS FB_SsBase
VAR_OUTPUT
    rTemp        : REAL;   // Temperatur, Abtastung 4 s  [Grad C]
    rTemp32s     : REAL;   // Temperatur, Filter 32 s
    rHumidity    : REAL;   // rel. Feuchte, Abtastung 4 s [% rF]
    rHumidity32s : REAL;   // rel. Feuchte, Filter 32 s
    rSetpointPot : REAL;   // Sollwert-Potentiometer 0..100 %
    rDewPoint    : REAL;   // Taupunkt [Grad C]
    rAbsHumidity : REAL;   // absolute Feuchte [g/m3]
    rMixingRatio : REAL;   // Mischungsverhaeltnis [g/kg]
    rEnthalpy    : REAL;   // Enthalpie [kJ/kg]
    aiRaw        : ARRAY[1..9] OF INT;   // Rohwerte 3x0001..3x0009
END_VAR
VAR
    fbIr : PAMB.FB_MbValue;
END_VAR
SUPER^();
fbIr(itfMaster := itfMaster, xEnable := xEnable, anyValue := aiRaw, byUnitId := byUnitId,
     eArea := PAMB.E_MbArea.INPUT_REGISTER, uiAddress := RegAdr(1), eDataType := PAMB.E_MbDataType.INT_,
     eMode := PAMB.E_MbMode.READ_CYCLIC, tInterval := tInterval);

rTemp        := Scale(aiRaw[1], 0.1);
rTemp32s     := Scale(aiRaw[2], 0.1);
rHumidity    := Scale(aiRaw[3], 0.1);
rHumidity32s := Scale(aiRaw[4], 0.1);
rSetpointPot := Scale(aiRaw[5], 0.1);
rDewPoint    := Scale(aiRaw[6], 0.1);
rAbsHumidity := Scale(aiRaw[7], 0.1);
rMixingRatio := Scale(aiRaw[8], 0.1);
rEnthalpy    := Scale(aiRaw[9], 0.1);

SetOnline(fbIr);
END_FUNCTION_BLOCK
