// Antriebstyp Register 4
{attribute 'qualified_only'}
TYPE E_BelimoActuatorType :
(
    NOT_CONNECTED := 0,
    AIR_WATER     := 1,
    VAV_EPIV      := 2,
    FIRE          := 3,
    ENERGY_VALVE  := 4,
    EPIV_6WAY     := 5
) INT;
END_TYPE
