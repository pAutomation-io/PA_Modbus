PROGRAM PRG_TestGeraete
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Baustein:		PRG_TestGeraete
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
Prueft echte Geraetebausteine gegen nachgebildete Module: erst mit Vorgabewerten, dann mit Signalaufbereitung.
Laeuft von selbst, Dauer etwa 6 s. axOk zeigt jeden Fall, xAllOk das Gesamtergebnis (gueltig mit xDone).

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			27.12.2026		Jens Pasch (pAutomation.io)						Erstellung

####################################################################################################################*)
VAR
    axOk    : ARRAY[1..18] OF BOOL;
    xAllOk  : BOOL;
    xDone   : BOOL;
    fbK     : ARRAY[1..6] OF FB_TestKopf;
    fbAI    : PAMBR.FB_Romod8AI;
    fbDIO   : PAMBR.FB_Romod4DIOR;
    fbAO    : PAMBR.FB_Romod8AO;
    fbTemp  : PAMBD.FB_SsThermasgard;
    fbVav   : PAMBD.FB_BelimoVavCompact;
    fbPumpe : PAMBD.FB_GrundfosMagna3;
    tonStep : TON;
    uiStep  : UINT;
    uiI     : UINT;
    wReg    : WORD;
    rAlt    : REAL;
END_VAR
CASE uiStep OF
0:
    // Abbilder fuellen: Modultypen und Messwerte
    wReg := 5308; fbK[1].fbImage.WriteRegs(PAMB.E_MbArea.HOLDING_REGISTER, 10, 1, ADR(wReg));
    wReg := 4200; fbK[1].fbImage.WriteRegs(PAMB.E_MbArea.HOLDING_REGISTER, 501, 1, ADR(wReg));
    wReg := 5504; fbK[2].fbImage.WriteRegs(PAMB.E_MbArea.HOLDING_REGISTER, 10, 1, ADR(wReg));
    wReg := 5;    fbK[2].fbImage.WriteRegs(PAMB.E_MbArea.HOLDING_REGISTER, 101, 1, ADR(wReg));
    wReg := 5208; fbK[3].fbImage.WriteRegs(PAMB.E_MbArea.HOLDING_REGISTER, 10, 1, ADR(wReg));
    wReg := 215;  fbK[4].fbImage.WriteRegs(PAMB.E_MbArea.INPUT_REGISTER, 0, 1, ADR(wReg));
    wReg := INT_TO_WORD(PAMBD.E_BelimoActuatorType.VAV_EPIV); fbK[5].fbImage.WriteRegs(PAMB.E_MbArea.HOLDING_REGISTER, 3, 1, ADR(wReg));
    wReg := 5000; fbK[5].fbImage.WriteRegs(PAMB.E_MbArea.HOLDING_REGISTER, 10, 1, ADR(wReg));
    wReg := 1;    fbK[6].fbImage.WriteRegs(PAMB.E_MbArea.HOLDING_REGISTER, 29, 1, ADR(wReg));
    wReg := 10;   fbK[6].fbImage.WriteRegs(PAMB.E_MbArea.HOLDING_REGISTER, 30, 1, ADR(wReg));
    wReg := 5000; fbK[6].fbImage.WriteRegs(PAMB.E_MbArea.HOLDING_REGISTER, 300, 1, ADR(wReg));
    fbDIO.axDO[2] := TRUE; fbAO.aiSetpoint[1] := 777; fbAO.aiSetpoint[2] := 1200;
    fbVav.rSetpoint := 40.0; fbPumpe.rSetpoint := 40.0;
    uiStep := 1;
