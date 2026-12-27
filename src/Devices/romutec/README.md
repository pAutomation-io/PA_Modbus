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
| `FB_Fbm4DI2DOR` | FBM-4DI2DO-R und FBM-4DI4DO-RS (2 Brandschutzklappen, Zähler) ² | 25504 |
| `FB_Fbm2DI1DOR` | FBM-2DI1DO-R und FBM-2DI1DO-R.eco (1 Brandschutzklappe, Zähler) ² | 25503 / 25502 |
| `FB_Fbm8DI` | FBM-8DI und FBM-4DI (Zähler) ² | 25508 / 25507 |

¹ Nach romutec-Doku V1.14 erstellt, noch nicht an der Hardware getestet.
² Nach romutec-Doku FBM V1.11a erstellt, übersetzt und in der CODESYS-Simulation mit nachgebildeten Modulen geprüft, noch nicht an der Hardware getestet.

Damit sind alle romod-Module der Doku V1.14 abgedeckt.

Gemeinsame Basis `FB_RomodBase`: Modultyp- und Firmwareprüfung, Lampentest, Adress-Offset und
Konfiguration (`stConfig`, schreiben nur auf Flanke `xWriteConfig`, automatisches Rücklesen nach
`stConfigActual`, Meldung `xConfigMismatch`). `GetStatus()` liefert `ST_RomodStatus` für eine GVL.

## Brandschutzklappen mit FBM-Modulen

- `axDO[n]` = TRUE öffnet Klappe n, `astBsk[n]` liefert Stellung (`E_FbmBskState`), Fehler und Laufzeiten.
- Klemmen: DI1 = Klappe 1 ZU, DI2 = Klappe 1 AUF, DI3 = Klappe 2 ZU, DI4 = Klappe 2 AUF, DO1/DO2 = Antriebe.
- Laufzeitmessung und Fehlermeldungen sind ab Werk aus: `stConfig.wBskMonitor` und die Zeiten setzen, dann einmal `xWriteConfig`.
- `FALLEN` bildet der Baustein selbst: Klappe war offen und ist trotz eingeschaltetem Relais zu.
- Anschluss am RTU-Kopf oder über ein Gateway Modbus TCP/RTU am TCP-Kopf, Beispiel in `examples/romutec/PRG_Bsp_FbmBsk.st`.
- Die Sicherheitsfunktion der Klappe muss ohne diesen Baustein funktionieren.
- Die FBB-Module von romutec sprechen nur BACnet MS/TP und lassen sich nicht anbinden.

Die `ST_*Data`-Strukturen sind für eine anlagenspezifische GVL im Anwendungsprojekt gedacht.

## Signalaufbereitung

Jeder Kanal hat einen Eingang `astDi`, `astDo`, `astAi` oder `astAo`, das 3-Punkt-Modul zusätzlich `astTarget`. FBM-Relais sind ausgenommen. Einstellungen und Hinweise: [Signal/README](../../Signal/README.md). Ohne Einstellung bleiben alle Werte unverändert. Braucht PA_Modbus 1.1.0.0.
