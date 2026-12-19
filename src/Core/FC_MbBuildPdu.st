{attribute 'hide'}
FUNCTION FC_MbBuildPdu : UINT
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus (Namespace PAMB)
Baustein:		FC_MbBuildPdu
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Baut die Modbus-PDU (Funktionscode + Daten) fuer einen Auftrag in den Puffer pBuf.
Unterstuetzt die Funktionscodes 1..6, 15 und 16.
Rueckgabe: Laenge der PDU in Byte, 0 bei ungueltigem Auftrag oder zu kleinem Puffer.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			19.12.2026		Jens Pasch (pAutomation.io)						Erstellung (Stand PA_Modbus 1.0.1.0)

####################################################################################################################*)
VAR_INPUT
    pJob     : POINTER TO ST_MbJob;    // Auftrag mit Funktionscode, Adresse, Anzahl und Schreibdaten
    pBuf     : POINTER TO BYTE;        // Zielpuffer fuer die PDU
    uiBufLen : UINT;                   // Groesse des Zielpuffers in Byte
END_VAR
VAR
    i : UINT;
END_VAR

// Eingaben pruefen, ohne gueltigen Auftrag bleibt die Laenge 0
FC_MbBuildPdu := 0;
IF pJob = 0 OR pBuf = 0 OR uiBufLen < 6 THEN
    RETURN;
END_IF

// Kopf der PDU: Funktionscode und Startadresse (High-Byte zuerst)
pBuf[0] := pJob^.byFunction;
pBuf[1] := WORD_TO_BYTE(SHR(UINT_TO_WORD(pJob^.uiAddress), 8));
pBuf[2] := WORD_TO_BYTE(UINT_TO_WORD(pJob^.uiAddress));

// Datenteil je nach Funktionscode
CASE pJob^.byFunction OF
1, 2, 3, 4:
    // Lesen: Anzahl Coils bzw. Register
    pBuf[3] := WORD_TO_BYTE(SHR(UINT_TO_WORD(pJob^.uiQuantity), 8));
    pBuf[4] := WORD_TO_BYTE(UINT_TO_WORD(pJob^.uiQuantity));
    FC_MbBuildPdu := 5;

5, 6:
    // Einzelnen Coil bzw. einzelnes Register schreiben: 2 Byte Wert
    IF pJob^.uiDataLen < 2 THEN
        RETURN;
    END_IF
    pBuf[3] := pJob^.abyData[0];
    pBuf[4] := pJob^.abyData[1];
    FC_MbBuildPdu := 5;

15, 16:
    // Mehrere Coils bzw. Register schreiben: Anzahl, Bytezahl, Daten
    IF pJob^.uiDataLen = 0 OR pJob^.uiDataLen > 246 OR (6 + pJob^.uiDataLen) > uiBufLen THEN
        RETURN;
    END_IF
    pBuf[3] := WORD_TO_BYTE(SHR(UINT_TO_WORD(pJob^.uiQuantity), 8));
    pBuf[4] := WORD_TO_BYTE(UINT_TO_WORD(pJob^.uiQuantity));
    pBuf[5] := UINT_TO_BYTE(pJob^.uiDataLen);
    FOR i := 0 TO pJob^.uiDataLen - 1 DO
        pBuf[6 + i] := pJob^.abyData[i];
    END_FOR
    FC_MbBuildPdu := 6 + pJob^.uiDataLen;
END_CASE
END_FUNCTION
