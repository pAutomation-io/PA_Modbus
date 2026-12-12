// Gemeinsamer Status jeder Geraeteinstanz (fuer GVL und Visualisierung)
TYPE ST_RomodStatus :
STRUCT
    xOnline         : BOOL;   // Modul antwortet
    xTypeOk         : BOOL;   // Modultyp passt zum Baustein
    xError          : BOOL;   // Kommunikations- oder Typfehler
    uiModuleType    : UINT;   // gelesener Modultyp
    uiFirmware      : UINT;   // Firmwarestand
    xConfigMismatch : BOOL;   // Soll- und Ist-Konfiguration weichen ab
END_STRUCT
END_TYPE
