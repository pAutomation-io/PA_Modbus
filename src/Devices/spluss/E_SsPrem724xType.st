// Typ des Doppel-Drucksensors PREMASGARD 724x (Messbereich Kanal 1 / Kanal 2)
{attribute 'qualified_only'}
{attribute 'strict'}
TYPE E_SsPrem724xType :
(
    T7245 := 0,   // Kanal 1 und 2: +-500 Pa
    T7247 := 1,   // Kanal 1 und 2: +-7000 Pa
    T7249 := 2    // Kanal 1: +-500 Pa, Kanal 2: +-7000 Pa
) INT;
END_TYPE
