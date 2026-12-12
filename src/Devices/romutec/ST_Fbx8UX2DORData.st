// Prozessdaten romutec FBX-8UX2DO-R
TYPE ST_Fbx8UX2DORData :
STRUCT
    stStatus       : ST_RomodStatus;
    axDO           : ARRAY[1..2] OF BOOL;     // SOLL: Relais DO1/DO2
    auiAO          : ARRAY[1..8] OF UINT;     // SOLL: AO 0..10000 (V) bzw. 0..20000 (mA)
    axDI           : ARRAY[1..8] OF BOOL;
    arValue        : ARRAY[1..8] OF REAL;     // skaliert: V, mA, Ohm oder Grad C
    aiRaw          : ARRAY[1..8] OF INT;
    abyReliability : ARRAY[1..8] OF BYTE;     // 0 ok, 1 Kurzschluss, 2 Drahtbruch, 3 ausserhalb Bereich
    audiCounter    : ARRAY[1..8] OF UDINT;
    aeMode         : ARRAY[1..8] OF E_FbxChannelMode;
END_STRUCT
END_TYPE
