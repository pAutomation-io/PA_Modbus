// Status eines Modbus-Geraets fuer die Uebersicht in GVL_Anlage
TYPE ST_GeraetStatus :
STRUCT
    sName              : STRING(40);
    xOnline            : BOOL;     // Geraet antwortet
    xFehler            : BOOL;     // Kommunikations- oder Typfehler
    xKonfigAbweichung  : BOOL;     // Einstellungen im Geraet weichen vom Programm ab, siehe GVL_Anlage.xKonfigSchreiben
END_STRUCT
END_TYPE
