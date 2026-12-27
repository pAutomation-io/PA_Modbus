{attribute 'hide'}
FUNCTION_BLOCK FB_SsTrigger
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_SplusS (Namespace PAMBS), benoetigt PA_Modbus (PAMB)
Baustein:		FB_SsTrigger
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Hilfsbaustein: merkt sich eine Anforderung (Flanke xRequest) und gibt sie als Flanke xExecute
an einen PAMB.FB_MbValue weiter, sobald dieser nicht beschaeftigt ist. So geht ein Neuschreiben
nach Wiederkehr des Geraets nicht verloren, wenn der Wert-Baustein gerade arbeitet.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR_INPUT
    xRequest : BOOL;     // Flanke: Schreiben anfordern
    xBusy    : BOOL;     // xBusy des zugehoerigen FB_MbValue
END_VAR
VAR_OUTPUT
    xExecute : BOOL;     // an xExecute des FB_MbValue
END_VAR
VAR
    rtRequest : R_TRIG;
    xPending  : BOOL;
END_VAR
// Anforderung merken (steigende Flanke)
rtRequest(CLK := xRequest);
IF rtRequest.Q THEN
    xPending := TRUE;
END_IF

// Flanke genau einen Zyklus lang ausgeben, sobald der Wert-Baustein frei ist
IF xExecute THEN
    xExecute := FALSE;           // Flanke ist abgegeben
ELSIF xPending AND NOT xBusy THEN
    xExecute := TRUE;
    xPending := FALSE;
END_IF
END_FUNCTION_BLOCK
