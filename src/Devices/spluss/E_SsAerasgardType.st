// Bauform der AERASGARD-CO2-Fuehler. Bestimmt, welche Eingangsregister gelesen werden
// (nicht vorhandene Register wuerden mit einer Exception beantwortet).
{attribute 'qualified_only'}
{attribute 'strict'}
TYPE E_SsAerasgardType :
(
    ROOM    := 0,   // Raum: RCO2, RLQ-CO2, RFTM-CO2 (P), RFTM-LQ-PS-CO2       3x0001..3x0015
    DUCT    := 1,   // Kanal/Aufputz: KCO2, KLQ-CO2, KFTM-LQ-CO2, ACO2, ALQ-CO2, AFTM-LQ-CO2   3x0001..3x0013
    FSFTM   := 2    // Schalterprogramm: FSFTM-CO2 (P)                          3x0001..3x0011
) INT;
END_TYPE
