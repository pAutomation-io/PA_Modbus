PROGRAM PRG_Bsp_BelimoVavCompact
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		Beispiel zu PA_Modbus_Belimo (Namespace PAMBB), benoetigt PA_Modbus (PAMB)
Baustein:		PRG_Bsp_BelimoVavCompact
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Beispiel: Belimo VAV-Compact ..MV-D3-MOD an Modbus RTU, Adresse 3.
Volumenstromregelung zwischen Vmin 20 % und Vmax 80 %, Anzeige in m3/h.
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
    fbVav        : FB_BelimoVavCompact;
    stData       : ST_BelimoActuatorData;         // Prozessabbild fuer GVL / Visualisierung
    xWriteConfig : BOOL;                          // online setzen: Konfiguration schreiben
    rSetpoint    : REAL := 50.0;                  // Sollwert in % zwischen Vmin und Vmax
END_VAR

// Kopf Modbus RTU: Belimo-Werkseinstellung 38400 Bd, 8 Datenbits, keine Paritaet, 2 Stoppbits
fbRtu(
    xEnable   := TRUE,
    ePort     := SYS_COM_PORTS.SYS_COMPORT1,
    eBaudrate := SYS_COM_BAUDRATE.SYS_BR_38400,
    eParity   := SYS_COM_PARITY.SYS_NOPARITY,
    eStopBits := SYS_COM_STOPBITS.SYS_TWOSTOPBITS);

// Konfiguration vorgeben (wird nur mit xWriteConfig geschrieben)
fbVav.stConfig.rVmin           := 20.0;
fbVav.stConfig.rVmax           := 80.0;
fbVav.stConfig.eControlMode    := E_BelimoControlMode.FLOW;
fbVav.stConfig.eFlowUnit       := E_BelimoFlowUnit.M3_H;
fbVav.stConfig.eBusFailPos     := E_BelimoBusFailPos.NONE;
fbVav.stConfig.eSetpointSource := E_BelimoSetpointSource.BUS;

// VAV-Regler aufrufen
fbVav(
    itfMaster    := fbRtu,
    xEnable      := TRUE,
    byUnitId     := 3,
    tInterval    := T#1S,
    rSetpoint    := rSetpoint,
    xWriteConfig := xWriteConfig);

// Flanke zuruecksetzen
xWriteConfig := FALSE;

// Prozessabbild fuer GVL / Visualisierung
stData := fbVav.GetData();
END_PROGRAM
