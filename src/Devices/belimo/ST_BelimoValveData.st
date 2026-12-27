// Prozessdaten der Belimo-Geraete mit Registersatz FW 4 / BAC fuer eine anlagenspezifische GVL
TYPE ST_BelimoValveData :
STRUCT
    stStatus     : ST_BelimoStatus;
    rSetpoint    : REAL;      // SOLL (Anwendung schreibt): 0..100 %
    uiOverride   : UINT;      // SOLL Zwangssteuerung als Zahl (Werte siehe Enum des Bausteins)
    rRelPosition : REAL;      // Stellung 0..100 %
    rRelFlow     : REAL;      // Durchfluss bzw. Druck in % vom Nennwert (0 wenn nicht vorhanden)
    rAbsFlow     : REAL;      // Durchfluss in der gewaehlten Einheit
    wMalfunction : WORD;      // Register 105 roh
    xFaultActive : BOOL;
END_STRUCT
END_TYPE
