{attribute 'qualified_only'}
// Einstellungen des Beispiels. Vor dem Einsatz an echten Geraeten hier anpassen.
VAR_GLOBAL
    // TRUE: Geraete werden im Programm nachgebildet, Netzwerk und RS485 bleiben aus. FALSE: echte Geraete
    xSimulation     : BOOL := TRUE;

    // TCP-Kopf: Gateway Modbus TCP/RTU vor den Brandschutzklappen, z. B. Waveshare RS485 TO ETH (B)
    sGatewayIp      : STRING(15) := '192.168.1.200';
    uiGatewayPort   : UINT := 502;

    // Zusatz: Solidot-Koppler, siehe PRG_Solidot
    xSolidotAktiv   : BOOL := FALSE;
    sSolidotIp      : STRING(15) := '192.168.1.120';

    // Anlage
    tMaxKlappen     : TIME := T#180S;    // so lange duerfen die Klappen zum Oeffnen brauchen
    tMaxVentilator  : TIME := T#10S;     // bis dahin muss die Rueckmeldung des Ventilators da sein
    tNachlauf       : TIME := T#10S;     // Klappen bleiben nach dem Ventilator noch offen
    rFrostgrenze    : REAL := 5.0;       // Zulufttemperatur in Grad C
    rKp             : REAL := 2.0;       // Temperaturregler: Verstaerkung in % je K, an der Anlage einstellen
    rTn             : REAL := 10.0;      // Temperaturregler: Nachstellzeit in s, an der Anlage einstellen
    rVentilStart    : REAL := 50.0;      // Ventilstellung beim Anfahren in %
END_VAR
VAR_GLOBAL CONSTANT
    // Modbus-Adressen am TCP-Kopf (Gateway)
    UNIT_BSK        : BYTE := 1;         // romutec FBM-4DI2DO-R
    // Modbus-Adressen am RTU-Kopf
    UNIT_IO         : BYTE := 1;         // romod 4DIO-R
    UNIT_AI         : BYTE := 2;         // romod 8AI
    UNIT_ZULUFT     : BYTE := 3;         // S+S THERMASGARD
    UNIT_VENTIL     : BYTE := 4;         // Belimo ..24A-MOD
    UNIT_PUMPE      : BYTE := 5;         // Grundfos MAGNA3 mit CIM 200
END_VAR
