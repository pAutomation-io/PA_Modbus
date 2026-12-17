// Betriebsart (Register 00103 schreiben, 00204 Ist-Wert)
// Ein/Aus (Bit OnOffReq) hat Vorrang: MIN/MAX wirken nur bei eingeschalteter Pumpe.
{attribute 'qualified_only'}
TYPE E_GfOperationMode :
(
    AUTO := 0,      // Regelung nach eControlMode und Sollwert
    MIN  := 4,      // Min.-Kennlinie (ungeregelt)
    MAX  := 6,      // Max.-Kennlinie (ungeregelt)
    // nur Ist-Wert (00204), nicht schreibbar:
    USER_CURVE  := 7,
    STOP_BUTTON := 8,
    HAND_MODE   := 9
) UINT;
END_TYPE
