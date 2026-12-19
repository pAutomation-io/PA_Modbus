PROGRAM PRG_Bsp_SsRymaskon700
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		Beispiel zu PA_Modbus_SplusS (Namespace PAMBS), benoetigt PA_Modbus (PAMB)
Baustein:		PRG_Bsp_SsRymaskon700
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Beispiel: RYMASKON 700 Interface-Modbus (z. B. 712-MOD-RH), Adresse 13. Nenn-Solltemperatur 21 Grad C.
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
    fbRym7       : FB_SsRymaskon700;
    stStatus     : ST_SsStatus;                   // Online / Fehler fuer GVL
    rTempInternal : REAL;                         // interner Sensor (Sensor 3)
    rTempRi1     : REAL;                          // Sensor 1 (RI1)
    rTempRi2     : REAL;                          // Sensor 2 (RI2)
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
fbRym7(
    itfMaster        := fbRtu,
    xEnable          := TRUE,
    byUnitId         := 13,
    tInterval        := T#2S,
    xWriteSetpoint   := TRUE,
    rSetpointNominal := 21.0);

// Messwerte uebernehmen
rTempInternal   := fbRym7.rTempInternal;
rTempRi1        := fbRym7.rTempRi1;
rTempRi2        := fbRym7.rTempRi2;
rSetpointActive := fbRym7.rSetpointActive;

// Status fuer GVL / Visualisierung
stStatus := fbRym7.GetStatus();
END_PROGRAM
