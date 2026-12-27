PROGRAM PRG_Bsp_SsPremasgard814x
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		Beispiel zu PA_Modbus_SplusS (Namespace PAMBS), benoetigt PA_Modbus (PAMB)
Baustein:		PRG_Bsp_SsPremasgard814x
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Beispiel: PREMASGARD 8148-Modbus Kanalfuehler Feuchte/Temperatur/Differenzdruck, Adresse 10.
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
    fbKfdp       : FB_SsPremasgard814x;
    stStatus     : ST_SsStatus;                   // Online / Fehler fuer GVL
    rDp          : REAL;                          // Differenzdruck ohne Filterung [Pa | inWC]
    rDp1s        : REAL;
    rDp10s       : REAL;
    rTemp        : REAL;                          // Temperatur, Abtastung 4 s
END_VAR

// Kopf Modbus RTU (Einstellungen wie am Geraet)
fbRtu(
    xEnable   := TRUE,
    ePort     := SYS_COM_PORTS.SYS_COMPORT1,
    eBaudrate := SYS_COM_BAUDRATE.SYS_BR_9600,
    eParity   := SYS_COM_PARITY.SYS_NOPARITY,
    eStopBits := SYS_COM_STOPBITS.SYS_ONESTOPBIT);

// Geraet aufrufen
fbKfdp(
    itfMaster := fbRtu,
    xEnable   := TRUE,
    byUnitId  := 10,
    tInterval := T#2S,
    eRange    := E_SsDpRange.PA_500);

// Messwerte uebernehmen
rDp    := fbKfdp.rDp;
rDp1s  := fbKfdp.rDp1s;
rDp10s := fbKfdp.rDp10s;
rTemp  := fbKfdp.rTemp;

// Status fuer GVL / Visualisierung
stStatus := fbKfdp.GetStatus();
END_PROGRAM
