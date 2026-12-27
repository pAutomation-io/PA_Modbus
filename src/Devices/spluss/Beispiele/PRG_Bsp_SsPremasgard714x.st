PROGRAM PRG_Bsp_SsPremasgard714x
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		Beispiel zu PA_Modbus_SplusS (Namespace PAMBS), benoetigt PA_Modbus (PAMB)
Baustein:		PRG_Bsp_SsPremasgard714x
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Beispiel: PREMASGARD 7148-Modbus Differenzdruck und Volumenstrom, Adresse 8. k-Faktor 150 wird geschrieben.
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
    fbFlow       : FB_SsPremasgard714x;
    stStatus     : ST_SsStatus;                   // Online / Fehler fuer GVL
    rDp          : REAL;                          // Differenzdruck ohne Filterung [Pa | inWC]
    rDp1s        : REAL;                          // Differenzdruck, Filter 1 s
    rDp10s       : REAL;                          // Differenzdruck, Filter 10 s
END_VAR

// Kopf Modbus RTU (Einstellungen wie am Geraet)
fbRtu(
    xEnable   := TRUE,
    ePort     := SYS_COM_PORTS.SYS_COMPORT1,
    eBaudrate := SYS_COM_BAUDRATE.SYS_BR_9600,
    eParity   := SYS_COM_PARITY.SYS_NOPARITY,
    eStopBits := SYS_COM_STOPBITS.SYS_ONESTOPBIT);

// Geraet aufrufen
fbFlow(
    itfMaster      := fbRtu,
    xEnable        := TRUE,
    byUnitId       := 8,
    tInterval      := T#2S,
    eRange         := E_SsDpRange.PA_500,
    xWriteFlowCfg  := TRUE,
    uiKFactor      := 150,
    uiFunctionType := 1);

// Messwerte uebernehmen
rDp    := fbFlow.rDp;
rDp1s  := fbFlow.rDp1s;
rDp10s := fbFlow.rDp10s;

// Status fuer GVL / Visualisierung
stStatus := fbFlow.GetStatus();
END_PROGRAM
