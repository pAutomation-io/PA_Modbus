INTERFACE I_MbSlaveImage
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus (Namespace PAMB)
Baustein:		I_MbSlaveImage
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Registerabbild eines Modbus-Slaves.
Slave-Koepfe (FB_MbTcpSlave, FB_MbRtuSlave) beantworten Anfragen damit,
Slave-Value-Instanzen (FB_MbSlaveValue) lesen und schreiben es.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			19.12.2026		Jens Pasch (pAutomation.io)						Erstellung (Stand PA_Modbus 1.0.1.0)

####################################################################################################################*)

METHOD ProcessPdu : UINT
// Bearbeitet eine Anfrage-PDU und erzeugt die Antwort-PDU. Rueckgabe: Laenge der Antwort.
VAR_INPUT
    pReq     : POINTER TO BYTE;
    uiReqLen : UINT;
    pResp    : POINTER TO BYTE;
END_VAR
END_METHOD

METHOD ReadBits : BOOL
// Bits lesen, nur COIL / DISCRETE_INPUT
VAR_INPUT
    eArea   : E_MbArea;
    uiAddr  : UINT;
    uiCount : UINT;
    pDest   : POINTER TO BOOL;
END_VAR
END_METHOD

METHOD ReadRegs : BOOL
// Register lesen (WORD-Werte), nur HOLDING_REGISTER / INPUT_REGISTER
VAR_INPUT
    eArea   : E_MbArea;
    uiAddr  : UINT;
    uiCount : UINT;
    pDest   : POINTER TO WORD;
END_VAR
END_METHOD

METHOD WriteBits : BOOL
// Bits schreiben, nur COIL / DISCRETE_INPUT
VAR_INPUT
    eArea   : E_MbArea;
    uiAddr  : UINT;
    uiCount : UINT;
    pSrc    : POINTER TO BOOL;
END_VAR
END_METHOD

METHOD WriteRegs : BOOL
// Register schreiben (WORD-Werte), nur HOLDING_REGISTER / INPUT_REGISTER
VAR_INPUT
    eArea   : E_MbArea;
    uiAddr  : UINT;
    uiCount : UINT;
    pSrc    : POINTER TO WORD;
END_VAR
END_METHOD
END_INTERFACE
