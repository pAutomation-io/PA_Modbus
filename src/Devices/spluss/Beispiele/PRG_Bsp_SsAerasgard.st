PROGRAM PRG_Bsp_SsAerasgard
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		Beispiel zu PA_Modbus_SplusS (Namespace PAMBS), benoetigt PA_Modbus (PAMB)
Baustein:		PRG_Bsp_SsAerasgard
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Beispiel: AERASGARD RFTM-CO2-Modbus Raumfuehler CO2/Feuchte/Temperatur, Adresse 6.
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
    fbCo2        : FB_SsAerasgard;
    stStatus     : ST_SsStatus;                   // Online / Fehler fuer GVL
    rCo2         : REAL;                          // CO2, Abtastung 4 s [ppm]
    rCo2_32s     : REAL;                          // CO2, Filter 32 s [ppm]
    rVoc         : REAL;                          // VOC, Abtastung 4 s [%]
    rVoc32s      : REAL;                          // VOC, Filter 32 s [%]
END_VAR

// Kopf Modbus RTU (Einstellungen wie am Geraet)
fbRtu(
    xEnable   := TRUE,
    ePort     := SYS_COM_PORTS.SYS_COMPORT1,
    eBaudrate := SYS_COM_BAUDRATE.SYS_BR_9600,
    eParity   := SYS_COM_PARITY.SYS_NOPARITY,
    eStopBits := SYS_COM_STOPBITS.SYS_ONESTOPBIT);

// Geraet aufrufen
fbCo2(
    itfMaster := fbRtu,
    xEnable   := TRUE,
    byUnitId  := 6,
    tInterval := T#2S,
    eType     := E_SsAerasgardType.ROOM);

// Messwerte uebernehmen
rCo2     := fbCo2.rCo2;
rCo2_32s := fbCo2.rCo2_32s;
rVoc     := fbCo2.rVoc;
rVoc32s  := fbCo2.rVoc32s;

// Status fuer GVL / Visualisierung
stStatus := fbCo2.GetStatus();
END_PROGRAM
