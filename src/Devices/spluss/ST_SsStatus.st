// Gemeinsamer Status jeder S+S-Geraeteinstanz (fuer GVL und Visualisierung)
TYPE ST_SsStatus :
STRUCT
    xOnline : BOOL;   // Geraet antwortet auf die zyklische Abfrage
    xError  : BOOL;   // Kommunikationsfehler (Lesen oder Schreiben)
END_STRUCT
END_TYPE
