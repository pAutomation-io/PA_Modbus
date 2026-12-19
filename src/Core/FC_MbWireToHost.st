{attribute 'hide'}
FUNCTION FC_MbWireToHost : UINT
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus (Namespace PAMB)
Baustein:		FC_MbWireToHost
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Wandelt ein Element aus dem Busformat (Byte-Reihenfolge eOrder) in den Steuerungsspeicher.
8-Bit-Werte stehen im niederwertigen Byte eines Registers.
Rueckgabe: Anzahl gelesener Byte im Busformat.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			19.12.2026		Jens Pasch (pAutomation.io)						Erstellung (Stand PA_Modbus 1.0.1.0)

####################################################################################################################*)
VAR_INPUT
    pWire   : POINTER TO BYTE;
    uiSize  : UINT;            // 1, 2, 4 oder 8
    eOrder  : E_MbByteOrder;
    pHost   : POINTER TO BYTE;
END_VAR
VAR
    abyBe   : ARRAY[0..7] OF BYTE;
    uiLen   : UINT;
    i       : UINT;
    xLittle : BOOL;
END_VAR

// Byte-Reihenfolge der Steuerung ermitteln, 8-Bit-Werte belegen ein Register
xLittle := FC_MbHostIsLittleEndian();
IF uiSize = 1 THEN
    uiLen := 2;
ELSE
    uiLen := uiSize;
END_IF

// Busformat in Big Endian umsortieren
FOR i := 0 TO uiLen - 1 DO
    abyBe[i] := pWire[FC_MbPerm(i, uiLen, eOrder)];
END_FOR

// In den Steuerungsspeicher kopieren, bei Little Endian umgedreht
IF uiSize = 1 THEN
    pHost[0] := abyBe[1];
ELSE
    FOR i := 0 TO uiLen - 1 DO
        IF xLittle THEN
            pHost[i] := abyBe[uiLen - 1 - i];
        ELSE
            pHost[i] := abyBe[i];
        END_IF
    END_FOR
END_IF
FC_MbWireToHost := uiLen;
END_FUNCTION
