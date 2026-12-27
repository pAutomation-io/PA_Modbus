{attribute 'qualified_only'}
{attribute 'strict'}
// Verhalten eines Analogsignals bei Verletzung der Grenzwerte
TYPE E_MbLimitMode :
(
    ALARM_ONLY  := 0,  // nur melden, Wert unveraendert
    CLAMP       := 1,  // auf den verletzten Grenzwert begrenzen
    REPLACEMENT := 2,  // Ersatzwert rReplacement ausgeben
    HOLD_LAST   := 3   // letzten Wert innerhalb der Grenzen halten
);
END_TYPE
