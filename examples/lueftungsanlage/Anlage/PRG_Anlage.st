PROGRAM PRG_Anlage
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Baustein:		PRG_Anlage
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Steuerung der Beispielanlage: Klappen auf, Ventilator an, Zulufttemperatur ueber das Heizventil regeln.
Eine Stoerung schaltet den Ventilator ab und schliesst die Klappen, bis sie quittiert ist.
Zeigt nur die Verwendung der Geraetebausteine. Ersetzt keine Brandfallsteuerung und keinen Frostschutzwaechter.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			27.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR
    eAlt           : E_AnlageZustand;     // Zustand im letzten Zyklus
    tEintritt      : TIME;                // Zeitpunkt des letzten Zustandswechsels
    tImZustand     : TIME;                // Zeit im aktuellen Zustand
    xLaeuft        : BOOL;                // Anlage faehrt an oder ist in Betrieb
    xKlappenOffen  : BOOL;
    tonOffline     : TON;                 // kurze Aussetzer am Bus ueberbruecken
    tonRueckmeldung: TON;
    tonFrost       : TON;
    sStoerung      : STRING(80);          // Stoerung in diesem Zyklus, leer = keine
    tJetzt         : TIME;
    tLetzter       : TIME;
    rDt            : REAL;                // Zeit seit dem letzten Aufruf in s
    rAbweichung    : REAL;
    rIAnteil       : REAL;
    rStellwert     : REAL;
END_VAR

// Zeit seit dem letzten Aufruf und Zeit im aktuellen Zustand
tJetzt := TIME();
rDt := MIN(TIME_TO_REAL(tJetzt - tLetzter) / 1000.0, 1.0);
tLetzter := tJetzt;
IF GVL_Anlage.eZustand <> eAlt THEN
    tEintritt := tJetzt;
    eAlt := GVL_Anlage.eZustand;
END_IF
tImZustand := tJetzt - tEintritt;

// Meldungen aus den Geraeten
xLaeuft := GVL_Anlage.eZustand = E_AnlageZustand.KLAPPEN
    OR GVL_Anlage.eZustand = E_AnlageZustand.VENTILATOR
    OR GVL_Anlage.eZustand = E_AnlageZustand.BETRIEB;
xKlappenOffen := PRG_Geraete.fbBsk.astBsk[1].eState = PAMBR.E_FbmBskState.OPEN
    AND PRG_Geraete.fbBsk.astBsk[2].eState = PAMBR.E_FbmBskState.OPEN;
