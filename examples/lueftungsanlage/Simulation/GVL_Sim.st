{attribute 'qualified_only'}
// Zum Ausprobieren: Umgebung und Fehler der nachgebildeten Geraete. Wirkt nur mit GVL_Param.xSimulation = TRUE.
VAR_GLOBAL
    rAussen           : REAL := 5.0;              // Aussentemperatur in Grad C
    xKlappeFaellt     : BOOL;                     // Brandschutzklappe 1 faellt zu (Schmelzlot)
    xVentilatorDefekt : BOOL;                     // keine Rueckmeldung vom Ventilator
    xFilterVoll       : BOOL;                     // Filterwaechter spricht an
    xAusfallBsk       : BOOL;                     // Klappenmodul am TCP-Kopf antwortet nicht
    axAusfallRtu      : ARRAY[1..5] OF BOOL;      // Geraet mit dieser Adresse am RTU-Kopf antwortet nicht
END_VAR
