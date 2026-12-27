{attribute 'qualified_only'}
VAR_GLOBAL CONSTANT
    MB_MAX_DATA         : UINT := 252;   // max. Nutzdaten je Telegramm in Byte
    MB_QUEUE_SIZE       : UINT := 64;    // Auftraege je Kopf
    MB_MAX_READ_REGS    : UINT := 125;   // FC 03 / 04
    MB_MAX_WRITE_REGS   : UINT := 123;   // FC 16
    MB_MAX_READ_BITS    : UINT := 2000;  // FC 01 / 02
    MB_MAX_WRITE_BITS   : UINT := 1968;  // FC 15
    MB_ADU_SIZE         : UINT := 260;   // max. Telegrammlaenge TCP
    MB_TRACE_SIZE       : UINT := 32;    // Eintraege im Mitschnitt je Kopf
    MB_TRACE_SOURCES    : UINT := 8;     // Koepfe je FB_MbTraceServer
    MB_TRACE_BUF        : UINT := 540;   // Datagramm: 20 Byte Kopf + 2 x MB_ADU_SIZE
    MB_SLAVE_BITS       : UINT := 2000;  // Groesse Coils und Discrete Inputs im Slave-Abbild
    MB_SLAVE_REGS       : UINT := 1000;  // Groesse Holding und Input Register im Slave-Abbild
    MB_SLAVE_CLIENTS    : UINT := 8;     // gleichzeitige Verbindungen am TCP-Slave
END_VAR
