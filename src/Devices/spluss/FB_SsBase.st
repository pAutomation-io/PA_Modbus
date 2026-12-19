FUNCTION_BLOCK FB_SsBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_SplusS (Namespace PAMBS), benoetigt PA_Modbus (PAMB)
Baustein:		FB_SsBase
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Gemeinsame Basis aller S+S-Geraeteinstanzen (S+S Regeltechnik, Modbus RTU).
Registernummern stehen wie in der S+S-Anleitung im Code:
  "3x0001" / "4x0001" / "1x0001" / "0x0001" (Zaehlung ab 1, uiRegBase = 1) -> Telegrammadresse 0
  RYMASKON und LCD-SHD: Register-Offsets ab 0 (uiRegBase = 0)            -> Telegrammadresse = Register
Telegrammadresse = Register - uiRegBase + iAddrOffset.
Schreibwerte werden bei Aenderung geschrieben und zusaetzlich neu, sobald das Geraet (wieder) antwortet
und danach alle tResend. Viele S+S-Werte (z. B. k-Faktor) liegen nur im fluechtigen Speicher.

Die Ein- und Ausgaenge (itfMaster, xEnable, byUnitId, tInterval, iAddrOffset, tResend, xOnline, xError, eError)
stehen in jedem Geraetebaustein selbst (direkt an der FUP/CFC-Box).
Ablauf in der Ableitung: CopyIn(); SUPER^(); Wert-Bausteine aufrufen; Track(je weiterer Baustein);
SetOnline(Hauptabfrage); Ausgaenge aus xBaseOnline/xBaseError/eBaseError uebernehmen.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR
    uiRegBase   : UINT := 1;           // 1 = Zaehlung ab 1 (3x0001), 0 = Offsets ab 0 (RYMASKON, LCD-SHD)
    xResend     : BOOL;                // Flanke: alle Schreibwerte neu senden (fuer FB_SsTrigger)
    xTrue       : BOOL := TRUE;        // Konstante fuer Befehls-Coils
    // Kopien der Ein-/Ausgaenge der Ableitung
    xBaseEnable : BOOL := TRUE;
    iBaseOffset : INT;
    tBaseResend : TIME := T#10M;
    xBaseOnline : BOOL;
    xBaseError  : BOOL;
    eBaseError  : PAMB.E_MbError;
    rtOnline    : R_TRIG;
    tonResend   : TON;
    xErrAcc     : BOOL;
    eErrAcc     : PAMB.E_MbError;
END_VAR
// Neusenden anfordern: bei Wiederkehr des Geraets und zyklisch alle tResend
rtOnline(CLK := xBaseOnline);
tonResend(IN := xBaseOnline AND tBaseResend > T#0S AND NOT tonResend.Q, PT := tBaseResend);
xResend := rtOnline.Q OR tonResend.Q;

// Fehlersammlung fuer diesen Zyklus zuruecksetzen
xErrAcc := FALSE;
eErrAcc := PAMB.E_MbError.NONE;

// Liefert den gemeinsamen Status fuer GVL / Visualisierung
METHOD GetStatus : ST_SsStatus
GetStatus.xOnline := xBaseOnline;
GetStatus.xError  := xBaseError;
END_METHOD

// Eingaenge der Ableitung uebernehmen (vor SUPER^() aufrufen)
METHOD PROTECTED CopyIn
VAR_INPUT
    xEnable     : BOOL;
    iAddrOffset : INT;
    tResend     : TIME;
END_VAR
xBaseEnable := xEnable;
iBaseOffset := iAddrOffset;
tBaseResend := tResend;
END_METHOD

// Telegrammadresse aus der Registernummer der S+S-Anleitung (ohne Praefix 3x/4x/1x/0x)
METHOD PROTECTED RegAdr : UINT
VAR_INPUT
    uiReg : UINT;
END_VAR
RegAdr := INT_TO_UINT(UINT_TO_INT(uiReg) - UINT_TO_INT(uiRegBase) + iBaseOffset);
END_METHOD

// Rohwert mit Faktor skalieren
METHOD PROTECTED Scale : REAL
VAR_INPUT
    iRaw    : INT;
    rFactor : REAL;
END_VAR
Scale := INT_TO_REAL(iRaw) * rFactor;
END_METHOD

// Hauptabfrage auswerten (bestimmt Online), am Ende des Zyklus nach allen anderen Bausteinen aufrufen
METHOD PROTECTED SetOnline
VAR_IN_OUT
    fbMain : PAMB.FB_MbValue;
END_VAR
xBaseOnline := xBaseEnable AND fbMain.udiOkCount > 0 AND NOT fbMain.xError;
Track(fbMain);
xBaseError := xBaseEnable AND xErrAcc;
eBaseError := eErrAcc;
END_METHOD

// Fehler eines weiteren Bausteins einsammeln (vor SetOnline aufrufen)
METHOD PROTECTED Track
VAR_IN_OUT
    fb : PAMB.FB_MbValue;
END_VAR
IF fb.xError THEN
    IF NOT xErrAcc THEN
        eErrAcc := fb.eError;
    END_IF
    xErrAcc := TRUE;
END_IF
END_METHOD
END_FUNCTION_BLOCK
