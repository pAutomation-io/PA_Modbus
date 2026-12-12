// Fuehlertyp / Funktion eines Analogeingangs am romod 8AI (Register R1501..R1508).
// Einheit des Messwerts in Klammern; FB_Romod8AI.arValue ist bereits skaliert.
{attribute 'qualified_only'}
TYPE E_RomodAiSensor :
(
    VOLT_0_10    := 0,    // 0..10 V        (Rohwert mV, arValue in V)
    OHM_0_5K     := 2,    // 0..5 kOhm      (Rohwert Ohm/10, arValue in Ohm)
    OHM_0_15K    := 3,    // 0..15 kOhm     (Rohwert Ohm, arValue in Ohm)
    PT100        := 5,    // Temperaturen: Rohwert 0,1 Grad C, arValue in Grad C
    PT1000       := 6,
    NI1000       := 7,
    NI1000_LG    := 8,    // Ni1000 Landis & Gyr
    KTY81_110    := 9,
    KTY81_210    := 10,
    NTC20K       := 11,
    NTC10K       := 12,
    KP10_LM235   := 50
) INT;
END_TYPE
