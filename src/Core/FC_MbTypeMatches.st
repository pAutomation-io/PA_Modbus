{attribute 'hide'}
FUNCTION FC_MbTypeMatches : BOOL
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus (Namespace PAMB)
Baustein:		FC_MbTypeMatches
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Prueft, ob die Typklasse eines Einzelwerts am ANY-Eingang zu eDataType passt.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			19.12.2026		Jens Pasch (pAutomation.io)						Erstellung (Stand PA_Modbus 1.0.1.0)

####################################################################################################################*)
VAR_INPUT
    eClass : __SYSTEM.TYPE_CLASS;   // Typklasse der angeschlossenen Variable
    eType  : E_MbDataType;          // eingestellter Modbus-Datentyp
END_VAR

// Typklasse je Datentyp vergleichen
CASE eType OF
E_MbDataType.BOOL_:  FC_MbTypeMatches := eClass = __SYSTEM.TYPE_CLASS.TYPE_BOOL;
E_MbDataType.BYTE_:  FC_MbTypeMatches := eClass = __SYSTEM.TYPE_CLASS.TYPE_BYTE;
E_MbDataType.SINT_:  FC_MbTypeMatches := eClass = __SYSTEM.TYPE_CLASS.TYPE_SINT;
E_MbDataType.USINT_: FC_MbTypeMatches := eClass = __SYSTEM.TYPE_CLASS.TYPE_USINT;
E_MbDataType.WORD_:  FC_MbTypeMatches := eClass = __SYSTEM.TYPE_CLASS.TYPE_WORD;
E_MbDataType.INT_:   FC_MbTypeMatches := eClass = __SYSTEM.TYPE_CLASS.TYPE_INT;
E_MbDataType.UINT_:  FC_MbTypeMatches := eClass = __SYSTEM.TYPE_CLASS.TYPE_UINT;
E_MbDataType.DWORD_: FC_MbTypeMatches := eClass = __SYSTEM.TYPE_CLASS.TYPE_DWORD;
E_MbDataType.DINT_:  FC_MbTypeMatches := eClass = __SYSTEM.TYPE_CLASS.TYPE_DINT;
E_MbDataType.UDINT_: FC_MbTypeMatches := eClass = __SYSTEM.TYPE_CLASS.TYPE_UDINT;
E_MbDataType.REAL_:  FC_MbTypeMatches := eClass = __SYSTEM.TYPE_CLASS.TYPE_REAL;
E_MbDataType.LWORD_: FC_MbTypeMatches := eClass = __SYSTEM.TYPE_CLASS.TYPE_LWORD;
E_MbDataType.LINT_:  FC_MbTypeMatches := eClass = __SYSTEM.TYPE_CLASS.TYPE_LINT;
E_MbDataType.ULINT_: FC_MbTypeMatches := eClass = __SYSTEM.TYPE_CLASS.TYPE_ULINT;
E_MbDataType.LREAL_: FC_MbTypeMatches := eClass = __SYSTEM.TYPE_CLASS.TYPE_LREAL;
ELSE
    FC_MbTypeMatches := FALSE;
END_CASE
END_FUNCTION
