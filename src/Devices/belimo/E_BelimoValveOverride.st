// Zwangssteuerung Register 2 fuer 2-Weg-EPIV Firmware 4.x und Energy Valve (Belimo-Doku V4.2 / V4.2.1)
{attribute 'qualified_only'}
TYPE E_BelimoValveOverride :
(
    NONE         := 0,   // keine Zwangssteuerung, Sollwert gilt
    OPEN         := 1,
    CLOSE        := 2,
    MIN_FLOW     := 3,   // V'min
    MAX_FLOW     := 5,   // V'max
    NOMINAL_FLOW := 6,   // V'nom
    MOTOR_STOP   := 10
) INT;
END_TYPE
