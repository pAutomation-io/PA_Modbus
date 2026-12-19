PROGRAM PRG_Bsp_SsPremasgard724x
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		Beispiel zu PA_Modbus_SplusS (Namespace PAMBS), benoetigt PA_Modbus (PAMB)
Baustein:		PRG_Bsp_SsPremasgard724x
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Beispiel: PREMASGARD 7245-Modbus Doppel-Drucksensor (2 x +-500 Pa), Adresse 9.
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
    fbDp2        : FB_SsPremasgard724x;
    stStatus     : ST_SsStatus;                   // Online / Fehler fuer GVL
    rDp1         : REAL;                          // Kanal 1 ohne Filterung [Pa | inWC]
    rDp1_1s      : REAL;
    rDp1_10s     : REAL;
    rDp2         : REAL;                          // Kanal 2 ohne Filterung [Pa | inWC]
END_VAR

// Kopf Modbus RTU (Einstellungen wie am Geraet)
fbRtu(
    xEnable   := TRUE,
    ePort     := SYS_COM_PORTS.SYS_COMPORT1,
    eBaudrate := SYS_COM_BAUDRATE.SYS_BR_9600,
    eParity   := SYS_COM_PARITY.SYS_NOPARITY,
    eStopBits := SYS_COM_STOPBITS.SYS_ONESTOPBIT);

// Geraet aufrufen
fbDp2(
    itfMaster := fbRtu,
    xEnable   := TRUE,
    byUnitId  := 9,
    tInterval := T#2S,
    eType     := E_SsPrem724xType.T7245);

// Messwerte uebernehmen
rDp1     := fbDp2.rDp1;
rDp1_1s  := fbDp2.rDp1_1s;
rDp1_10s := fbDp2.rDp1_10s;
rDp2     := fbDp2.rDp2;

// Status fuer GVL / Visualisierung
stStatus := fbDp2.GetStatus();
END_PROGRAM
