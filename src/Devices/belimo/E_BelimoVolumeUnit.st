// Einheit Volumen (Zaehler) Register 150, EPIV Firmware 4.x und Energy Valve
{attribute 'qualified_only'}
TYPE E_BelimoVolumeUnit :
(
    M3     := 0,   // Werkseinstellung
    LITRE  := 1,
    GALLON := 2,
    CF     := 3
) INT;
END_TYPE
