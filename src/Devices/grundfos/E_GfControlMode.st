// Regelungsart (Register 00102 schreiben, 00203 Ist-Wert)
// Werte laut Grundfos-Funktionsprofil "Modbus for Grundfos pumps" (CIM/CIU 200/500).
// Welche Regelungsarten die MAGNA3 annimmt, haengt von Pumpe und Sensoren ab.
{attribute 'qualified_only'}
TYPE E_GfControlMode :
(
    CONST_SPEED       := 0,     // Konstantdrehzahl (Kennlinie, Sollwert = % Drehzahl)
    CONST_FREQUENCY   := 1,
    CONST_HEAD        := 3,     // Konstantdruck (Foerderhoehe)
    CONST_PRESSURE    := 4,
    CONST_DIFF_PRESS  := 5,
    PROP_PRESSURE     := 6,     // Proportionaldruck
    CONST_FLOW        := 7,
    CONST_TEMPERATURE := 8,
    CONST_DIFF_TEMP   := 9,
    CONST_LEVEL       := 10,
    AUTOADAPT         := 128,
    FLOWADAPT         := 129,
    CLOSED_LOOP_SENSOR:= 130,
    AUTOADAPT_CP      := 131
) UINT;
END_TYPE
