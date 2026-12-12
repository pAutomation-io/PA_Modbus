{attribute 'qualified_only'}
{attribute 'strict'}
TYPE E_MbMode :
(
    READ_CYCLIC     := 0,  // zyklisch lesen im Intervall tInterval
    READ_TRIGGER    := 1,  // einmal lesen bei steigender Flanke xExecute
    WRITE_TRIGGER   := 2,  // einmal schreiben bei steigender Flanke xExecute
    WRITE_ON_CHANGE := 3   // schreiben, sobald sich der Wert aendert
);
END_TYPE
