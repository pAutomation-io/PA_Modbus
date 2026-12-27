# PA_Modbus_Grundfos – Geräteinstanzen für Grundfos

Eigene Bibliothek, die auf **PA_Modbus** (Namespace `PAMB`) aufsetzt, Vorschlag Namespace `PAMBG`.
Aufbau wie bei `PA_Modbus_Romutec`: Jede Instanz bekommt den Kopf (`PAMB.FB_MbRtuMaster` oder
`PAMB.FB_MbTcpMaster`) über `itfMaster` und die Adresse am Kommunikationsmodul über `byUnitId`.

| Baustein | Gerät | Schnittstelle |
|---|---|---|
| `FB_GrundfosMagna3` | MAGNA3 Einzelpumpe ¹ | CIM 200 (Modbus RTU) oder CIM 500 (Modbus TCP) |

¹ In CODESYS übersetzt und in der Simulation geprüft, noch nicht an einer Pumpe getestet.

Quelle der Registerbelegung: Grundfos-Funktionsprofil „Modbus for Grundfos pumps“, 98367081 05.2025
(CIM/CIU 200 Modbus RTU, CIM/CIU 500 Modbus TCP). Das Datenblatt selbst liegt nicht im Repo.

## Was der Baustein macht

- **Lesen** (alle Holding Register, FC 03):
  - 00021–00037 CIM-Status, Gerätekennung und Softwarestand alle 10 s. `xTypeOk`, wenn UnitFamily = 1 und UnitType = 10 (MAGNA3).
  - 00201–00225 Pumpenstatus und 00301–00362 Messwerte im Intervall `tInterval`.
- **Schreiben** (FC 16, Register 00101–00104): Steuerwort (Fernsteuerung, Ein/Aus, Alarm quittieren),
  Regelungsart, Betriebsart (Auto/Min/Max) und Sollwert in % des Sollwertbereichs.
  Geschrieben wird bei Änderung, nach Wiederkehr der Verbindung und zusätzlich alle `tRefresh`.
  Mit `xReadOnly := TRUE` schreibt der Baustein nie.
- `xRemote := FALSE` gibt die Pumpe an die lokale Bedienung zurück (Bit RemoteAccessReq = 0).
- Messwerte, die die Pumpe nicht liefert (16#FFFF), stehen auf 0. `IsAvailable(322)` sagt, ob ein Register belegt ist.
- Temperaturen werden von 0,01 K in °C umgerechnet. Rohdaten stehen in `awCim`, `awStatus`, `awData`.
- `GetData()` liefert `ST_GfMagna3Data` für eine GVL oder Visualisierung.

## Inbetriebnahme

- CIM 200: Baudrate, Parität und Adresse am Modul einstellen (Drehschalter bzw. Software-Register 00003/00004/00009).
- `iAddrOffset` bleibt normal 0 (Telegrammadresse = Registernummer − 1).
- Alarm quittieren: Der Baustein hält das Bit ResetAlarm 2 s lang. Das passt zu beiden Einstellungen von CIM-Register 00005 AutoAckControlBits.
- Fernwert-Sensoren: RemoteTemp2 (00337) gibt es nur mit Temperatursensor am Analogeingang, RemotePressure1 (00316) nur mit Drucksensor.
- Wärmezähler (00352–00356, 00359/00360) brauchen an der MAGNA3 einen externen Temperatursensor.
- Ein/Aus hat Vorrang vor der Betriebsart: Min/Max wirken nur mit `xOn := TRUE`.

Beispiel: [`Beispiele/PRG_Bsp_GrundfosMagna3.st`](Beispiele/PRG_Bsp_GrundfosMagna3.st) (MAGNA3 mit CIM 500 an Modbus TCP).

## Signalaufbereitung

Sollwert (`stSigSetpoint`) und Messwerte (`stSigHead`, `stSigFlow`, `stSigLiquidTemp` …) lassen sich aufbereiten. Einstellungen und Hinweise: [Signal/README](../../Signal/README.md). Ohne Einstellung bleiben alle Werte unverändert. Braucht PA_Modbus 1.1.0.0.
