FUNCTION_BLOCK FB_TestKopf IMPLEMENTS PAMB.I_MbMaster
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Baustein:		FB_TestKopf
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Kopf ohne Netzwerk: fuehrt Auftraege sofort auf einem Speicherabbild aus. Nur fuer Tests in der Simulation.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			27.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR_OUTPUT
    fbImage : PAMB.FB_MbSlaveImage;
END_VAR
VAR
    abyReq  : ARRAY[0..299] OF BYTE;
    abyResp : ARRAY[0..299] OF BYTE;
END_VAR
;

METHOD Submit : BOOL
VAR_INPUT
    pJob : POINTER TO PAMB.ST_MbJob;
END_VAR
VAR
    uiLen : UINT;
    uiK   : UINT;
END_VAR
Submit := TRUE;
// Anfrage wie auf der Leitung zusammensetzen
abyReq[0] := pJob^.byFunction;
abyReq[1] := UINT_TO_BYTE(pJob^.uiAddress / 256);
abyReq[2] := UINT_TO_BYTE(pJob^.uiAddress MOD 256);
abyReq[3] := UINT_TO_BYTE(pJob^.uiQuantity / 256);
abyReq[4] := UINT_TO_BYTE(pJob^.uiQuantity MOD 256);
uiLen := 5;
IF pJob^.byFunction = 5 OR pJob^.byFunction = 6 THEN
    abyReq[3] := pJob^.abyData[0];
    abyReq[4] := pJob^.abyData[1];
ELSIF pJob^.byFunction = 15 OR pJob^.byFunction = 16 THEN
    abyReq[5] := UINT_TO_BYTE(pJob^.uiDataLen);
    FOR uiK := 1 TO pJob^.uiDataLen DO
        abyReq[5 + uiK] := pJob^.abyData[uiK - 1];
    END_FOR
    uiLen := 6 + pJob^.uiDataLen;
END_IF
uiLen := fbImage.ProcessPdu(pReq := ADR(abyReq), uiReqLen := uiLen, pResp := ADR(abyResp));
// Antwort uebernehmen
IF (abyResp[0] AND 16#80) <> 0 THEN
    pJob^.byException := abyResp[1];
    pJob^.eError := PAMB.E_MbError.EXCEPTION;
    pJob^.eState := PAMB.E_MbJobState.ERROR;
    RETURN;
END_IF
IF pJob^.byFunction <= 4 THEN
    pJob^.uiDataLen := BYTE_TO_UINT(abyResp[1]);
    FOR uiK := 1 TO pJob^.uiDataLen DO
        pJob^.abyData[uiK - 1] := abyResp[1 + uiK];
    END_FOR
END_IF
pJob^.eError := PAMB.E_MbError.NONE;
pJob^.eState := PAMB.E_MbJobState.DONE;
END_METHOD

PROPERTY_GET IsConnected : BOOL
IsConnected := TRUE;
END_PROPERTY
END_FUNCTION_BLOCK
