{attribute 'hide'}
FUNCTION FC_MbHostIsLittleEndian : BOOL
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus (Namespace PAMB)
Baustein:		FC_MbHostIsLittleEndian
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
TRUE, wenn die Steuerung Little Endian arbeitet (z. B. ARM64 auf dem CM5).

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			19.12.2026		Jens Pasch (pAutomation.io)						Erstellung (Stand PA_Modbus 1.0.1.0)

####################################################################################################################*)
VAR
    wTest : WORD := 16#0102;
    pTest : POINTER TO BYTE;
END_VAR

// Erstes Byte des Testworts im Speicher pruefen: 16#02 = niederwertiges Byte zuerst
pTest := ADR(wTest);
FC_MbHostIsLittleEndian := (pTest^ = 16#02);
END_FUNCTION
