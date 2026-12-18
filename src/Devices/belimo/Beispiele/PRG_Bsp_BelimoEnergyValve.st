PROGRAM PRG_Bsp_BelimoEnergyValve
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		Beispiel zu PA_Modbus_Belimo (Namespace PAMBB), benoetigt PA_Modbus (PAMB)
Baustein:		PRG_Bsp_BelimoEnergyValve
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Beispiel: Belimo Energy Valve EV..R2+BAC an Modbus RTU, Adresse 10.
Durchflussregelung, dT-Manager mit Spreizungssollwert 5 K, Energie in kWh.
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
    fbEv         : FB_BelimoEnergyValve;
    stData       : ST_BelimoValveData;            // Prozessabbild fuer GVL / Visualisierung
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
fbEv.stConfig.rVmax           := 100.0;
fbEv.stConfig.eBusFail        := E_BelimoValveBusFail.CLOSE;
fbEv.stConfig.uiWatchdog      := 120;
fbEv.stConfig.eControlMode    := E_BelimoControlMode.FLOW;
fbEv.stConfig.eFlowUnit       := E_BelimoFlowUnit.L_H;
fbEv.stConfig.uiDeltaTLimit   := 1;

// Energy Valve aufrufen
fbEv(
    itfMaster       := fbRtu,
    xEnable         := TRUE,
    byUnitId        := 10,
    tInterval       := T#1S,
    rSetpoint       := rSetpoint,
    tRefresh        := T#60S,
    xWriteDeltaT    := TRUE,
    rSetpointDeltaT := 5.0,
    xWriteConfig    := xWriteConfig);

// Flanke zuruecksetzen
xWriteConfig := FALSE;

// Prozessabbild fuer GVL / Visualisierung
stData := fbEv.GetData();
END_PROGRAM
