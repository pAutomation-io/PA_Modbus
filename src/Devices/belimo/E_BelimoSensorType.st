// Fuehlertyp Register 108 (Sensor 1) bzw. 115 (Sensor 2 bei PR..).
// VAV-Compact und EPIV kennen nur NONE, ACTIVE und SWITCH.
// SWITCH setzt voraus, dass das analoge Stellsignal auf 2..10 V parametriert ist.
{attribute 'qualified_only'}
TYPE E_BelimoSensorType :
(
    NONE        := 0,
    ACTIVE      := 1,   // aktiver Fuehler bzw. Hybridbetrieb, Wert in mV
    PASSIVE_1K  := 2,   // Wert in Ohm
    PASSIVE_20K := 3,   // Wert in Ohm
    SWITCH      := 4,   // Schaltkontakt 0/1
    PT1000_C    := 5,   // Wert in 0,1 Grad C
    NI1000_C    := 6,
    NTC10K2_C   := 7,
    PT1000_F    := 8,   // Wert in 0,1 Grad F
    NI1000_F    := 9,
    NTC10K2_F   := 10
) INT;
END_TYPE
