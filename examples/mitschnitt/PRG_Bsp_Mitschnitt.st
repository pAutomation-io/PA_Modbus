PROGRAM PRG_Bsp_Mitschnitt
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Baustein:		PRG_Bsp_Mitschnitt
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Modbus-Mitschnitt fuer das Webinterface der IPC Box: RTU-Kopf, TCP-Kopf und TCP-Slave an einem FB_MbTraceServer.
Mehr braucht das Programm nicht, ein- und ausgeschaltet wird im Webinterface unter Modbus-Log.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			27.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR
    fbRtu    : PAMB.FB_MbRtuMaster := (xEnable := TRUE);
    fbTcp    : PAMB.FB_MbTcpMaster := (xEnable := TRUE, sIpAddress := '192.168.0.100');
    fbSlave  : PAMB.FB_MbTcpSlave := (xEnable := TRUE);
    fbImage  : PAMB.FB_MbSlaveImage;
    fbWert   : PAMB.FB_MbValue;
    fbTrace  : PAMB.FB_MbTraceServer;
    iWert    : INT;
END_VAR
// Koepfe zuerst, dann die Werte
fbRtu();
fbTcp();
fbSlave(itfImage := fbImage);
fbWert(itfMaster := fbRtu, anyValue := iWert, byUnitId := 1, eArea := PAMB.E_MbArea.INPUT_REGISTER,
       uiAddress := 0, eDataType := PAMB.E_MbDataType.INT_, eMode := PAMB.E_MbMode.READ_CYCLIC, tInterval := T#1S);

// Mitschnitt: alle Koepfe dieser Task eintragen, Aufruf am Ende
fbTrace.aitfSource[0] := fbRtu;
fbTrace.aitfSource[1] := fbTcp;
fbTrace.aitfSource[2] := fbSlave;
fbTrace();
END_PROGRAM
