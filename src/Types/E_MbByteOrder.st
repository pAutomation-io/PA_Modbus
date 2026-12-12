// Beispiel 32 Bit, Bytes A (hoechstwertig) bis D
{attribute 'qualified_only'}
{attribute 'strict'}
TYPE E_MbByteOrder :
(
    BIG_ENDIAN              := 0,  // A B C D (Modbus-Standard)
    BIG_ENDIAN_BYTE_SWAP    := 1,  // B A D C
    LITTLE_ENDIAN           := 2,  // D C B A
    LITTLE_ENDIAN_BYTE_SWAP := 3   // C D A B (Wort-Tausch)
);
END_TYPE
