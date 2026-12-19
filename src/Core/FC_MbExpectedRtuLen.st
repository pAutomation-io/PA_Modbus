{attribute 'hide'}
FUNCTION FC_MbExpectedRtuLen : UINT
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus (Namespace PAMB)
Baustein:		FC_MbExpectedRtuLen
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Erwartete Laenge einer RTU-Antwort (Adresse + PDU + CRC) aus den bisher empfangenen Bytes.
Rueckgabe 0 = noch nicht bestimmbar (zu wenige Bytes empfangen).

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			19.12.2026		Jens Pasch (pAutomation.io)						Erstellung (Stand PA_Modbus 1.0.1.0)

####################################################################################################################*)
VAR_INPUT
    pRx        : POINTER TO BYTE;   // Empfangspuffer
    uiRxLen    : UINT;              // bisher empfangene Byte
    byFunction : BYTE;              // Funktionscode der Anfrage
END_VAR

// Mindestens Adresse und Funktionscode noetig
FC_MbExpectedRtuLen := 0;
IF uiRxLen < 2 THEN
    RETURN;
END_IF

// Exception-Antwort hat immer feste Laenge
IF (pRx[1] AND 16#80) <> 0 THEN
    FC_MbExpectedRtuLen := 5;                 // Adresse, FC|80, Exception, CRC
    RETURN;
END_IF

// Laenge je Funktionscode
CASE byFunction OF
1, 2, 3, 4:
    // Lesen: Laenge ergibt sich aus der Bytezahl im dritten Byte
    IF uiRxLen >= 3 THEN
        FC_MbExpectedRtuLen := 5 + BYTE_TO_UINT(pRx[2]);   // Adresse, FC, Anzahl, Daten, CRC
    END_IF
5, 6, 15, 16:
    // Schreiben: Echo mit fester Laenge
    FC_MbExpectedRtuLen := 8;
ELSE
    FC_MbExpectedRtuLen := 5;
END_CASE
END_FUNCTION
