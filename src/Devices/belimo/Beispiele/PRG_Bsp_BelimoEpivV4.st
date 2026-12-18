PROGRAM PRG_Bsp_BelimoEpivV4
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		Beispiel zu PA_Modbus_Belimo (Namespace PAMBB), benoetigt PA_Modbus (PAMB)
Baustein:		PRG_Bsp_BelimoEpivV4
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Beispiel: Belimo 2-Weg-EPIV EP..R2+BAC (Firmware 4.x) an Modbus RTU, Adresse 7.
Durchflussregelung, Anzeige in l/h, Bus-Watchdog 120 s mit zyklischem Neuschreiben.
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
    fbEpiv       : FB_BelimoEpivV4;
    stData       : ST_BelimoValveData;            // Prozessabbild fuer GVL / Visualisierung
    xWriteConfig : BOOL;                          // online setzen: Konfiguration schreiben
    rSetpoint    : REAL := 40.0;                  // Sollwert in %
END_VAR

// Kopf Modbus RTU: Belimo-Werkseinstellung 38400 Bd, 8 Datenbits, keine Paritaet, 2 Stoppbits
fbRtu(
    xEnable   := TRUE,
    ePort     := SYS_COM_PORTS.SYS_COMPORT1,
    eBaudrate := SYS_COM_BAUDRATE.SYS_BR_38400,
    eParity   := SYS_COM_PARITY.SYS_NOPARITY,
    eStopBits := SYS_COM_STOPBITS.SYS_TWOSTOPBITS);

// Konfiguration vorgeben (wird nur mit xWriteConfig geschrieben)
fbEpiv.stConfig.rVmin           := 0.0;
fbEpiv.stConfig.rVmax           := 100.0;
fbEpiv.stConfig.eBusFail        := E_BelimoValveBusFail.CLOSE;
fbEpiv.stConfig.uiWatchdog      := 120;
fbEpiv.stConfig.eControlMode    := E_BelimoControlMode.FLOW;
fbEpiv.stConfig.eFlowUnit       := E_BelimoFlowUnit.L_H;

// Ventil aufrufen
fbEpiv(
    itfMaster    := fbRtu,
    xEnable      := TRUE,
    byUnitId     := 7,
    tInterval    := T#1S,
    rSetpoint    := rSetpoint,
    eOverride    := E_BelimoValveOverride.NONE,
    tRefresh     := T#60S,
    xWriteConfig := xWriteConfig);

// Flanke zuruecksetzen
xWriteConfig := FALSE;

// Prozessabbild fuer GVL / Visualisierung
stData := fbEpiv.GetData();
END_PROGRAM
