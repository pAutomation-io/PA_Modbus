// Einheit Volumenstrom Register 118 (VAV-Compact)
{attribute 'qualified_only'}
TYPE E_BelimoFlowUnit :
(
    M3_S   := 0,
    M3_H   := 1,   // Werkseinstellung
    L_S    := 2,
    L_MIN  := 3,
    L_H    := 4,
    GPM    := 5,
    CFM    := 6
) INT;
END_TYPE
