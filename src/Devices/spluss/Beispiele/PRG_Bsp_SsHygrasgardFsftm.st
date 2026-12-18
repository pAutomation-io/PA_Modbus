PROGRAM PRG_Bsp_SsHygrasgardFsftm
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		Beispiel zu PA_Modbus_SplusS (Namespace PAMBS), benoetigt PA_Modbus (PAMB)
Baustein:		PRG_Bsp_SsHygrasgardFsftm
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Beispiel: HYGRASGARD FSFTM-Modbus Raumfuehler fuer Schalterprogramme, Adresse 4.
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
    fbFsftm      : FB_SsHygrasgardFsftm;
    stStatus     : ST_SsStatus;                   // Online / Fehler fuer GVL
    rTemp        : REAL;                          // Temperatur, Abtastung 4 s [Grad C]
    rTemp32s     : REAL;                          // Temperatur, Filter 32 s
    rHumidity    : REAL;                          // rel. Feuchte, Abtastung 4 s [% rF]
    rHumidity32s : REAL;                          // rel. Feuchte, Filter 32 s
END_VAR

// Kopf Modbus RTU (Einstellungen wie am Geraet)
fbRtu(
    xEnable   := TRUE,
    ePort     := SYS_COM_PORTS.SYS_COMPORT1,
    eBaudrate := SYS_COM_BAUDRATE.SYS_BR_9600,
    eParity   := SYS_COM_PARITY.SYS_NOPARITY,
    eStopBits := SYS_COM_STOPBITS.SYS_ONESTOPBIT);

// Geraet aufrufen
fbFsftm(
    itfMaster := fbRtu,
    xEnable   := TRUE,
    byUnitId  := 4,
    tInterval := T#2S);

// Messwerte uebernehmen
rTemp        := fbFsftm.rTemp;
rTemp32s     := fbFsftm.rTemp32s;
rHumidity    := fbFsftm.rHumidity;
rHumidity32s := fbFsftm.rHumidity32s;

// Status fuer GVL / Visualisierung
stStatus := fbFsftm.GetStatus();
END_PROGRAM
