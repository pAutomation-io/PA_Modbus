{attribute 'qualified_only'}
// Bedienung und Anzeige der Beispielanlage. Diese Liste online oeffnen und von hier aus bedienen.
VAR_GLOBAL
    // ---- Bedienung ----
    xAnlageEin        : BOOL;                     // Anlage ein/aus
    rSollZuluft       : REAL := 21.0;             // Sollwert Zulufttemperatur in Grad C
    xQuittieren       : BOOL;                     // auf TRUE setzen: Stoerung quittieren, setzt sich selbst zurueck
    xKonfigSchreiben  : BOOL;                     // auf TRUE setzen: Einstellungen einmal in die Geraete schreiben

    // ---- Anzeige Anlage ----
    eZustand          : E_AnlageZustand;
    sMeldung          : STRING(80);               // Ursache der letzten Stoerung
    rAussen           : REAL;                     // Aussentemperatur in Grad C
    rZuluft           : REAL;                     // Zulufttemperatur in Grad C
    rVentilSoll       : REAL;                     // Heizventil Sollwert in %
    rVentilIst        : REAL;                     // Heizventil Stellung in %
    aeKlappe          : ARRAY[1..2] OF PAMBR.E_FbmBskState;    // Brandschutzklappen 1 und 2
    xVentilator       : BOOL;                     // Rueckmeldung Ventilator
    xPumpe            : BOOL;                     // Heizungspumpe dreht
    rPumpeLeistung    : REAL;                     // Heizungspumpe in W
    xFilterVoll       : BOOL;                     // Meldung Filterwaechter, die Anlage laeuft weiter
    xAussenUngueltig  : BOOL;                     // Aussenfuehler ausserhalb der Grenzen, es gilt der Ersatzwert

    // ---- Anzeige Kommunikation ----
    astGeraet         : ARRAY[1..6] OF ST_GeraetStatus;
    uiGeraeteOnline   : UINT;
    xAlleOnline       : BOOL;
    xHandAktiv        : BOOL;                     // mindestens ein Signal auf Softwarehand
    stDiagTcp         : PAMB.ST_MbDiag;           // TCP-Kopf, nur an echten Geraeten
    stDiagRtu         : PAMB.ST_MbDiag;           // RTU-Kopf, nur an echten Geraeten

    // ---- Befehle an die Geraete (schreibt PRG_Anlage) ----
    xKlappenAuf       : BOOL;
    xVentilatorEin    : BOOL;
    xPumpeEin         : BOOL;
END_VAR
