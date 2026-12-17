// Hilfsbaustein: merkt sich eine Anforderung (Flanke xRequest) und gibt sie als Flanke xExecute
// an einen PAMB.FB_MbValue weiter, sobald dieser nicht beschaeftigt ist. So geht ein Neuschreiben
// nach Wiederkehr des Geraets nicht verloren, wenn der Wert-Baustein gerade arbeitet.
{attribute 'hide'}
FUNCTION_BLOCK FB_SsTrigger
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
rtRequest(CLK := xRequest);
IF rtRequest.Q THEN
    xPending := TRUE;
END_IF
IF xExecute THEN
    xExecute := FALSE;           // Flanke ist abgegeben
ELSIF xPending AND NOT xBusy THEN
    xExecute := TRUE;
    xPending := FALSE;
END_IF
END_FUNCTION_BLOCK
