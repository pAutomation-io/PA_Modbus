// Stand des Busscans. Je Adresse in abyUnit: 1 = im Programm verwendet, 2 = antwortet dem Programm,
// 4 = vom Scan abgefragt, 8 = hat dem Scan geantwortet, 16 = Antwort gestoert
TYPE ST_MbScan :
STRUCT
    xActive    : BOOL;
    byCurrent  : BYTE;                     // zuletzt abgefragte Adresse
    byTo       : BYTE;                     // letzte Adresse des Scans
    abyUnit    : ARRAY[0..247] OF BYTE;
END_STRUCT
END_TYPE
