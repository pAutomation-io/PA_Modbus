PROGRAM PRG_Bsp_SsThermasgard
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		Beispiel zu PA_Modbus_SplusS (Namespace PAMBS), benoetigt PA_Modbus (PAMB)
Baustein:		PRG_Bsp_SsThermasgard
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Beispiel: THERMASGARD xx-Modbus (z. B. KTM, ATM 2) Temperaturfuehler, Adresse 1.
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
    fbTemp       : FB_SsThermasgard;
    stStatus     : ST_SsStatus;                   // Online / Fehler fuer GVL
    rTemp        : REAL;                          // Temperatur ohne Filterung
    rTemp1s      : REAL;                          // Temperatur, Filter 1 s
    rTemp10s     : REAL;                          // Temperatur, Filter 10 s
    xSensorBreak : BOOL;                          // Fuehlerbruch
END_VAR

// Kopf Modbus RTU (Einstellungen wie am Geraet)
fbRtu(
    xEnable   := TRUE,
    ePort     := SYS_COM_PORTS.SYS_COMPORT1,
    eBaudrate := SYS_COM_BAUDRATE.SYS_BR_9600,
    eParity   := SYS_COM_PARITY.SYS_NOPARITY,
    eStopBits := SYS_COM_STOPBITS.SYS_ONESTOPBIT);

// Geraet aufrufen
fbTemp(
    itfMaster := fbRtu,
    xEnable   := TRUE,
    byUnitId  := 1,
    tInterval := T#2S,
    eUnits    := E_SsSwitch.OFF);

// Messwerte uebernehmen
rTemp        := fbTemp.rTemp;
rTemp1s      := fbTemp.rTemp1s;
rTemp10s     := fbTemp.rTemp10s;
xSensorBreak := fbTemp.xSensorBreak;

// Status fuer GVL / Visualisierung
stStatus := fbTemp.GetStatus();
END_PROGRAM