1:
    IF tonStep.Q THEN
        // 8AI Vorgabe: Messwert kommt an
        axOk[1] := fbAI.xTypeOk AND fbAI.aiRaw[1] = 4200 AND fbAI.arValue[1] <> 0.0 AND NOT fbAI.xOverrideActive;
        rAlt := fbAI.arValue[1];
        // 4DIO-R Vorgabe: Eingaenge unveraendert
        axOk[2] := fbDIO.axDI[1] AND NOT fbDIO.axDI[2] AND fbDIO.axDI[3] AND NOT fbDIO.xOverrideActive;
        // 4DIO-R Vorgabe: Ausgang 2 geschrieben
        axOk[3] := fbK[2].fbImage.ReadRegs(PAMB.E_MbArea.HOLDING_REGISTER, 121, 1, ADR(wReg)) AND_THEN wReg = 2;
        // 8AO Vorgabe: Sollwert unveraendert
        axOk[4] := fbK[3].fbImage.ReadRegs(PAMB.E_MbArea.HOLDING_REGISTER, 521, 1, ADR(wReg)) AND_THEN wReg = 777;
        // 8AO Vorgabe: auf 1000 begrenzt
        axOk[5] := fbK[3].fbImage.ReadRegs(PAMB.E_MbArea.HOLDING_REGISTER, 522, 1, ADR(wReg)) AND_THEN wReg = 1000;
        // THERMASGARD Vorgabe: 21,5 Grad
        axOk[6] := fbTemp.xOnline AND ABS(fbTemp.rTemp - 21.5) < 0.001 AND NOT fbTemp.xLimTemp;
        // VAV Vorgabe: Volumenstrom 5,0
        axOk[7] := ABS(fbVav.rAbsFlow - 5.0) < 0.001;
        // VAV Vorgabe: Sollwert 40 %
        axOk[8] := fbK[5].fbImage.ReadRegs(PAMB.E_MbArea.HOLDING_REGISTER, 0, 1, ADR(wReg)) AND_THEN wReg = 4000;
        // MAGNA3 Vorgabe: Foerderhoehe 5,0 bar
        axOk[9] := fbPumpe.xTypeOk AND ABS(fbPumpe.rHead - 5.0) < 0.001;
        // MAGNA3 Vorgabe: Sollwert 40 %
        axOk[10] := fbK[6].fbImage.ReadRegs(PAMB.E_MbArea.HOLDING_REGISTER, 103, 1, ADR(wReg)) AND_THEN wReg = 4000;

        // Aufbereitung einschalten
        fbAI.astAi[1].rOffset := 1.5;
        fbDIO.astDi[1].xInvert := TRUE; fbDIO.astDo[1].eManual := PAMB.E_MbManual.ON; fbDIO.astDo[2].xInvert := TRUE;
        fbAO.astAo[1].xManual := TRUE; fbAO.astAo[1].rManValue := 250.0;
        fbTemp.stSigTemp.xLimit := TRUE; fbTemp.stSigTemp.rMax := 20.0;
        fbVav.stSigFlow.rOffset := 1.0; fbVav.stSigSetpoint.xLimit := TRUE; fbVav.stSigSetpoint.rMax := 30.0;
        fbPumpe.stSigHead.rOffset := 0.5; fbPumpe.stSigSetpoint.xManual := TRUE; fbPumpe.stSigSetpoint.rManValue := 25.0;
        uiStep := 2;
    END_IF
2:
    IF tonStep.Q THEN
        // 8AI Offset, nicht aufaddiert
        axOk[11] := ABS(fbAI.arValue[1] - rAlt - 1.5) < 0.001;
        // 4DIO-R Eingang 1 negiert, nicht hin- und hergeschaltet
        axOk[12] := NOT fbDIO.axDI[1] AND fbDIO.axDI[3];
        // 4DIO-R Ausgang 1 von Hand, Ausgang 2 negiert
        axOk[13] := fbDIO.xOverrideActive AND fbK[2].fbImage.ReadRegs(PAMB.E_MbArea.HOLDING_REGISTER, 121, 1, ADR(wReg)) AND_THEN wReg = 1;
        // 8AO Handwert
        axOk[14] := fbK[3].fbImage.ReadRegs(PAMB.E_MbArea.HOLDING_REGISTER, 521, 1, ADR(wReg)) AND_THEN wReg = 250;
        // THERMASGARD Grenzwert mit Meldung
        axOk[15] := ABS(fbTemp.rTemp - 20.0) < 0.001 AND fbTemp.xLimTemp;
        // VAV Offset, nicht aufaddiert
        axOk[16] := ABS(fbVav.rAbsFlow - 6.0) < 0.001;
        // VAV Sollwert auf 30 % begrenzt
        axOk[17] := fbK[5].fbImage.ReadRegs(PAMB.E_MbArea.HOLDING_REGISTER, 0, 1, ADR(wReg)) AND_THEN wReg = 3000;
        // MAGNA3 Offset und Handsollwert
        axOk[18] := ABS(fbPumpe.rHead - 5.5) < 0.001 AND fbK[6].fbImage.ReadRegs(PAMB.E_MbArea.HOLDING_REGISTER, 103, 1, ADR(wReg)) AND_THEN wReg = 2500;
        xAllOk := TRUE;
        FOR uiI := 1 TO 18 DO
            xAllOk := xAllOk AND axOk[uiI];
        END_FOR
        xDone := TRUE;
        uiStep := 3;
    END_IF
END_CASE
tonStep(IN := (uiStep = 1 OR uiStep = 2) AND NOT tonStep.Q, PT := T#3S);

// Koepfe und Geraete aufrufen
FOR uiI := 1 TO 6 DO
    fbK[uiI]();
END_FOR
fbAI(itfMaster := fbK[1], tInterval := T#100MS);
fbDIO(itfMaster := fbK[2], tInterval := T#100MS);
fbAO(itfMaster := fbK[3], tInterval := T#100MS);
fbTemp(itfMaster := fbK[4], tInterval := T#100MS);
fbVav(itfMaster := fbK[5], tInterval := T#100MS);
fbPumpe(itfMaster := fbK[6], tInterval := T#100MS);
END_PROGRAM
