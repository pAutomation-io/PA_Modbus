PROGRAM PRG_Solidot
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Baustein:		PRG_Solidot
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Zusatz zur Bibliothek PA_Modbus_IO (PAMBIO): Solidot-Koppler mit 32 Ein- und 32 Ausgaengen direkt am Netzwerk.
Der Koppler ist selbst der Kopf, die Module melden sich ueber itfConnector und ihren Steckplatz an.
Wird nicht nachgebildet und laeuft nur mit GVL_Param.xSolidotAktiv = TRUE und xSimulation = FALSE.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			27.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR
    xFreigabe : BOOL;                                   // online setzen: Ausgaenge duerfen schalten
    xAktiv    : BOOL;
    fbKopf    : PAMBIO.FB_SolidotXB6_MT2002ST;
    fbDI      : PAMBIO.FB_SolidotXB6_3200B;
    fbDO      : PAMBIO.FB_SolidotXB6_0032B;
END_VAR

// Nur an echten Geraeten und nur, wenn ein Koppler vorhanden ist
xAktiv := GVL_Param.xSolidotAktiv AND NOT GVL_Param.xSimulation;

// Kopf zuerst, er haelt die TCP-Verbindung
fbKopf(xEnable := xAktiv, sIpAddress := GVL_Param.sSolidotIp, xReleaseOutputs := xFreigabe);

// Module in der Reihenfolge der Steckplaetze
fbDI(itfConnector := fbKopf, uiSlot := 1, xEnable := xAktiv);
fbDO(itfConnector := fbKopf, uiSlot := 2, xEnable := xAktiv);

// Meldeleuchten: Ausgang 1 Anlage in Betrieb, Ausgang 2 Stoerung, Ausgang 3 folgt Eingang 1
fbDO.axDO[1] := GVL_Anlage.eZustand = E_AnlageZustand.BETRIEB;
fbDO.axDO[2] := GVL_Anlage.eZustand = E_AnlageZustand.STOERUNG;
fbDO.axDO[3] := fbDI.axDI[1];
END_PROGRAM
