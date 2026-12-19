// Gemeinsamer Status jeder Belimo-Geraeteinstanz (fuer GVL und Visualisierung)
TYPE ST_BelimoStatus :
STRUCT
    xOnline         : BOOL;   // Geraet antwortet
    xTypeOk         : BOOL;   // Antriebstyp (Register 4) passt zum Baustein
    xError          : BOOL;   // Kommunikations- oder Typfehler
    xFault          : BOOL;   // Stoermeldung im Geraet (z. B. Antrieb blockiert)
    uiFirmware      : UINT;   // z. B. 302 = 3.02
    xConfigMismatch : BOOL;   // Soll- und Ist-Konfiguration weichen ab
END_STRUCT
END_TYPE
