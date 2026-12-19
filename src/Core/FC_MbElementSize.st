{attribute 'hide'}
FUNCTION FC_MbElementSize : UINT
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus (Namespace PAMB)
Baustein:		FC_MbElementSize
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Groesse eines Elements des Datentyps eType im Speicher der Steuerung in Byte (1, 2, 4 oder 8).
Rueckgabe 0 bei unbekanntem Datentyp.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			19.12.2026		Jens Pasch (pAutomation.io)						Erstellung (Stand PA_Modbus 1.0.1.0)

####################################################################################################################*)
VAR_INPUT
    eType : E_MbDataType;   // Datentyp des Elements
END_VAR

// Groesse je Datentypklasse
CASE eType OF
E_MbDataType.BOOL_, E_MbDataType.BYTE_, E_MbDataType.SINT_, E_MbDataType.USINT_:
    FC_MbElementSize := 1;
E_MbDataType.WORD_, E_MbDataType.INT_, E_MbDataType.UINT_:
    FC_MbElementSize := 2;
E_MbDataType.DWORD_, E_MbDataType.DINT_, E_MbDataType.UDINT_, E_MbDataType.REAL_:
    FC_MbElementSize := 4;
E_MbDataType.LWORD_, E_MbDataType.LINT_, E_MbDataType.ULINT_, E_MbDataType.LREAL_:
    FC_MbElementSize := 8;
ELSE
    FC_MbElementSize := 0;
END_CASE
END_FUNCTION
