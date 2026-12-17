// Gemeinsame Basis aller S+S-Geraeteinstanzen (S+S Regeltechnik, Modbus RTU).
// Registernummern stehen wie in der S+S-Anleitung im Code:
//   "3x0001" / "4x0001" / "1x0001" / "0x0001" (Zaehlung ab 1, uiRegBase = 1) -> Telegrammadresse 0
//   RYMASKON und LCD-SHD: Register-Offsets ab 0 (uiRegBase = 0)            -> Telegrammadresse = Register
// Telegrammadresse = Register - uiRegBase + iAddrOffset.
// Schreibwerte werden bei Aenderung geschrieben und zusaetzlich neu, sobald das Geraet (wieder) antwortet
// und danach alle tResend. Viele S+S-Werte (z. B. k-Faktor) liegen nur im fluechtigen Speicher.
// Ablauf in der Ableitung: SUPER^(); Wert-Bausteine aufrufen; Track(je weiterer Baustein); zuletzt SetOnline(Hauptabfrage).
FUNCTION_BLOCK FB_SsBase
VAR_INPUT
    itfMaster   : PAMB.I_MbMaster;     // Kopf (RTU oder TCP-Gateway)
    xEnable     : BOOL := TRUE;
    byUnitId    : BYTE := 1;           // Adresse am DIP-Schalter bzw. im Menue (1..247)
    tInterval   : TIME := T#2S;        // Abfragezyklus der Messwerte (S+S filtert intern 1 s .. 32 s)
    iAddrOffset : INT := 0;            // Korrektur, falls Werte um ein Register verschoben ankommen (+1 / -1)
    tResend     : TIME := T#10M;       // Schreibwerte zyklisch neu senden, T#0S = nur bei Wiederkehr
END_VAR
VAR_OUTPUT
    xOnline : BOOL;                    // Geraet antwortet auf die zyklische Abfrage
    xError  : BOOL;                    // Fehler bei Lesen oder Schreiben
    eError  : PAMB.E_MbError;          // letzter Fehler (erster fehlerhafter Baustein im Zyklus)
END_VAR
VAR
    uiRegBase  : UINT := 1;            // 1 = Zaehlung ab 1 (3x0001), 0 = Offsets ab 0 (RYMASKON, LCD-SHD)
    xResend    : BOOL;                 // Flanke: alle Schreibwerte neu senden (fuer FB_SsTrigger)
    xTrue      : BOOL := TRUE;         // Konstante fuer Befehls-Coils
    rtOnline   : R_TRIG;
    tonResend  : TON;
    xErrAcc    : BOOL;
    eErrAcc    : PAMB.E_MbError;
END_VAR
rtOnline(CLK := xOnline);
tonResend(IN := xOnline AND tResend > T#0S AND NOT tonResend.Q, PT := tResend);
xResend := rtOnline.Q OR tonResend.Q;
xErrAcc := FALSE;
eErrAcc := PAMB.E_MbError.NONE;

// Liefert den gemeinsamen Status fuer GVL / Visualisierung
METHOD GetStatus : ST_SsStatus
GetStatus.xOnline := xOnline;
GetStatus.xError  := xError;
END_METHOD

// Telegrammadresse aus der Registernummer der S+S-Anleitung (ohne Praefix 3x/4x/1x/0x)
METHOD PROTECTED RegAdr : UINT
VAR_INPUT
    uiReg : UINT;
END_VAR
RegAdr := INT_TO_UINT(UINT_TO_INT(uiReg) - UINT_TO_INT(uiRegBase) + iAddrOffset);
END_METHOD

// Rohwert mit Faktor skalieren
METHOD PROTECTED Scale : REAL
VAR_INPUT
    iRaw    : INT;
    rFactor : REAL;
END_VAR
Scale := INT_TO_REAL(iRaw) * rFactor;
END_METHOD

// Hauptabfrage auswerten (bestimmt xOnline), am Ende des Zyklus nach allen anderen Bausteinen aufrufen
METHOD PROTECTED SetOnline
VAR_IN_OUT
    fbMain : PAMB.FB_MbValue;
END_VAR
xOnline := xEnable AND fbMain.udiOkCount > 0 AND NOT fbMain.xError;
Track(fbMain);
xError := xEnable AND xErrAcc;
eError := eErrAcc;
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
