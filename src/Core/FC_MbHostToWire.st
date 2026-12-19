{attribute 'hide'}
FUNCTION FC_MbHostToWire : UINT
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus (Namespace PAMB)
Baustein:		FC_MbHostToWire
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Wandelt ein Element aus dem Steuerungsspeicher ins Busformat (Byte-Reihenfolge eOrder).
8-Bit-Werte belegen ein ganzes Register (Wert im niederwertigen Byte).
Rueckgabe: Anzahl geschriebener Byte im Busformat.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			19.12.2026		Jens Pasch (pAutomation.io)						Erstellung (Stand PA_Modbus 1.0.1.0)

####################################################################################################################*)
VAR_INPUT
    pHost    : POINTER TO BYTE;
    uiSize   : UINT;            // 1, 2, 4 oder 8
    xSigned8 : BOOL;            // SINT: Vorzeichen ins High-Byte erweitern
    eOrder   : E_MbByteOrder;
    pWire    : POINTER TO BYTE;
END_VAR
VAR
    abyBe    : ARRAY[0..7] OF BYTE;
    uiLen    : UINT;
    i        : UINT;
    xLittle  : BOOL;
END_VAR

// Byte-Reihenfolge der Steuerung ermitteln
xLittle := FC_MbHostIsLittleEndian();

// Wert zunaechst als Big Endian in abyBe ablegen
IF uiSize = 1 THEN
    // 8-Bit-Wert auf ein Register erweitern, bei SINT mit Vorzeichen
    uiLen := 2;
    IF xSigned8 AND pHost[0] >= 16#80 THEN
        abyBe[0] := 16#FF;
    ELSE
        abyBe[0] := 0;
    END_IF
    abyBe[1] := pHost[0];
ELSE
    // Mehrbytewert, bei Little Endian umdrehen
    uiLen := uiSize;
    FOR i := 0 TO uiLen - 1 DO
        IF xLittle THEN
            abyBe[i] := pHost[uiLen - 1 - i];
        ELSE
            abyBe[i] := pHost[i];
        END_IF
    END_FOR
END_IF

// Gewuenschte Byte-Reihenfolge auf dem Bus herstellen
FOR i := 0 TO uiLen - 1 DO
    pWire[i] := abyBe[FC_MbPerm(i, uiLen, eOrder)];
END_FOR
FC_MbHostToWire := uiLen;
END_FUNCTION
