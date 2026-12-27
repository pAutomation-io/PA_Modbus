PROGRAM PRG_Diagnose
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Baustein:		PRG_Diagnose
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Sammelt Messwerte und Status aller Geraete in GVL_Anlage.

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			27.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR
    i : UINT;
END_VAR

// Status je Geraet
GVL_Anlage.astGeraet[1].sName := 'romutec FBM-4DI2DO-R, Brandschutzklappen';
GVL_Anlage.astGeraet[1].xOnline := PRG_Geraete.fbBsk.xOnline;
GVL_Anlage.astGeraet[1].xFehler := PRG_Geraete.fbBsk.xError;
GVL_Anlage.astGeraet[1].xKonfigAbweichung := PRG_Geraete.fbBsk.xConfigMismatch;

GVL_Anlage.astGeraet[2].sName := 'romod 4DIO-R, Ventilator und Filter';
GVL_Anlage.astGeraet[2].xOnline := PRG_Geraete.fbIO.xOnline;
GVL_Anlage.astGeraet[2].xFehler := PRG_Geraete.fbIO.xError;
GVL_Anlage.astGeraet[2].xKonfigAbweichung := PRG_Geraete.fbIO.xConfigMismatch;

GVL_Anlage.astGeraet[3].sName := 'romod 8AI, Aussentemperatur';
GVL_Anlage.astGeraet[3].xOnline := PRG_Geraete.fbAI.xOnline;
GVL_Anlage.astGeraet[3].xFehler := PRG_Geraete.fbAI.xError;
GVL_Anlage.astGeraet[3].xKonfigAbweichung := PRG_Geraete.fbAI.xConfigMismatch;

GVL_Anlage.astGeraet[4].sName := 'S+S THERMASGARD, Zuluft';
GVL_Anlage.astGeraet[4].xOnline := PRG_Geraete.fbZuluft.xOnline;
GVL_Anlage.astGeraet[4].xFehler := PRG_Geraete.fbZuluft.xError;

GVL_Anlage.astGeraet[5].sName := 'Belimo ..24A-MOD, Heizventil';
GVL_Anlage.astGeraet[5].xOnline := PRG_Geraete.fbVentil.xOnline;
GVL_Anlage.astGeraet[5].xFehler := PRG_Geraete.fbVentil.xError;
GVL_Anlage.astGeraet[5].xKonfigAbweichung := PRG_Geraete.fbVentil.xConfigMismatch;

GVL_Anlage.astGeraet[6].sName := 'Grundfos MAGNA3, Heizungspumpe';
GVL_Anlage.astGeraet[6].xOnline := PRG_Geraete.fbPumpe.xOnline;
GVL_Anlage.astGeraet[6].xFehler := PRG_Geraete.fbPumpe.xError;

// Geraete zaehlen
GVL_Anlage.uiGeraeteOnline := 0;
FOR i := 1 TO 6 DO
    IF GVL_Anlage.astGeraet[i].xOnline THEN
        GVL_Anlage.uiGeraeteOnline := GVL_Anlage.uiGeraeteOnline + 1;
    END_IF
END_FOR
GVL_Anlage.xAlleOnline := GVL_Anlage.uiGeraeteOnline = 6;

// Messwerte und Rueckmeldungen
GVL_Anlage.rAussen := PRG_Geraete.fbAI.arValue[1];
GVL_Anlage.xAussenUngueltig := PRG_Geraete.fbAI.axLimitAlarm[1];
GVL_Anlage.rZuluft := PRG_Geraete.fbZuluft.rTemp;
GVL_Anlage.rVentilIst := PRG_Geraete.fbVentil.rRelPosition;
GVL_Anlage.aeKlappe[1] := PRG_Geraete.fbBsk.astBsk[1].eState;
GVL_Anlage.aeKlappe[2] := PRG_Geraete.fbBsk.astBsk[2].eState;
GVL_Anlage.xVentilator := PRG_Geraete.fbIO.xOnline AND PRG_Geraete.fbIO.axDI[1];
GVL_Anlage.xFilterVoll := PRG_Geraete.fbIO.xOnline AND PRG_Geraete.fbIO.axDI[2];
GVL_Anlage.xPumpe := PRG_Geraete.fbPumpe.xOnline AND PRG_Geraete.fbPumpe.xRunning;
GVL_Anlage.rPumpeLeistung := PRG_Geraete.fbPumpe.rPower;

// Softwarehand an irgendeinem Geraet
GVL_Anlage.xHandAktiv := PRG_Geraete.fbBsk.xOverrideActive OR PRG_Geraete.fbIO.xOverrideActive
    OR PRG_Geraete.fbAI.xOverrideActive OR PRG_Geraete.fbZuluft.xOverrideActive
    OR PRG_Geraete.fbVentil.xOverrideActive OR PRG_Geraete.fbPumpe.xOverrideActive;
END_PROGRAM
