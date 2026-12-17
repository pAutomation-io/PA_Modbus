// Prozessabbild einer MAGNA3 fuer GVL und Visualisierung (GetData()).
// Nicht verfuegbare Werte (Pumpe liefert 16#FFFF) stehen auf 0; Pruefung mit IsAvailable().
TYPE ST_GfMagna3Data :
STRUCT
    xOnline        : BOOL;             // CIM antwortet
    xTypeOk        : BOOL;             // UnitFamily 1 / UnitType 10 (MAGNA3)
    xError         : BOOL;             // Kommunikations- oder Typfehler
    xRemote        : BOOL;             // Pumpe wird ueber den Bus gefuehrt
    xOn            : BOOL;             // Pumpe ein (Statusbit)
    xRunning       : BOOL;             // Pumpe dreht
    xAlarm         : BOOL;
    xWarning       : BOOL;
    xAtMaxSpeed    : BOOL;
    xAtMinSpeed    : BOOL;
    xAtMaxPower    : BOOL;
    eControlMode   : E_GfControlMode;  // aktive Regelungsart
    eOperationMode : E_GfOperationMode;// aktive Betriebsart
    uiAlarmCode    : UINT;             // Grundfos-Alarmcode, 0 = kein Alarm
    uiWarningCode  : UINT;             // Grundfos-Warncode, 0 = keine Warnung
    rProcessFeedback : REAL;           // % (vergleichbar mit Sollwert)
    rActualSetpoint  : REAL;           // %
    rHead          : REAL;             // bar
    rDiffPressure  : REAL;             // bar
    rFlow          : REAL;             // m3/h (Schaetzwert, nur zur Ueberwachung)
    rRelPerformance: REAL;             // %
    rSpeed         : REAL;             // 1/min
    rFrequency     : REAL;             // Hz
    rMotorCurrent  : REAL;             // A
    rMotorVoltage  : REAL;             // V
    rPower         : REAL;             // W
    rLiquidTemp    : REAL;             // Grad C
    rRemoteTemp    : REAL;             // Grad C
    rRemoteTemp2   : REAL;             // Grad C
    rHeatPower     : REAL;             // W
    rHeatDiffTemp  : REAL;             // K
    udiEnergy      : UDINT;            // kWh
    udiHeatEnergy  : UDINT;            // kWh
    udiOperatingHours : UDINT;         // h
    udiPoweredHours   : UDINT;         // h
    udiStarts      : UDINT;
    rVolume        : REAL;             // m3
    uiSpecificEnergy : UINT;           // Wh/m3
END_STRUCT
END_TYPE
