{attribute 'hide'}
FUNCTION FC_MbParsePdu : E_MbError
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus (Namespace PAMB)
Baustein:		FC_MbParsePdu
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Wertet die Antwort-PDU eines Slaves aus und legt gelesene Daten im Auftrag ab.
Prueft Funktionscode, Exception-Antwort, Bytezahl und bei Schreibauftraegen die zurueckgemeldete Adresse.
Rueckgabe: E_MbError.NONE bei gueltiger Antwort, EXCEPTION (Code in pJob^.byException) oder INVALID_RESPONSE.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			19.12.2026		Jens Pasch (pAutomation.io)						Erstellung (Stand PA_Modbus 1.0.1.0)

####################################################################################################################*)
VAR_INPUT
    pJob  : POINTER TO ST_MbJob;   // zugehoeriger Auftrag, nimmt die gelesenen Daten auf
    pPdu  : POINTER TO BYTE;       // empfangene PDU (ab Funktionscode)
    uiLen : UINT;                  // Laenge der PDU in Byte
END_VAR
VAR
    uiByteCount : UINT;
    uiExpected  : UINT;
    uiEchoAddr  : UINT;
    i           : UINT;
END_VAR

// Vorbelegung: ungueltige Antwort, Eingaben pruefen
FC_MbParsePdu := E_MbError.INVALID_RESPONSE;
IF pJob = 0 OR pPdu = 0 OR uiLen < 2 THEN
    RETURN;
END_IF

// Exception-Antwort: Funktionscode mit gesetztem Bit 7, danach Exception-Code
IF pPdu[0] = (pJob^.byFunction OR 16#80) THEN
    pJob^.byException := pPdu[1];
    FC_MbParsePdu := E_MbError.EXCEPTION;
    RETURN;
END_IF

// Antwort muss zum angefragten Funktionscode passen
IF pPdu[0] <> pJob^.byFunction THEN
    RETURN;
END_IF

// Datenteil je nach Funktionscode auswerten
CASE pJob^.byFunction OF
1, 2:
    // Coils / diskrete Eingaenge: ein Bit je Element, aufgerundet auf ganze Byte
    uiExpected := (pJob^.uiQuantity + 7) / 8;
    uiByteCount := BYTE_TO_UINT(pPdu[1]);
    IF uiByteCount <> uiExpected OR uiLen < 2 + uiByteCount THEN
        RETURN;
    END_IF
    FOR i := 0 TO uiByteCount - 1 DO
        pJob^.abyData[i] := pPdu[2 + i];
    END_FOR
    pJob^.uiDataLen := uiByteCount;

3, 4:
    // Holding- / Input-Register: 2 Byte je Register
    uiExpected := pJob^.uiQuantity * 2;
    uiByteCount := BYTE_TO_UINT(pPdu[1]);
    IF uiByteCount <> uiExpected OR uiLen < 2 + uiByteCount THEN
        RETURN;
    END_IF
    FOR i := 0 TO uiByteCount - 1 DO
        pJob^.abyData[i] := pPdu[2 + i];
    END_FOR
    pJob^.uiDataLen := uiByteCount;

5, 6, 15, 16:
    // Schreibbestaetigung: zurueckgemeldete Startadresse muss passen
    IF uiLen < 5 THEN
        RETURN;
    END_IF
    uiEchoAddr := BYTE_TO_UINT(pPdu[1]) * 256 + BYTE_TO_UINT(pPdu[2]);
    IF uiEchoAddr <> pJob^.uiAddress THEN
        RETURN;
    END_IF
ELSE
    // nicht unterstuetzter Funktionscode
    RETURN;
END_CASE

// Antwort gueltig
FC_MbParsePdu := E_MbError.NONE;
END_FUNCTION
