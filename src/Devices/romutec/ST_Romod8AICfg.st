// Konfiguration romod 8AI (Vorgabe = Werkseinstellung 0..10 V).
// ACHTUNG: Kanal auf Widerstandsfuehler nie mit aktivem 0..10-V-Fuehler beschalten.
TYPE ST_Romod8AICfg :
STRUCT
    aeSensor : ARRAY[1..8] OF E_RomodAiSensor;   // R1501..R1508 Fuehlertyp
    aiDelta  : ARRAY[1..8] OF INT;               // R1591..R1598 Delta fuer Aenderungsflag (Rohwert-Einheit, 0 = aus)
END_STRUCT
END_TYPE
