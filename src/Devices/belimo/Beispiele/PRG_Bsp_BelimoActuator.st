PROGRAM PRG_Bsp_BelimoActuator
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		Beispiel zu PA_Modbus_Belimo (Namespace PAMBB), benoetigt PA_Modbus (PAMB)
Baustein:		PRG_Bsp_BelimoActuator
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Beispiel: Belimo Luft-/Wasserantrieb ..24A-MOD (z. B. LM24A-MOD) an Modbus RTU, Adresse 1.
Sollwert 0..100 % ueber den Bus, Bus-Watchdog 60 s, Sollwert alle 30 s neu schreiben.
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
    fbAct        : FB_BelimoActuator;
    stData       : ST_BelimoActuatorData;         // Prozessabbild fuer GVL / Visualisierung
    xWriteConfig : BOOL;                          // online setzen: Konfiguration schreiben
    rSetpoint    : REAL := 50.0;                  // Sollwert in %
END_VAR

// Kopf Modbus RTU: Belimo-Werkseinstellung 38400 Bd, 8 Datenbits, keine Paritaet, 2 Stoppbits
fbRtu(
    xEnable   := TRUE,
    ePort     := SYS_COM_PORTS.SYS_COMPORT1,
    eBaudrate := SYS_COM_BAUDRATE.SYS_BR_38400,
    eParity   := SYS_COM_PARITY.SYS_NOPARITY,
    eStopBits := SYS_COM_STOPBITS.SYS_TWOSTOPBITS);

// Konfiguration vorgeben (wird nur mit xWriteConfig geschrieben)
fbAct.stConfig.rMin            := 0.0;
fbAct.stConfig.rMax            := 100.0;
fbAct.stConfig.eSensorType     := E_BelimoSensorType.NONE;
fbAct.stConfig.eBusFailPos     := E_BelimoBusFailPos.FAST_CLOSE;
fbAct.stConfig.uiWatchdog      := 60;
fbAct.stConfig.eSetpointSource := E_BelimoSetpointSource.BUS;

// Antrieb aufrufen
fbAct(
    itfMaster    := fbRtu,
    xEnable      := TRUE,
    byUnitId     := 1,
    tInterval    := T#1S,
    rSetpoint    := rSetpoint,
    eOverride    := E_BelimoOverride.NONE,
    tRefresh     := T#30S,
    xWriteConfig := xWriteConfig);

// Flanke zuruecksetzen
xWriteConfig := FALSE;

// Prozessabbild fuer GVL / Visualisierung
stData := fbAct.GetData();
END_PROGRAM
