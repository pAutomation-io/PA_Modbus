INTERFACE I_MbTraceSource
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus (Namespace PAMB)
Baustein:		I_MbTraceSource
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Quelle fuer den Modbus-Mitschnitt, umgesetzt von FB_MbTcpMaster, FB_MbRtuMaster und FB_MbTcpSlave.
FB_MbTraceServer schaltet den Mitschnitt darueber ein und holt die Eintraege ab.
Bewusst getrennt von I_MbMaster, damit Geraetebausteine und eigene Koepfe unveraendert bleiben.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			27.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)

METHOD ScanStart : BOOL
// Busscan von byFrom bis byTo beginnen; FALSE, wenn nicht moeglich (nur FB_MbRtuMaster kann scannen)
VAR_INPUT
    byFrom : BYTE;
    byTo   : BYTE;
END_VAR
END_METHOD

METHOD ScanStatus : BOOL
// Stand des Busscans nach pStatus kopieren; FALSE, wenn der Kopf nicht scannen kann
VAR_INPUT
    pStatus : POINTER TO ST_MbScan;
END_VAR
END_METHOD

METHOD ScanStop
// Busscan abbrechen
END_METHOD

METHOD TraceEnable
// Mitschnitt ein- oder ausschalten; ausgeschaltet entsteht im Kopf kein Aufwand
VAR_INPUT
    xOn : BOOL;
END_VAR
END_METHOD

METHOD TraceRead : BOOL
// Aeltesten Eintrag nach pEntry kopieren und entfernen; FALSE, wenn keiner da ist
VAR_INPUT
    pEntry : POINTER TO ST_MbTrace;
END_VAR
END_METHOD

PROPERTY_GET TraceLost : UDINT
// Eintraege, die seit dem Einschalten wegen vollem Puffer verworfen wurden
END_PROPERTY

PROPERTY_GET TraceName : STRING(40)
// Name: RTU:<Port-Nummer>, TCP:<IP-Adresse>:<Port> bzw. SLAVE:<Port>
END_PROPERTY
END_INTERFACE
