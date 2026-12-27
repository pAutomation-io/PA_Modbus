FUNCTION_BLOCK FB_Fbm4DI2DOR EXTENDS FB_FbmDioBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_Romutec (Namespace PAMBR), benoetigt PA_Modbus (PAMB)
Baustein:		FB_Fbm4DI2DOR
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
romutec FBM-4DI2DO-R und FBM-4DI4DO-RS (Modultyp 25504), Varianten .24, .230 und .AMP.
4 Digitaleingaenge mit Zaehler, 2 bzw. 4 Relais, Ueberwachung von zwei motorischen Brandschutzklappen.
BSK 1: DO1, DI1 = Endlage ZU, DI2 = Endlage AUF. BSK 2: DO2, DI3 = Endlage ZU, DI4 = Endlage AUF.
Ueberwachung einschalten: stConfig.wBskMonitor := 16#0003 setzen und einmal mit xWriteConfig schreiben.
DO3 und DO4 gibt es nur am FBM-4DI4DO-RS, beide Module melden denselben Modultyp.
Kopf an itfMaster: PAMB.FB_MbRtuMaster direkt oder PAMB.FB_MbTcpMaster ueber ein Gateway Modbus TCP/RTU.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			27.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)

// Ausstattung und Modultyp fuer die Basis
uiTypeA    := 25504;
uiTypeB    := 25504;
uiDoCount  := 4;
uiDiCount  := 4;
uiBskCount := 2;

// Basis aufrufen (Kommunikation und Auswertung)
SUPER^();
END_FUNCTION_BLOCK
