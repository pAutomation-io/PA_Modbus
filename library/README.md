Hier liegen `PA_Modbus.library` (Quellbibliothek) und für Kunden `PA_Modbus.compiled-library` (ohne Quellcode).
Neue Version: in CODESYS Projektinformationen die Version erhöhen, speichern und die Datei hier ersetzen.

PA_Modbus und alle Gerätebibliotheken in einem Projekt immer gemeinsam umstellen, sonst passen die PAMB-Typen nicht zusammen.

## Versionen

| Bibliothek | Version | Änderung |
|---|---|---|
| PA_Modbus | 1.2.0.0 | Modbus-Mitschnitt und Busscan für das Webinterface der IPC Box: `FB_MbTraceServer`, `I_MbTraceSource`. `I_MbMaster` unverändert. |
| PA_Modbus_Romutec | 1.3.1.0 | Nur Abhängigkeit auf PA_Modbus 1.2.0.0. |
| PA_Modbus_Devices | 1.1.1.0 | Nur Abhängigkeit auf PA_Modbus 1.2.0.0. |
| PA_Modbus | 1.1.0.0 | Signalaufbereitung ergänzt: `FB_MbAnaSignal`, `FB_MbBinSignal` mit Strukturen und Aufzählungen. |
| PA_Modbus_Romutec | 1.3.0.0 | FBM-Module und Signalaufbereitung je Kanal ergänzt, Abhängigkeit auf PA_Modbus 1.1.0.0. |
| PA_Modbus_Devices | 1.1.0.0 | Erstmals hier: S+S, Grundfos und Belimo zusammen (Namespace `PAMBD`), mit Signalaufbereitung, Abhängigkeit auf PA_Modbus 1.1.0.0. |
| PA_Modbus | 1.0.1.0 | Leerer Schlüssel „Placeholder“ in den Projektinformationen entfernt. Er ließ beim Aktualisieren von Bibliotheken die PAMB-Referenz auf eine andere Bibliothek umspringen. Quellcode unverändert. |
| PA_Modbus_Romutec | 1.1.0.0 | romod 4DIO-R (FB_Romod4DIOR) und 4DO-R (FB_Romod4DOR) ergänzt, Placeholder-Schlüssel entfernt, Abhängigkeit auf PA_Modbus 1.0.1.0. |
