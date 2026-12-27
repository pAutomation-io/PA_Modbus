// Zustand der Lueftungsanlage
{attribute 'qualified_only'}
TYPE E_AnlageZustand :
(
    AUS        := 0,     // Ventilator aus, Klappen zu
    KLAPPEN    := 10,    // Brandschutzklappen fahren auf
    VENTILATOR := 20,    // Ventilator laeuft an, warten auf Rueckmeldung
    BETRIEB    := 30,    // Zuluft wird geregelt
    NACHLAUF   := 40,    // Ventilator aus, Klappen noch offen
    STOERUNG   := 90     // abgeschaltet, warten auf Quittierung
);
END_TYPE
