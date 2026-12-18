PROGRAM PRG_Bsp_GrundfosMagna3
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		Beispiel zu PA_Modbus_Grundfos (Namespace PAMBG), benoetigt PA_Modbus (PAMB)
Baustein:		PRG_Bsp_GrundfosMagna3
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Beispiel: Grundfos MAGNA3 mit CIM 500 an Modbus TCP (IP 192.168.0.20, Unit-ID 1).
Pumpe ueber den Bus ein, AUTOADAPT. Fuer CIM 200 (Modbus RTU) statt fbTcp einen
PAMB.FB_MbRtuMaster mit den Bus-Einstellungen des CIM verwenden und an itfMaster uebergeben.
Aufruf: zyklisch in einer Task (z. B. MainTask, 10..20 ms).
Mit eingebundener Bibliothek die Geraetetypen mit PAMBG. qualifizieren (z. B. PAMBG.FB_GrundfosMagna3).

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR
    fbTcp        : PAMB.FB_MbTcpMaster;           // Kopf Modbus TCP
    fbPump       : FB_GrundfosMagna3;
    stData       : ST_GfMagna3Data;               // Prozessabbild fuer GVL / Visualisierung
    xPumpOn      : BOOL := TRUE;                  // Pumpe ein
    rSetpoint    : REAL := 60.0;                  // Sollwert in % des Sollwertbereichs
    xResetAlarm  : BOOL;                          // online setzen: Alarm quittieren
END_VAR

// Kopf Modbus TCP zum CIM 500
fbTcp(
    xEnable    := TRUE,
    sIpAddress := '192.168.0.20',
    uiPort     := 502);

// Pumpe aufrufen (Vorgaben wirken nur mit xRemote)
fbPump(
    itfMaster      := fbTcp,
    xEnable        := TRUE,
    byUnitId       := 1,
    tInterval      := T#1S,
    xRemote        := TRUE,
    xOn            := xPumpOn,
    eControlMode   := E_GfControlMode.AUTOADAPT,
    eOperationMode := E_GfOperationMode.AUTO,
    rSetpoint      := rSetpoint,
    xResetAlarm    := xResetAlarm);

// Prozessabbild fuer GVL / Visualisierung
stData := fbPump.GetData();
END_PROGRAM
