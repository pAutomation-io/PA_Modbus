PROGRAM PRG_Bsp_BelimoRoomUnit
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		Beispiel zu PA_Modbus_Belimo (Namespace PAMBB), benoetigt PA_Modbus (PAMB)
Baustein:		PRG_Bsp_BelimoRoomUnit
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Beispiel: Belimo Raumbediengeraet P-22RT.. an Modbus RTU, Adresse 5.
Raumsollwert 21 Grad C, Betriebsart Komfort, Verstellung am Geraet erlaubt.
Am Geraet verstellte Werte stehen in stData (rSetpointActual, eOpModeActual).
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
    fbRou        : FB_BelimoRoomUnit;
    stData       : ST_BelimoRoomUnitData;         // Prozessabbild fuer GVL / Visualisierung
    xWriteConfig : BOOL;                          // online setzen: Konfiguration schreiben
END_VAR

// Kopf Modbus RTU: Belimo-Werkseinstellung 38400 Bd, 8 Datenbits, keine Paritaet, 2 Stoppbits
fbRtu(
    xEnable   := TRUE,
    ePort     := SYS_COM_PORTS.SYS_COMPORT1,
    eBaudrate := SYS_COM_BAUDRATE.SYS_BR_38400,
    eParity   := SYS_COM_PARITY.SYS_NOPARITY,
    eStopBits := SYS_COM_STOPBITS.SYS_TWOSTOPBITS);

// Konfiguration vorgeben (wird nur mit xWriteConfig geschrieben)
fbRou.stConfig.uiCo2LimitGood   := 800;
fbRou.stConfig.uiCo2LimitMedium := 1400;
fbRou.stConfig.rDefaultSetpoint := 21.0;
fbRou.stConfig.uiAdjustRange    := 6;

// Raumbediengeraet aufrufen
fbRou(
    itfMaster     := fbRtu,
    xEnable       := TRUE,
    byUnitId      := 5,
    tInterval     := T#2S,
    rTempSetpoint := 21.0,
    eOpMode       := E_BelimoRoomOpMode.COMFORT,
    xLocalAdjust  := TRUE,
    xWriteConfig  := xWriteConfig);

// Flanke zuruecksetzen
xWriteConfig := FALSE;

// Prozessabbild fuer GVL / Visualisierung
stData := fbRou.GetData();
END_PROGRAM
