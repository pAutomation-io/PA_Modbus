# PA_Modbus_Romutec – Geräteinstanzen für romutec

Eigene Bibliothek, die auf **PA_Modbus** (Namespace `PAMB`) aufsetzt. Jede Instanz bekommt den Kopf
(`PAMB.FB_MbRtuMaster` oder `PAMB.FB_MbTcpMaster`) über `itfMaster` und die Moduladresse über `byUnitId`.
Am Hardwareaufbau (CM5, 57600 Baud 8N1) am 12.12.2026 getestet (außer den mit ¹ markierten Bausteinen).

| Baustein | Modul | Modultyp |
|---|---|---|
| `FB_Romod16DI` | romod 16DI | 5116 |
| `FB_Romod8DO` | romod 8DO / 8DO-R (Handbedienebene) | 5008 / 5508 |
| `FB_Romod4DIOR` | romod 4DIO-R (4 DI, 4 Relais mit Handschaltern, DI-Kopplung, Verriegelung, Zähler) ¹ | 5504 |
| `FB_Romod4DOR` | romod 4DO-R (4 bistabile Relais, Taster Hand/Automatik) ¹ | 5404 |
| `FB_Romod8AO` | romod 8AO (Handbedienebene, Potis) | 5208 |
| `FB_Romod8AI` | romod 8AI (Fühlertyp `E_RomodAiSensor`) | 5308 |
| `FB_Romod4DI2DOR3P` | romod 4DI2DO-R-3P (2 Jalousie-/3-Punkt-Kanäle) | 5514 |
| `FB_Fbx8UX2DOR` | romutec FBX-8UX2DO-R (8 universelle I/O, 2 Relais) | 25510 |

¹ Nach romutec-Doku V1.14 erstellt, noch nicht an der Hardware getestet.

Damit sind alle romod-Module der Doku V1.14 abgedeckt.

Gemeinsame Basis `FB_RomodBase`: Modultyp- und Firmwareprüfung, Lampentest, Adress-Offset und
Konfiguration (`stConfig`, schreiben nur auf Flanke `xWriteConfig`, automatisches Rücklesen nach
`stConfigActual`, Meldung `xConfigMismatch`). `GetStatus()` liefert `ST_RomodStatus` für eine GVL.

Die `ST_*Data`-Strukturen sind für eine anlagenspezifische GVL im Anwendungsprojekt gedacht.
