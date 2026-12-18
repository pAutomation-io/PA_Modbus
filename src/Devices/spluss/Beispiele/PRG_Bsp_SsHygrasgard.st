PROGRAM PRG_Bsp_SsHygrasgard
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		Beispiel zu PA_Modbus_SplusS (Namespace PAMBS), benoetigt PA_Modbus (PAMB)
Baustein:		PRG_Bsp_SsHygrasgard
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Beispiel: HYGRASGARD xx-Modbus (z. B. KFTF) Feuchte-/Temperaturfuehler, Adresse 3.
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
    fbHyg        : FB_SsHygrasgard;
    stStatus     : ST_SsStatus;                   // Online / Fehler fuer GVL
    rTemp        : REAL;                          // Temperatur, Abtastung 4 s [Grad C | Grad F]
    rTemp32s     : REAL;                          // Temperatur, Filter 32 s
    rHumidity    : REAL;                          // relative Feuchte, Abtastung 4 s [% rF]
    rHumidity32s : REAL;                          // relative Feuchte, Filter 32 s
END_VAR

// Kopf Modbus RTU (Einstellungen wie am Geraet)
fbRtu(
    xEnable   := TRUE,
    ePort     := SYS_COM_PORTS.SYS_COMPORT1,
    eBaudrate := SYS_COM_BAUDRATE.SYS_BR_9600,
    eParity   := SYS_COM_PARITY.SYS_NOPARITY,
    eStopBits := SYS_COM_STOPBITS.SYS_ONESTOPBIT);

// Geraet aufrufen
fbHyg(
    itfMaster := fbRtu,
    xEnable   := TRUE,
    byUnitId  := 3,
    tInterval := T#2S,
    eUnits    := E_SsSwitch.OFF);

// Messwerte uebernehmen
rTemp        := fbHyg.rTemp;
rTemp32s     := fbHyg.rTemp32s;
rHumidity    := fbHyg.rHumidity;
rHumidity32s := fbHyg.rHumidity32s;

// Status fuer GVL / Visualisierung
stStatus := fbHyg.GetStatus();
END_PROGRAM
