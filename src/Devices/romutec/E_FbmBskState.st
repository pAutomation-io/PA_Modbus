// Stellung einer Brandschutzklappe am romutec FBM-Modul
{attribute 'qualified_only'}
TYPE E_FbmBskState :
(
    UNKNOWN      := 0,    // keine Daten vom Modul
    CLOSED       := 1,    // Endlage ZU
    MOVING       := 2,    // keine Endlage aktiv
    OPEN         := 3,    // Endlage AUF
    FALLEN       := 4,    // war offen und ist trotz eingeschaltetem Relais zu (Schmelzlot, Antrieb ohne Spannung)
    SWITCH_FAULT := 5     // beide Endlagen gleichzeitig aktiv
) INT;
END_TYPE
