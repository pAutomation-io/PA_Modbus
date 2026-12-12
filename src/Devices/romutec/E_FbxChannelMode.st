// Betriebsart eines universellen Kanals am romutec FBX-8UX2DO-R (Register 5609..5616)
{attribute 'qualified_only'}
TYPE E_FbxChannelMode :
(
    UNUSED            := 1,
    BINARY_INPUT      := 2,    // DI (24 V oder Loop-powered)
    BI_COUNTER        := 3,    // DI mit Zaehler (max. 5 Hz)
    AO_0_10V          := 4,    // Vorgabe 0..10000 = 0..10 V
    AO_0_20MA         := 5,    // Vorgabe 0..20000 = 0..20 mA
    AI_0_10V          := 6,    // mV
    AI_0_20MA         := 7,    // uA
    AI_R_0_10K        := 8,    // Ohm
    AI_PT100          := 9,    // RTD-Werte in 0,1 Grad C
    AI_PT1000         := 10,
    AI_NI100_DIN      := 11,
    AI_NI1000_DIN     := 12,
    AI_NI100_TK5000   := 13,
    AI_NI1000_TK5000  := 14,
    AI_NTC_1K8        := 15,
    AI_NTC_5K         := 16,
    AI_NTC_10K        := 17,
    AI_NTC_10K_PRE    := 18,
    AI_NTC_20K        := 19,
    AI_KP10_LM235     := 20,
    AI_A99            := 21
) INT;
END_TYPE
