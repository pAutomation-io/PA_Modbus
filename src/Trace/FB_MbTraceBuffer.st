FUNCTION_BLOCK FB_MbTraceBuffer
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus (Namespace PAMB)
Baustein:		FB_MbTraceBuffer
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Ringpuffer fuer den Mitschnitt eines Kopfs (GVL_MbConst.MB_TRACE_SIZE Eintraege).
Der Kopf schreibt mit Start und AddEntry, FB_MbTraceServer liest ueber den Kopf mit Read.
Ist der Puffer voll, werden neue Eintraege verworfen und gezaehlt, der Kopf wartet nie.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			27.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR_OUTPUT
    xActive  : BOOL;      // Mitschnitt laeuft
    udiLost  : UDINT;     // verworfene Eintraege seit dem Einschalten
END_VAR
VAR
    aEntries : ARRAY[0..GVL_MbConst.MB_TRACE_SIZE - 1] OF ST_MbTrace;
    uiHead   : UINT;
    uiTail   : UINT;
    tStart   : TIME;
END_VAR
;

METHOD AddEntry
// Ergebnis eines Sendeversuchs oder ein fremdes Telegramm eintragen
VAR_INPUT
    eError  : E_MbError;
    uiTry   : UINT;
    pTx     : POINTER TO BYTE;
    uiTxLen : UINT;
    pRx     : POINTER TO BYTE;
    uiRxLen : UINT;
    pPeer   : POINTER TO BYTE;    // 4 Byte IP-Adresse oder 0
END_VAR
VAR
    uiNext  : UINT;
    k       : UINT;
END_VAR

IF NOT xActive THEN
    RETURN;
END_IF

// Puffer voll: verwerfen statt warten
uiNext := (uiHead + 1) MOD GVL_MbConst.MB_TRACE_SIZE;
IF uiNext = uiTail THEN
    udiLost := udiLost + 1;
    RETURN;
END_IF

// Eintrag fuellen, erst danach freigeben
aEntries[uiHead].eError := eError;
aEntries[uiHead].byTry := UINT_TO_BYTE(uiTry);
aEntries[uiHead].udiTimeMs := TIME_TO_UDINT(TIME() - tStart);
aEntries[uiHead].uiTxLen := MIN(uiTxLen, GVL_MbConst.MB_ADU_SIZE);
aEntries[uiHead].uiRxLen := MIN(uiRxLen, GVL_MbConst.MB_ADU_SIZE);
FOR k := 0 TO 3 DO
    IF pPeer <> 0 THEN
        aEntries[uiHead].abyPeer[k] := pPeer[k];
    ELSE
        aEntries[uiHead].abyPeer[k] := 0;
    END_IF
END_FOR
k := 0;
WHILE k < aEntries[uiHead].uiTxLen DO
    aEntries[uiHead].abyTx[k] := pTx[k];
    k := k + 1;
END_WHILE
k := 0;
WHILE k < aEntries[uiHead].uiRxLen DO
    aEntries[uiHead].abyRx[k] := pRx[k];
    k := k + 1;
END_WHILE
uiHead := uiNext;
END_METHOD

METHOD Enable
// Ein- oder ausschalten; beim Einschalten alte Eintraege verwerfen
VAR_INPUT
    xOn : BOOL;
END_VAR

IF xOn AND NOT xActive THEN
    uiTail := uiHead;
    udiLost := 0;
END_IF
xActive := xOn;
END_METHOD

METHOD Read : BOOL
// Aeltesten Eintrag nach pEntry kopieren und entfernen; FALSE, wenn keiner da ist
VAR_INPUT
    pEntry : POINTER TO ST_MbTrace;
END_VAR

Read := FALSE;
IF pEntry = 0 OR uiHead = uiTail THEN
    RETURN;
END_IF
pEntry^ := aEntries[uiTail];
uiTail := (uiTail + 1) MOD GVL_MbConst.MB_TRACE_SIZE;
Read := TRUE;
END_METHOD

METHOD Start
// Beim Senden aufrufen: Beginn der Zeitmessung

tStart := TIME();
END_METHOD
END_FUNCTION_BLOCK
