PROGRAM PRG_Bsp_SsLcdShd
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		Beispiel zu PA_Modbus_SplusS (Namespace PAMBS), benoetigt PA_Modbus (PAMB)
Baustein:		PRG_Bsp_SsLcdShd
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Beispiel: PREMASGARD LCD-SHD-Modbus Displaymodul fuer Druckmessumformer SHD, Adresse 11.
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
    fbLcd        : FB_SsLcdShd;
    stStatus     : ST_SsStatus;                   // Online / Fehler fuer GVL
    iDeviceCode  : INT;                           // Geraetecode
    rInputVoltage : REAL;                         // Messwert der Eingangsgroesse [V]
    rPressure    : REAL;                          // Druck [bar]
    rPressureAvg : REAL;                          // Druck gemittelt [bar]
END_VAR

// Kopf Modbus RTU (Einstellungen wie am Geraet)
fbRtu(
    xEnable   := TRUE,
    ePort     := SYS_COM_PORTS.SYS_COMPORT1,
    eBaudrate := SYS_COM_BAUDRATE.SYS_BR_9600,
    eParity   := SYS_COM_PARITY.SYS_NOPARITY,
    eStopBits := SYS_COM_STOPBITS.SYS_ONESTOPBIT);

// Geraet aufrufen
fbLcd(
    itfMaster := fbRtu,
    xEnable   := TRUE,
    byUnitId  := 11,
    tInterval := T#2S);

// Messwerte uebernehmen
iDeviceCode   := fbLcd.iDeviceCode;
rInputVoltage := fbLcd.rInputVoltage;
rPressure     := fbLcd.rPressure;
rPressureAvg  := fbLcd.rPressureAvg;

// Status fuer GVL / Visualisierung
stStatus := fbLcd.GetStatus();
END_PROGRAM
