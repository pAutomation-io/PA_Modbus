PROGRAM PRG_Bsp_FbmBsk
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		Beispiel zu PA_Modbus_Romutec (Namespace PAMBR), benoetigt PA_Modbus (PAMB)
Baustein:		PRG_Bsp_FbmBsk
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Beispiel: zwei Brandschutzklappen am romutec FBM-4DI2DO-R (Adresse 10) und ein FBM-8DI (Adresse 11) hinter einem
Gateway Modbus TCP/RTU, z. B. Waveshare RS485 TO ETH (B). Am Gateway das Protokoll "Modbus TCP<-->RTU" waehlen (Port 502),
Baudrate 9600 bis 57600, Paritaet wie am Modul (Dip 3/4: OFF/OFF = 8N1, OFF/ON = 8E1, ON/OFF = 8O1).
Ohne Gateway: FB_MbRtuMaster statt FB_MbTcpMaster aufrufen und an itfMaster anschliessen, sonst bleibt alles gleich.
Inbetriebnahme: xWriteConfig einmal auf TRUE setzen, danach muss fbBsk.xConfigMismatch FALSE sein.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			27.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR
    fbGateway    : PAMB.FB_MbTcpMaster;           // Kopf fuer alle Module hinter dem Gateway
    fbBsk        : PAMBR.FB_Fbm4DI2DOR;
    fbDI         : PAMBR.FB_Fbm8DI;
    axKlappeAuf  : ARRAY[1..2] OF BOOL;           // Befehl aus der Anlage, TRUE = AUF
    xLuftFrei    : BOOL;                          // beide Klappen offen und ohne Fehler
    xClearFaults : BOOL;
    xWriteConfig : BOOL;                          // online setzen: Konfiguration einmal schreiben
END_VAR

// Kopf zuerst aufrufen
fbGateway(
    xEnable    := TRUE,
    sIpAddress := '192.168.1.200',
    uiPort     := 502);

// Konfiguration: beide Klappen ueberwachen, Zeiten in Sekunden an die Klappen anpassen
fbBsk.stConfig.wBskMonitor := 16#0003;
fbBsk.stConfig.auiMaxOpen[1]  := 150;
fbBsk.stConfig.auiMaxOpen[2]  := 150;
fbBsk.stConfig.auiMaxClose[1] := 30;
fbBsk.stConfig.auiMaxClose[2] := 30;

// Klappenmodul
fbBsk.axDO[1] := axKlappeAuf[1];
fbBsk.axDO[2] := axKlappeAuf[2];
fbBsk(
    itfMaster    := fbGateway,
    byUnitId     := 10,
    tInterval    := T#500MS,
    xClearFaults := xClearFaults,
    xWriteConfig := xWriteConfig);

// Meldemodul
fbDI(
    itfMaster := fbGateway,
    byUnitId  := 11,
    tInterval := T#500MS);

// Flanke zuruecksetzen
xWriteConfig := FALSE;

// Freigabe fuer die Lueftung nur bei zwei offenen Klappen ohne Fehler
xLuftFrei := fbBsk.astBsk[1].eState = PAMBR.E_FbmBskState.OPEN
    AND fbBsk.astBsk[2].eState = PAMBR.E_FbmBskState.OPEN
    AND NOT fbBsk.xBskFault;
END_PROGRAM
