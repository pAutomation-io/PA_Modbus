PROGRAM PRG_Koepfe
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Baustein:		PRG_Koepfe
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Die beiden Modbus-Koepfe der Anlage: TCP zum Gateway vor den Brandschutzklappen, RTU zu den uebrigen Geraeten.
Alle Geraete am RTU-Kopf muessen auf dieselbe Baudrate und Paritaet eingestellt sein.
Eigener Baustein, weil die Simulation in CODESYS kein Netzwerk und keine Schnittstellen kennt und die Koepfe dort
nicht laden kann. PRG_Kommunikation ruft ihn deshalb nur auf der Steuerung auf.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			27.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR_OUTPUT
    fbTcpKopf  : PAMB.FB_MbTcpMaster;
    fbRtuKopf  : PAMB.FB_MbRtuMaster;
END_VAR

// TCP-Kopf, bei nachgebildeten Geraeten gesperrt
fbTcpKopf(
    xEnable    := NOT GVL_Param.xSimulation,
    sIpAddress := GVL_Param.sGatewayIp,
    uiPort     := GVL_Param.uiGatewayPort);

// RTU-Kopf, bei nachgebildeten Geraeten gesperrt.
// Port 1 = Linux.Devicefile.1 in CODESYSControl_User.cfg, Abschnitt [SysCom]
fbRtuKopf(
    xEnable    := NOT GVL_Param.xSimulation,
    ePort      := SysCom.SYS_COM_PORTS.SYS_COMPORT1,
    eBaudrate  := SysCom.SYS_COM_BAUDRATE.SYS_BR_38400,
    eParity    := SysCom.SYS_COM_PARITY.SYS_EVENPARITY,
    eStopBits  := SysCom.SYS_COM_STOPBITS.SYS_ONESTOPBIT);

// Diagnose anzeigen
GVL_Anlage.stDiagTcp := fbTcpKopf.stDiag;
GVL_Anlage.stDiagRtu := fbRtuKopf.stDiag;
END_PROGRAM
