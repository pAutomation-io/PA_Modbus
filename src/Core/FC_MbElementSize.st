// Groesse eines Elements in der Steuerung in Byte
{attribute 'hide'}
FUNCTION FC_MbElementSize : UINT
VAR_INPUT
    eType : E_MbDataType;
END_VAR
CASE eType OF
E_MbDataType.BOOL_, E_MbDataType.BYTE_, E_MbDataType.SINT_, E_MbDataType.USINT_:
    FC_MbElementSize := 1;
E_MbDataType.WORD_, E_MbDataType.INT_, E_MbDataType.UINT_:
    FC_MbElementSize := 2;
E_MbDataType.DWORD_, E_MbDataType.DINT_, E_MbDataType.UDINT_, E_MbDataType.REAL_:
    FC_MbElementSize := 4;
E_MbDataType.LWORD_, E_MbDataType.LINT_, E_MbDataType.ULINT_, E_MbDataType.LREAL_:
    FC_MbElementSize := 8;
ELSE
    FC_MbElementSize := 0;
END_CASE
END_FUNCTION
