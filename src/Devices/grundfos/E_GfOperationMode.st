// Betriebsart (Register 00103 schreiben, 00204 Ist-Wert)
// Ein/Aus (Bit OnOffReq) hat Vorrang: MIN/MAX wirken nur bei eingeschalteter Pumpe.
// MIN und MAX sind in CODESYS Schluesselwoerter, daher MIN_CURVE / MAX_CURVE.
{attribute 'qualified_only'}
TYPE E_GfOperationMode :
(
    AUTO      := 0, // Regelung nach eControlMode und Sollwert
    MIN_CURVE := 4, // Min.-Kennlinie (ungeregelt)
    MAX_CURVE := 6, // Max.-Kennlinie (ungeregelt)
    // nur Ist-Wert (00204), nicht schreibbar:
    USER_CURVE  := 7,
    STOP_BUTTON := 8,
    HAND_MODE   := 9
) UINT;
END_TYPE
