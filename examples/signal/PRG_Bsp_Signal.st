PROGRAM PRG_Bsp_Signal
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Baustein:		PRG_Bsp_Signal
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Beispiel zur Signalaufbereitung an zwei romod-Modulen (PA_Modbus_Romutec).
Kanal 1: aktiver Fuehler 0..10 V = -50..150 Grad C mit Filter und Ersatzwert, DO 1 invertiert.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			27.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR
    fbHead    : PAMB.FB_MbRtuMaster;
    fbAI      : PAMBR.FB_Romod8AI;
    fbDO      : PAMBR.FB_Romod8DO;
    xInit     : BOOL;
    rAussen   : REAL;                     // Aussentemperatur, fertig aufbereitet
    xStoerung : BOOL;                     // Fuehler ausserhalb der Grenzen
END_VAR
// Einmal beim Start: Aufbereitung einstellen. Alles andere bleibt auf Vorgabe, also unveraendert
IF NOT xInit THEN
    fbAI.astAi[1].xTwoPoint    := TRUE;       // 0..10 V auf -50..150 Grad C
    fbAI.astAi[1].rX1          := 0.0;
    fbAI.astAi[1].rX2          := 10.0;
    fbAI.astAi[1].rY1          := -50.0;
    fbAI.astAi[1].rY2          := 150.0;
    fbAI.astAi[1].rOffset      := -0.3;       // Abgleich vor Ort
    fbAI.astAi[1].xLimit       := TRUE;       // ausserhalb -40..60 Grad C: Ersatzwert 5 Grad C
    fbAI.astAi[1].rMin         := -40.0;
    fbAI.astAi[1].rMax         := 60.0;
    fbAI.astAi[1].eLimitMode   := PAMB.E_MbLimitMode.REPLACEMENT;
    fbAI.astAi[1].rReplacement := 5.0;
    fbAI.astAi[1].xFilter      := TRUE;
    fbAI.astAi[1].tFilter      := T#30S;
    fbDO.astDo[1].xInvert      := TRUE;       // Oeffner am Relais 1
    xInit := TRUE;
END_IF

// Kopf und Module aufrufen
fbHead(xEnable := TRUE);                  // Schnittstelle und Baudrate wie in der Anlage einstellen
fbAI(itfMaster := fbHead, byUnitId := 1);
fbDO(itfMaster := fbHead, byUnitId := 5);

// Ergebnis verwenden
rAussen   := fbAI.arValue[1];
xStoerung := fbAI.axLimitAlarm[1];
END_PROGRAM
