FUNCTION_BLOCK FB_Romod8AI EXTENDS FB_RomodBase
(*####################################################################################################################
Erstellt durch:

pAutomation.io
Jens Pasch

Bibliothek:		PA_Modbus_Romutec (Namespace PAMBR), benoetigt PA_Modbus (PAMB)
Baustein:		FB_Romod8AI
Lizenz:			Apache 2.0

Compiler Version:	3.5.22.30

Beschreibung:
romod 8AI (5308): 8 Analogeingaenge, Fuehlertyp je Kanal einstellbar (E_RomodAiSensor).
R501..R508 Messwerte (vorzeichenbehaftet). Fuehlertyp und Delta stehen in stConfig
(Schreiben mit Flanke xWriteConfig, liegen im EEPROM).
ACHTUNG: An einen Eingang, der auf Widerstandsfuehler steht, keinen aktiven 0..10-V-Fuehler anschliessen.
Kanaele lassen sich in der Steuerung ueber astAi aufbereiten (Kennlinie, Offset, Grenzwert, Filter, Softwarehand).

------Revisionsanzeiger------

Version			Datum			Verantwortlicher								Bemerkung
******************************************************************************************************************************************************************

1.0.0			18.12.2026		Jens Pasch (pAutomation.io)						Erstellung
1.1.0			27.12.2026		Jens Pasch (pAutomation.io)						Signalaufbereitung ergaenzt (ab PA_Modbus 1.1.0.0)

####################################################################################################################*)
VAR_INPUT
    stConfig : ST_Romod8AICfg;                    // z. B. stConfig.aeSensor[1] := E_RomodAiSensor.PT1000
    astAi : ARRAY[1..8] OF PAMB.ST_MbAnaCfg;   // Aufbereitung je Kanal, wirkt auf arValue
END_VAR
VAR_OUTPUT
    aiRaw          : ARRAY[1..8] OF INT;          // Rohwert laut Doku
    arValue        : ARRAY[1..8] OF REAL;         // skaliert: V, Ohm oder Grad C (nach Fuehlertyp im Modul)
    aeSensor       : ARRAY[1..8] OF E_RomodAiSensor;   // im Modul eingestellter Fuehlertyp
    stConfigActual : ST_Romod8AICfg;              // im Modul gelesene Konfiguration
    axLimitAlarm    : ARRAY[1..8] OF BOOL;   // Grenzwert verletzt
    xOverrideActive : BOOL;                  // mindestens ein Kanal auf Softwarehand
END_VAR
VAR
    fbRaw : PAMB.FB_MbValue;
    i     : INT;
    afbSig : ARRAY[1..8] OF PAMB.FB_MbAnaSignal;
END_VAR

// Geraeteparameter fuer die Basis (erwarteter Modultyp)
uiTypeA := 5308;
uiTypeB := 5308;

// Konfigurationsliste: Fuehlertyp und Delta je Kanal. Geschrieben wird nur auf Flanke xWriteConfig
FOR i := 1 TO 8 DO
    CfgSet(INT_TO_UINT(3 + i),  INT_TO_UINT(1500 + i), INT_TO_UINT(stConfig.aeSensor[i]));
    CfgSet(INT_TO_UINT(11 + i), INT_TO_UINT(1590 + i), INT_TO_UINT(stConfig.aiDelta[i]));
END_FOR

// Basis aufrufen (Typ, Firmware, Lampentest, Konfigurationsablauf)
SUPER^();

// Gelesene Ist-Konfiguration zurueckgeben, Fuehlertyp fuer die Skalierung merken
FOR i := 1 TO 8 DO
    stConfigActual.aeSensor[i] := UINT_TO_INT(CfgAct(INT_TO_UINT(3 + i)));
    stConfigActual.aiDelta[i]  := UINT_TO_INT(CfgAct(INT_TO_UINT(11 + i)));
    aeSensor[i] := stConfigActual.aeSensor[i];
END_FOR

// Messwerte R501..R508 lesen (zyklisch)
fbRaw(
    itfMaster := itfMaster,
    xEnable   := xEnable,
    anyValue  := aiRaw,
    byUnitId  := byUnitId,
    uiAddress := RegAdr(501),
    eDataType := PAMB.E_MbDataType.INT_,
    eMode     := PAMB.E_MbMode.READ_CYCLIC,
    tInterval := tInterval);

// Rohwerte nach eingestelltem Fuehlertyp skalieren
FOR i := 1 TO 8 DO
    CASE aeSensor[i] OF
    E_RomodAiSensor.VOLT_0_10:
        arValue[i] := INT_TO_REAL(aiRaw[i]) / 1000.0;    // Volt
    E_RomodAiSensor.OHM_0_5K:
        arValue[i] := INT_TO_REAL(aiRaw[i]) / 10.0;      // Ohm
    E_RomodAiSensor.OHM_0_15K:
        arValue[i] := INT_TO_REAL(aiRaw[i]);             // Ohm
    E_RomodAiSensor.PT100, E_RomodAiSensor.PT1000, E_RomodAiSensor.NI1000, E_RomodAiSensor.NI1000_LG,
    E_RomodAiSensor.KTY81_110, E_RomodAiSensor.KTY81_210, E_RomodAiSensor.NTC20K, E_RomodAiSensor.NTC10K,
    E_RomodAiSensor.KP10_LM235:
        arValue[i] := INT_TO_REAL(aiRaw[i]) / 10.0;      // Grad C
    ELSE
        arValue[i] := INT_TO_REAL(aiRaw[i]);
    END_CASE
END_FOR

// Messwerte aufbereiten (Vorgabe: unveraendert)
xOverrideActive := FALSE;
FOR i := 1 TO 8 DO
    afbSig[i](
        rIn         := arValue[i],
        xValid      := xOnline,
        stCfg       := astAi[i],
        rOut        => arValue[i],
        xLimitAlarm => axLimitAlarm[i]);
    xOverrideActive := xOverrideActive OR afbSig[i].xManualActive;
END_FOR

// Sammelfehler: Kommunikationsfehler dieses Bausteins ergaenzen
xError := xError OR (xEnable AND fbRaw.xError);
END_FUNCTION_BLOCK
