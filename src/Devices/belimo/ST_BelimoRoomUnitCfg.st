// Konfiguration Raumbediengeraet P-22RT..-1U00..-2 (Register > 100, nichtfluechtig).
// Die Belimo-Doku nennt fuer die meisten Register keine Werkseinstellung. Die Vorgaben hier sind
// Beispielwerte: vor dem ersten xWriteConfig mit stConfigActual vergleichen und anpassen.
TYPE ST_BelimoRoomUnitCfg :
STRUCT
    rTempOffset      : REAL := 0.0;     // Reg. 111 Korrektur Raumtemperatur in K (-15..15)
    rHumOffset       : REAL := 0.0;     // Reg. 112 Korrektur Feuchte in % (-20..20)
    iCo2Offset       : INT := 0;        // Reg. 113 Korrektur CO2 in ppm (-500..500)
    uiCo2LimitGood   : UINT := 800;     // Reg. 116 Grenze gut/maessig in ppm (600..1249)
    uiCo2LimitMedium : UINT := 1400;    // Reg. 117 Grenze maessig/schlecht in ppm (1250..2000)
    xAirQualityLed   : BOOL := TRUE;    // Reg. 118 CO2-Ampel ein
    uiDisplayDark    : UINT := 0;       // Reg. 131 0 = weiss, 1 = schwarz
    xShowTemp        : BOOL := TRUE;    // Reg. 132 Raumtemperatur anzeigen
    xShowHumidity    : BOOL := TRUE;    // Reg. 133 Feuchte anzeigen
    xShowCo2         : BOOL := TRUE;    // Reg. 134 CO2 anzeigen
    xShowHeatCool    : BOOL := TRUE;    // Reg. 135 Heiz-/Kuehlsymbol anzeigen
    uiWarningIconFn  : UINT := 1;       // Reg. 136 0 aus, 1 ueber Register 11, 2 Geraetefehler
    uiWindowIconFn   : UINT := 1;       // Reg. 137 0 aus, 1 ueber Register 12, 2 Digitaleingang
    uiBigTempMode    : UINT := 2;       // Reg. 138 grosse Anzeige: 0 aus, 1 Istwert, 2 Sollwert
    xShowVentStages  : BOOL := TRUE;    // Reg. 139 Lueftungsstufen anzeigen
    uiEcoButton      : UINT := 2;       // Reg. 140 0 aus, 1 nur Status, 2 Eco waehlbar
    xBoostButton     : BOOL := TRUE;    // Reg. 141 Boost-Taste anzeigen
    uiOnOffButton    : UINT := 2;       // Reg. 142 0 aus, 1 nur Status, 2 Ein/Aus waehlbar
    uiBoostDuration  : UINT := 1800;    // Reg. 143 Boost-Dauer in s (60..3600)
    uiSetpointType   : UINT := 0;       // Reg. 146 0 absoluter Sollwert, 1 Sollwertverschiebung
    rDefaultSetpoint : REAL := 21.0;    // Reg. 147 Mitte des Verstellbereichs in Grad C (15..35)
    uiAdjustRange    : UINT := 6;       // Reg. 148 Verstellbereich (0..10, z. B. 4 = +-2 K)
    uiVentStages     : UINT := 2;       // Reg. 149 2 = 3 Stufen, 3 = 4 Stufen, 4 = 7 Stufen
    uiVentCtrlMode   : UINT := 0;       // Reg. 150 0 nur Hand, 1 Hybrid (Automatik und Hand)
END_STRUCT
END_TYPE
