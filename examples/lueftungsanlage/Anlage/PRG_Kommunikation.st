PROGRAM PRG_Kommunikation
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Baustein:		PRG_Kommunikation
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Waehlt den Weg zu den Geraeten: itfTcp und itfRtu zeigen auf die echten Koepfe in PRG_Koepfe oder, mit
GVL_Param.xSimulation, auf die nachgebildeten. Die Geraetebausteine in PRG_Geraete bleiben dabei gleich.
In der Simulation von CODESYS (Online > Simulation) gelten immer die nachgebildeten Koepfe.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			27.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR_OUTPUT
    itfTcp     : PAMB.I_MbMaster;         // Kopf fuer die Geraete hinter dem Gateway
    itfRtu     : PAMB.I_MbMaster;         // Kopf fuer die Geraete an RS485
END_VAR
VAR
    fbSimTcp   : FB_SimKopf;
    fbSimRtu   : FB_SimKopf;
END_VAR

// Nachgebildete Koepfe mit den Ausfaellen aus GVL_Sim
fbSimTcp.axAusfall[GVL_Param.UNIT_BSK] := GVL_Sim.xAusfallBsk;
fbSimTcp();
fbSimRtu(axAusfall := GVL_Sim.axAusfallRtu);

{IF defined (IsSimulationMode)}
// Simulation in CODESYS: immer die nachgebildeten Koepfe
GVL_Param.xSimulation := TRUE;
{ELSE}
// Steuerung: echte Koepfe aufrufen, sie bleiben mit xSimulation gesperrt
PRG_Koepfe();
itfTcp := PRG_Koepfe.fbTcpKopf;
itfRtu := PRG_Koepfe.fbRtuKopf;
{END_IF}

// Nachgebildete Geraete gewaehlt
IF GVL_Param.xSimulation THEN
    itfTcp := fbSimTcp;
    itfRtu := fbSimRtu;
END_IF
END_PROGRAM
