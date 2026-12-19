{attribute 'hide'}
FUNCTION FC_MbCrc16 : WORD
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus (Namespace PAMB)
Baustein:		FC_MbCrc16
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Modbus-RTU CRC16 (Polynom 16#A001, Startwert 16#FFFF) ueber uiLen Byte ab pData.
Im Telegramm wird das Low-Byte zuerst gesendet.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			19.12.2026		Jens Pasch (pAutomation.io)						Erstellung (Stand PA_Modbus 1.0.1.0)

####################################################################################################################*)
VAR_INPUT
    pData : POINTER TO BYTE;   // Beginn der Daten
    uiLen : UINT;              // Anzahl Byte
END_VAR
VAR
    wCrc : WORD := 16#FFFF;
    i    : UINT;
    j    : UINT;
END_VAR

// Keine Daten: Startwert zurueckgeben
IF pData = 0 OR uiLen = 0 THEN
    FC_MbCrc16 := wCrc;
    RETURN;
END_IF

// Byteweise einrechnen, je Byte 8 Schiebeschritte mit Polynom bei gesetztem Bit 0
FOR i := 0 TO uiLen - 1 DO
    wCrc := wCrc XOR BYTE_TO_WORD(pData[i]);
    FOR j := 1 TO 8 DO
        IF (wCrc AND 16#0001) <> 0 THEN
            wCrc := SHR(wCrc, 1) XOR 16#A001;
        ELSE
            wCrc := SHR(wCrc, 1);
        END_IF
    END_FOR
END_FOR
FC_MbCrc16 := wCrc;
END_FUNCTION
