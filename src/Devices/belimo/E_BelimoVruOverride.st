// Zwangssteuerung Register 2 fuer VAV-Universal VRU..-BAC
{attribute 'qualified_only'}
TYPE E_BelimoVruOverride :
(
    NONE       := 0,
    OPEN       := 1,
    CLOSE      := 2,
    MIN_POS    := 3,   // Min
    MAX_POS    := 5,   // Max
    MOTOR_STOP := 8
) INT;
END_TYPE
