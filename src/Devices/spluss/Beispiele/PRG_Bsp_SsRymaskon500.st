PROGRAM PRG_Bsp_SsRymaskon500
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		Beispiel zu PA_Modbus_SplusS (Namespace PAMBS), benoetigt PA_Modbus (PAMB)
Baustein:		PRG_Bsp_SsRymaskon500
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Beispiel: RYMASKON 500 Thermostat-Modbus (z. B. 512-MOD-RH), Adresse 12. Nenn-Solltemperatur 21 Grad C.
Aufruf: zyklisch in einer Task (z. B. MainTask, 10..20 ms). Der Kopf fbRtu kann fuer alle
Geraete am selben RS-485-Strang gemeinsam genutzt werden (je Geraet eigene byUnitId).
Baudrate, Paritaet und Adresse an die Einstellung des Geraets anpassen (DIP-Schalter bzw. Menue).
Mit eingebundener Bibliothek die Geraetetypen mit PAMBS. qualifizieren (z. B. PAMBS.FB_SsThermasgard).

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR
    fbRtu        : PAMB.FB_MbRtuMaster;           // Kopf Modbus RTU (RS-485)
    fbRym5       : FB_SsRymaskon500;
    stStatus     : ST_SsStatus;                   // Online / Fehler fuer GVL
    rTempInternal : REAL;                         // Temperatur interner Sensor
    rTempRi1     : REAL;                          // RI1 (NTC10K)
    rTempRi2     : REAL;                          // RI2 (NTC10K)
    rSetpointActive : REAL;                       // aktuell berechnete Solltemperatur
END_VAR

// Kopf Modbus RTU (Einstellungen wie am Geraet)
fbRtu(
    xEnable   := TRUE,
    ePort     := SYS_COM_PORTS.SYS_COMPORT1,
    eBaudrate := SYS_COM_BAUDRATE.SYS_BR_9600,
    eParity   := SYS_COM_PARITY.SYS_NOPARITY,
    eStopBits := SYS_COM_STOPBITS.SYS_ONESTOPBIT);

// Geraet aufrufen
fbRym5(
    itfMaster        := fbRtu,
    xEnable          := TRUE,
    byUnitId         := 12,
    tInterval        := T#2S,
    xWriteSetpoints  := TRUE,
    rSetpointNominal := 21.0);

// Messwerte uebernehmen
rTempInternal   := fbRym5.rTempInternal;
rTempRi1        := fbRym5.rTempRi1;
rTempRi2        := fbRym5.rTempRi2;
rSetpointActive := fbRym5.rSetpointActive;

// Status fuer GVL / Visualisierung
stStatus := fbRym5.GetStatus();
END_PROGRAM
