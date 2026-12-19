INTERFACE I_MbMaster
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus (Namespace PAMB)
Baustein:		I_MbMaster
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Gemeinsame Schnittstelle von TCP- und RTU-Kopf (FB_MbTcpMaster, FB_MbRtuMaster).
Value- und Geraeteinstanzen sprechen nur ueber diese Referenz mit dem Kopf,
dadurch ist jeder Geraetebaustein unabhaengig von der Topologie.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			19.12.2026		Jens Pasch (pAutomation.io)						Erstellung (Stand PA_Modbus 1.0.1.0)

####################################################################################################################*)

METHOD Submit : BOOL
// Auftrag in die Warteschlange des Kopfs stellen; FALSE, wenn nicht verbunden oder die Warteschlange voll ist
VAR_INPUT
    pJob : POINTER TO ST_MbJob;
END_VAR
END_METHOD

PROPERTY_GET IsConnected : BOOL
// TRUE, wenn der Kopf betriebsbereit ist (TCP verbunden bzw. Schnittstelle offen)
END_PROPERTY
END_INTERFACE
