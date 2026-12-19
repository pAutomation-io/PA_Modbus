{attribute 'hide'}
FUNCTION FC_MbPerm : UINT
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus (Namespace PAMB)
Baustein:		FC_MbPerm
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Byte-Position im Busformat -> Position im Big-Endian-Wert.
Alle vier Reihenfolgen sind selbstinvers, die Funktion gilt daher fuer beide Richtungen.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			19.12.2026		Jens Pasch (pAutomation.io)						Erstellung (Stand PA_Modbus 1.0.1.0)

####################################################################################################################*)
VAR_INPUT
    uiIndex : UINT;           // Byte-Position 0..uiLen-1
    uiLen   : UINT;           // Laenge in Byte (2, 4 oder 8)
    eOrder  : E_MbByteOrder;
END_VAR
VAR
    uiReg  : UINT;
    uiByte : UINT;
END_VAR

// Position zerlegen in Registernummer und Byte im Register
uiReg := uiIndex / 2;
uiByte := uiIndex MOD 2;

// Zielposition je Byte-Reihenfolge
CASE eOrder OF
E_MbByteOrder.BIG_ENDIAN:
    FC_MbPerm := uiIndex;
E_MbByteOrder.BIG_ENDIAN_BYTE_SWAP:
    FC_MbPerm := uiReg * 2 + (1 - uiByte);
E_MbByteOrder.LITTLE_ENDIAN:
    FC_MbPerm := uiLen - 1 - uiIndex;
E_MbByteOrder.LITTLE_ENDIAN_BYTE_SWAP:
    FC_MbPerm := (uiLen / 2 - 1 - uiReg) * 2 + uiByte;
ELSE
    FC_MbPerm := uiIndex;
END_CASE
END_FUNCTION
