FUNCTION_BLOCK FB_Fbm2DI1DOR EXTENDS FB_FbmDioBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_Romutec (Namespace PAMBR), benoetigt PA_Modbus (PAMB)
Baustein:		FB_Fbm2DI1DOR
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
romutec FBM-2DI1DO-R (Modultyp 25503) und FBM-2DI1DO-R.eco (25502), Varianten .24, .230 und .AMP.
2 Digitaleingaenge mit Zaehler, 1 Relais, Ueberwachung einer motorischen Brandschutzklappe.
BSK 1: DO1, DI1 = Endlage ZU, DI2 = Endlage AUF. Die eco-Registerliste waehlt der Baustein nach dem Modultyp.
Ueberwachung einschalten: stConfig.wBskMonitor := 16#0001 setzen und einmal mit xWriteConfig schreiben.
Die Anschluesse sind so breit wie am FB_Fbm4DI2DOR. Benutzt werden axDO[1], axDI[1..2] und astBsk[1].
Kopf an itfMaster: PAMB.FB_MbRtuMaster direkt oder PAMB.FB_MbTcpMaster ueber ein Gateway Modbus TCP/RTU.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			27.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)

// Ausstattung und Modultypen fuer die Basis (Standard und eco)
uiTypeA    := 25503;
uiTypeB    := 25502;
uiTypeEco  := 25502;
uiDoCount  := 1;
uiDiCount  := 2;
uiBskCount := 1;

// Basis aufrufen (Kommunikation und Auswertung)
SUPER^();
END_FUNCTION_BLOCK