tonOffline(IN := xLaeuft AND NOT GVL_Anlage.xAlleOnline, PT := T#5S);
tonRueckmeldung(
    IN := GVL_Anlage.eZustand = E_AnlageZustand.BETRIEB AND NOT PRG_Geraete.fbIO.axDI[1],
    PT := T#2S);
tonFrost(
    IN := GVL_Anlage.eZustand = E_AnlageZustand.BETRIEB AND PRG_Geraete.fbZuluft.xOnline
        AND PRG_Geraete.fbZuluft.rTemp < GVL_Param.rFrostgrenze,
    PT := T#5S);

// Stoerung bestimmen, die erste zutreffende Ursache zaehlt
sStoerung := '';
IF xLaeuft AND PRG_Geraete.fbBsk.xBskFault THEN
    sStoerung := 'Brandschutzklappe gefallen oder gestoert';
ELSIF tonOffline.Q THEN
    sStoerung := 'Modbus-Geraet antwortet nicht, siehe astGeraet';
ELSIF GVL_Anlage.eZustand = E_AnlageZustand.KLAPPEN AND tImZustand > GVL_Param.tMaxKlappen THEN
    sStoerung := 'Brandschutzklappen nicht rechtzeitig offen';
ELSIF GVL_Anlage.eZustand = E_AnlageZustand.VENTILATOR AND tImZustand > GVL_Param.tMaxVentilator THEN
    sStoerung := 'Ventilator laeuft nicht an, Rueckmeldung fehlt';
ELSIF tonRueckmeldung.Q THEN
    sStoerung := 'Rueckmeldung Ventilator im Betrieb verloren';
ELSIF (GVL_Anlage.eZustand = E_AnlageZustand.VENTILATOR OR GVL_Anlage.eZustand = E_AnlageZustand.BETRIEB)
    AND PRG_Geraete.fbBsk.xOnline AND NOT xKlappenOffen THEN
    sStoerung := 'Brandschutzklappe nicht mehr offen';
ELSIF tonFrost.Q THEN
    sStoerung := 'Frostgefahr, Zuluft zu kalt';
END_IF
IF sStoerung <> '' THEN
    GVL_Anlage.sMeldung := sStoerung;
    GVL_Anlage.eZustand := E_AnlageZustand.STOERUNG;
END_IF

// Ablauf
CASE GVL_Anlage.eZustand OF
E_AnlageZustand.AUS:
    // Start nur, wenn alle Geraete antworten
    IF GVL_Anlage.xAnlageEin AND GVL_Anlage.xAlleOnline THEN
        GVL_Anlage.eZustand := E_AnlageZustand.KLAPPEN;
    END_IF

E_AnlageZustand.KLAPPEN:
    // Ventilator erst bei zwei offenen Klappen
    IF NOT GVL_Anlage.xAnlageEin THEN
        GVL_Anlage.eZustand := E_AnlageZustand.AUS;
    ELSIF xKlappenOffen THEN
        GVL_Anlage.eZustand := E_AnlageZustand.VENTILATOR;
    END_IF

E_AnlageZustand.VENTILATOR:
    // Warten auf die Rueckmeldung
    IF NOT GVL_Anlage.xAnlageEin THEN
        GVL_Anlage.eZustand := E_AnlageZustand.NACHLAUF;
    ELSIF PRG_Geraete.fbIO.axDI[1] THEN
        GVL_Anlage.eZustand := E_AnlageZustand.BETRIEB;
    END_IF

E_AnlageZustand.BETRIEB:
    IF NOT GVL_Anlage.xAnlageEin THEN
        GVL_Anlage.eZustand := E_AnlageZustand.NACHLAUF;
    END_IF

E_AnlageZustand.NACHLAUF:
    // Klappen erst schliessen, wenn der Ventilator ausgelaufen ist
    IF tImZustand > GVL_Param.tNachlauf AND eAlt = E_AnlageZustand.NACHLAUF THEN
        GVL_Anlage.eZustand := E_AnlageZustand.AUS;
    END_IF

E_AnlageZustand.STOERUNG:
    // Zurueck nur mit Quittierung. Bei weiter anliegender Ursache folgt beim Anlauf die naechste Stoerung
    IF GVL_Anlage.xQuittieren THEN
        GVL_Anlage.sMeldung := '';
        GVL_Anlage.eZustand := E_AnlageZustand.AUS;
    END_IF
END_CASE

// Befehle fuer Klappen und Ventilator
GVL_Anlage.xKlappenAuf := GVL_Anlage.eZustand = E_AnlageZustand.KLAPPEN
    OR GVL_Anlage.eZustand = E_AnlageZustand.VENTILATOR
    OR GVL_Anlage.eZustand = E_AnlageZustand.BETRIEB
    OR GVL_Anlage.eZustand = E_AnlageZustand.NACHLAUF;
GVL_Anlage.xVentilatorEin := GVL_Anlage.eZustand = E_AnlageZustand.VENTILATOR
    OR GVL_Anlage.eZustand = E_AnlageZustand.BETRIEB;

// Zulufttemperatur regeln: vorwaermen, dann PI-Regler. Der Fuehler muss dafuer online sein
CASE GVL_Anlage.eZustand OF
E_AnlageZustand.KLAPPEN, E_AnlageZustand.VENTILATOR:
    rStellwert := GVL_Param.rVentilStart;
    rIAnteil := rStellwert;
E_AnlageZustand.BETRIEB:
    IF PRG_Geraete.fbZuluft.xOnline THEN
        rAbweichung := GVL_Anlage.rSollZuluft - PRG_Geraete.fbZuluft.rTemp;
        IF GVL_Param.rTn > 0.0 THEN
            rIAnteil := LIMIT(0.0, rIAnteil + rAbweichung * GVL_Param.rKp * rDt / GVL_Param.rTn, 100.0);
        END_IF
        rStellwert := LIMIT(0.0, rAbweichung * GVL_Param.rKp + rIAnteil, 100.0);
    END_IF
ELSE
    rStellwert := 0.0;
    rIAnteil := 0.0;
    // bei Frostgefahr Ventil ganz oeffnen, bis quittiert ist
    IF GVL_Anlage.eZustand = E_AnlageZustand.STOERUNG AND PRG_Geraete.fbZuluft.xOnline
        AND PRG_Geraete.fbZuluft.rTemp < GVL_Param.rFrostgrenze THEN
        rStellwert := 100.0;
    END_IF
END_CASE

// Neuen Sollwert erst ab 0,5 % Aenderung uebernehmen, sonst schreibt der Baustein jeden Zyklus auf den Bus
IF ABS(rStellwert - GVL_Anlage.rVentilSoll) >= 0.5 OR rStellwert = 0.0 OR rStellwert = 100.0 THEN
    GVL_Anlage.rVentilSoll := rStellwert;
END_IF

// Pumpe laeuft, solange das Ventil offen ist
IF GVL_Anlage.rVentilSoll > 3.0 THEN
    GVL_Anlage.xPumpeEin := TRUE;
ELSIF GVL_Anlage.rVentilSoll < 1.0 THEN
    GVL_Anlage.xPumpeEin := FALSE;
END_IF
END_PROGRAM
