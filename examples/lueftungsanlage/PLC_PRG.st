PROGRAM PLC_PRG
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Baustein:		PLC_PRG
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Beispiel zu PA_Modbus 1.1.0.0 mit PA_Modbus_Romutec, PA_Modbus_Devices und PA_Modbus_IO: kleine Lueftungsanlage mit
Brandschutzklappen, Ventilator, Heizventil und Heizungspumpe. Laeuft ab Werk in der Simulation ohne Geraete.
Ausprobieren: Online > Simulation, einloggen, starten, GVL_Anlage oeffnen und xAnlageEin auf TRUE schreiben.
Fehler ausloesen: GVL_Sim, z. B. xKlappeFaellt. Echte Geraete: GVL_Param anpassen und xSimulation := FALSE.
Die Reihenfolge der Aufrufe ist wichtig: Koepfe vor den Geraeten, alles in derselben Task.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			27.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR
END_VAR

PRG_Kommunikation();      // Modbus-Koepfe
PRG_Geraete();            // Geraetebausteine
PRG_Diagnose();           // Messwerte und Status sammeln
PRG_Anlage();             // Steuerung und Regelung
PRG_Simulation();         // nachgebildete Anlage
{IF NOT defined (IsSimulationMode)}
PRG_Solidot();            // Zusatz: Solidot-Koppler, nicht in der Simulation von CODESYS
{END_IF}

// Quittierung gilt genau einen Zyklus
GVL_Anlage.xQuittieren := FALSE;
END_PROGRAM
