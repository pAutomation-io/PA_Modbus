// Betriebsart (Register 00103 schreiben, 00204 Ist-Wert)
// Ein/Aus (Bit OnOffReq) hat Vorrang: MIN/MAX wirken nur bei eingeschalteter Pumpe.
{attribute 'qualified_only'}
TYPE E_GfOperationMode :
(
    AUTO := 0,      // Regelung nach eControlMode und Sollwert
    MIN  := 4,      // Min.-Kennlinie (ungeregelt)
    MAX  := 6       // Max.-Kennlinie (ungeregelt)
) UINT;
END_TYPE
