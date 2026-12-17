// Einheit des Rueckfuehrsensors (Register 00209)
{attribute 'qualified_only'}
TYPE E_GfSensorUnit :
(
    BAR := 0, MBAR := 1, M := 2, KPA := 3, PSI := 4, FT := 5,
    M3_H := 6, M3_S := 7, L_S := 8, GPM := 9,
    DEG_C := 10, DEG_F := 11, PERCENT := 12, KELVIN := 13, WATT := 14,
    NOT_AVAILABLE := 16#FFFF
) UINT;
END_TYPE
