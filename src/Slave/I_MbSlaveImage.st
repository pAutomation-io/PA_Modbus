// Registerabbild eines Modbus-Slaves.
// Slave-Koepfe (TCP, RTU) beantworten Anfragen damit, Slave-Value-Instanzen lesen/schreiben es.
INTERFACE I_MbSlaveImage
// Bearbeitet eine Anfrage-PDU und erzeugt die Antwort-PDU. Rueckgabe: Laenge der Antwort.
METHOD ProcessPdu : UINT
VAR_INPUT
    pReq     : POINTER TO BYTE;
    uiReqLen : UINT;
    pResp    : POINTER TO BYTE;
END_VAR
END_METHOD
// Bits lesen/schreiben, nur COIL / DISCRETE_INPUT
METHOD ReadBits : BOOL
VAR_INPUT
    eArea   : E_MbArea;
    uiAddr  : UINT;
    uiCount : UINT;
    pDest   : POINTER TO BOOL;
END_VAR
END_METHOD
// Register lesen/schreiben (WORD-Werte), nur HOLDING_REGISTER / INPUT_REGISTER
METHOD ReadRegs : BOOL
VAR_INPUT
    eArea   : E_MbArea;
    uiAddr  : UINT;
    uiCount : UINT;
    pDest   : POINTER TO WORD;
END_VAR
END_METHOD
METHOD WriteBits : BOOL
VAR_INPUT
    eArea   : E_MbArea;
    uiAddr  : UINT;
    uiCount : UINT;
    pSrc    : POINTER TO BOOL;
END_VAR
END_METHOD
METHOD WriteRegs : BOOL
VAR_INPUT
    eArea   : E_MbArea;
    uiAddr  : UINT;
    uiCount : UINT;
    pSrc    : POINTER TO WORD;
END_VAR
END_METHOD
END_INTERFACE
