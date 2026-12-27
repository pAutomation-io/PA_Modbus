PROGRAM PRG_Bsp_BelimoPR
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		Beispiel zu PA_Modbus_Belimo (Namespace PAMBB), benoetigt PA_Modbus (PAMB)
Baustein:		PRG_Bsp_BelimoPR
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Beispiel: Belimo Drosselklappenantrieb PR..A-BAC an Modbus RTU, Adresse 2.
Sensor 1 als Schaltkontakt, Sensor 2 als aktiver Fuehler (mV).
Aufruf: zyklisch in einer Task (z. B. MainTask, 10..20 ms). Der Kopf fbRtu kann fuer alle
Geraete am selben RS-485-Strang gemeinsam genutzt werden (je Geraet eigene byUnitId).
Mit eingebundener Bibliothek die Geraetetypen mit PAMBB. qualifizieren (z. B. PAMBB.FB_BelimoActuator).
xWriteConfig online auf TRUE setzen: die Konfiguration wird einmal geschrieben (EEPROM, nicht zyklisch).

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR
    fbRtu        : PAMB.FB_MbRtuMaster;           // Kopf Modbus RTU (RS-485)
    fbPr         : FB_BelimoPR;
    stData       : ST_BelimoActuatorData;         // Prozessabbild fuer GVL / Visualisierung
    xWriteConfig : BOOL;                          // online setzen: Konfiguration schreiben
    rSetpoint    : REAL := 0.0;                   // Sollwert in % (0 = zu)
END_VAR

// Kopf Modbus RTU: Belimo-Werkseinstellung 38400 Bd, 8 Datenbits, keine Paritaet, 2 Stoppbits
fbRtu(
    xEnable   := TRUE,
    ePort     := SYS_COM_PORTS.SYS_COMPORT1,
    eBaudrate := SYS_COM_BAUDRATE.SYS_BR_38400,
    eParity   := SYS_COM_PARITY.SYS_NOPARITY,
    eStopBits := SYS_COM_STOPBITS.SYS_TWOSTOPBITS);

// Konfiguration vorgeben (wird nur mit xWriteConfig geschrieben)
fbPr.stConfig.rMax            := 100.0;
fbPr.stConfig.eSensorType1    := E_BelimoSensorType.SWITCH;
fbPr.stConfig.eSensorType2    := E_BelimoSensorType.ACTIVE;
fbPr.stConfig.eBusFailPos     := E_BelimoBusFailPos.NONE;
fbPr.stConfig.uiWatchdog      := 0;
fbPr.stConfig.eSetpointSource := E_BelimoSetpointSource.BUS;

// Antrieb aufrufen
fbPr(
    itfMaster    := fbRtu,
    xEnable      := TRUE,
    byUnitId     := 2,
    tInterval    := T#1S,
    rSetpoint    := rSetpoint,
    xWriteConfig := xWriteConfig);

// Flanke zuruecksetzen
xWriteConfig := FALSE;

// Prozessabbild fuer GVL / Visualisierung
stData := fbPr.GetData();
END_PROGRAM
