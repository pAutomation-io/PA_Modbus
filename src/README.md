# Quellcode PA_Modbus (Structured Text)

Textexport der Bausteine aus `PA_Modbus.library` (Namespace `PAMB`), damit Änderungen in Git lesbar sind.
Maßgeblich ist die Bibliothek in `library/`. Methoden und Properties stehen jeweils in der Datei ihres Bausteins.

| Ordner | Inhalt |
|---|---|
| `Types/` | Aufzählungen, Strukturen, Konstanten (`E_MbError`, `E_MbDataType`, `ST_MbDiag`, `GVL_MbConst` …) |
| `Core/` | Interface `I_MbMaster`, Wert-Baustein `FB_MbValue`, PDU-/Byte-Order-/CRC-Hilfsfunktionen, Gerätestatus |
| `Signal/` | Signalaufbereitung für alle Gerätebibliotheken, siehe [README](Signal/README.md) |
| `Tcp/` | Modbus-TCP-Master `FB_MbTcpMaster` |
| `Rtu/` | Modbus-RTU-Master `FB_MbRtuMaster` |
| `Slave/` | Registerabbild, TCP-/RTU-Slave, `FB_MbSlaveValue` |

Stand: PA_Modbus 1.0.1.0 und PA_Modbus_Romutec 1.1.0.0 (14.12.2026). Die FBM-Bausteine und `CFG_MAX` = 60 in `FB_RomodBase` kommen mit PA_Modbus_Romutec 1.2.0.0. Der Quellcode von PA_Modbus ist seit 1.0.0.0 unverändert, 1.0.1.0 entfernt nur den leeren Projektinfo-Schlüssel „Placeholder“.

`Signal/` kommt mit PA_Modbus 1.1.0.0. Die Gerätebausteine in `Devices/` brauchen seit 27.12.2026 diese Version. `library/` enthält noch die älteren Stände. Gebaut werden die Bibliotheken mit `tools/bibliotheken_bauen.py`: PA_Modbus 1.1.0.0, PA_Modbus_Romutec 1.3.0.0 und PA_Modbus_Devices 1.1.0.0 (S+S, Grundfos und Belimo zusammen, Namespace PAMBD).

Seit 19.12.2026 haben alle Bausteine (FB, FC, Interfaces) den Kopfkasten nach FB_BelimoEnergyValve und kommentierte Anweisungsblöcke. Die Logik ist unverändert.

## Geräteinstanzen (eigene Bibliothek PA_Modbus_Romutec)

| Ordner | Inhalt |
|---|---|
| `Devices/romutec` | Basisbaustein, romod 16DI/8DO/8DO-R/4DIO-R/4DO-R/8AO/8AI/4DI2DO-R-3P, FBX-8UX2DO-R, FBM-4DI2DO-R/4DI4DO-RS/2DI1DO-R/8DI/4DI, Konfig- und Datenstrukturen, siehe [README](Devices/romutec/README.md) |

## Geräteinstanzen (eigene Bibliothek PA_Modbus_Grundfos)

| Ordner | Inhalt |
|---|---|
| `Devices/grundfos` | Grundfos MAGNA3 (Einzelpumpe) über CIM 200/500, siehe [README](Devices/grundfos/README.md) |

## Geräteinstanzen (eigene Bibliothek PA_Modbus_SplusS)

| Ordner | Inhalt |
|---|---|
| `Devices/spluss` | S+S Regeltechnik: THERMASGARD, HYGRASGARD, AERASGARD, PREMASGARD, LCD-SHD, RYMASKON 500/700, siehe [README](Devices/spluss/README.md) |

## Geräteinstanzen (eigene Bibliothek PA_Modbus_Belimo)

| Ordner | Inhalt |
|---|---|
| `Devices/belimo` | Basis, Luft-/Wasserantriebe ..24A-MOD, PR..-Antriebe, VAV-Compact, 2-Weg-EPIV (FW 3 und FW 4), 6-Weg-EPIV, Energy Valve, CQ24A-BAC, VAV-Universal VRU, Raumbediengerät P-22RT, siehe [README](Devices/belimo/README.md) |
