# PA_Modbus_Belimo – Geräteinstanzen für Belimo

Eigene Bibliothek, die auf **PA_Modbus** (Namespace `PAMB`) aufsetzt, Vorschlag Namespace `PAMBB`.
Jede Instanz bekommt den Kopf (`PAMB.FB_MbRtuMaster`) über `itfMaster` und die Modbus-Adresse über `byUnitId`.
Werkseinstellung der Belimo-Geräte: 38400 Bd, 8N2, Adresse 1.

Grundlage sind die Modbus-Schnittstellenbeschreibungen von Belimo (Interface description, Download-Center belimo.com).
Die Datenblätter selbst liegen nicht im Repo.

| Baustein | Geräte | Belimo-Doku |
|---|---|---|
| `FB_BelimoActuator` | Luft-/Wasserantriebe ..M(C)24A-MOD, ..R24A-MOD, ..V(K)24A-MOD, ..F24A-MOD, ..RF24A-MOD, ..H24A-MOD, z. B. LM24A-MOD, NM24A-MOD, SF24A-MOD, GR24A-MOD, LR24A-MOD, NR24A-MOD, NV24A-MOD | Air/water actuators V3.08 |
| `FB_BelimoPR` | Drosselklappenantriebe PR..A-BAC-.., z. B. PRCA-BAC-S2-T | PR actuator V3.08 |
| `FB_BelimoVavCompact` | VAV-Compact ..MV-D3-MOD (z. B. LMV-D3-MOD), ..HV24A-MOD | VAV-Compact V3.08 |
| `FB_BelimoEpiv` | 2-Weg-EPIV EP..R+MOD, EP..F+MOD mit Firmware 3.x | 2-way EPIV V3.08 |
| `FB_BelimoRoomUnit` | Raumbediengerät P-22RT..-1U00A-2(B), P-22RT..-1U00D-2 | Room Operating Unit FW 2.02 |
| `FB_BelimoEpivV4` | 2-Weg-EPIV EP..R2+BAC, EP..R2+KBAC mit Firmware 4.x | 2-way EPIV V4.2 |
| `FB_BelimoEpiv6Way` | 6-Weg-EPIV EP..R-R6+BAC (z. B. EP015R-R6+BAC) | 6-way EPIV Modbus Register 2024-01 |
| `FB_BelimoEnergyValve` | Energy Valve EV..R2+BAC, EV..R2+KBAC mit Firmware 4.x | Energy Valve V4.2.1 |
| `FB_BelimoCQ` | Zonenventil-Antriebe CQ24A-BAC, CV24A-BAC | C..24A-BAC V1.07 |
| `FB_BelimoVru` | VAV-Universal VRU-D3-BAC, VRU-M1-BAC, VRU-M1R-BAC | VRU..-..BAC V1.4 |

Alle Bausteine sind nach der Doku erstellt und am 18.12. in CODESYS fehlerfrei übersetzt (mit PA_Modbus), aber noch nicht an der Hardware getestet.

## Aufbau

- `FB_BelimoBase`: Umrechnung Registernummer → Telegrammadresse (Belimo zählt ab 1, im Telegramm steht Nr. − 1),
  Serviceregister 100..104 (Busabschluss, Seriennummer, Firmware) als Onlineprüfung, Konfigurationsliste wie bei
  PA_Modbus_Romutec (`stConfig` schreiben nur auf Flanke `xWriteConfig`, automatisches Rücklesen nach `stConfigActual`,
  Meldung `xConfigMismatch`). `GetStatus()` liefert `ST_BelimoStatus`.
- `FB_BelimoActuatorBase`: Register 1..13 in einem Telegramm, Sollwert in % (`rSetpoint`), Zwangssteuerung
  (`eOverride`), Befehl (`eCommand` + Flanke `xCommand`), Stör- und Serviceinformation Register 105
  (`stMalfunction`, `xFaultActive`), Prüfung Antriebstyp Register 4.
- `tRefresh`: Ist der Bus-Watchdog (Register 110) aktiv, muss der Sollwert vor Ablauf erneut geschrieben werden.
  `tRefresh` kleiner als die Watchdog-Zeit setzen, dann schreibt der Baustein zyklisch.
- `FB_BelimoCtrlBase`: Basis der neueren Geräte (EPIV FW 4, 6-Weg-EPIV, Energy Valve, CQ, VRU). Diese haben ab
  Register 5 eigene Belegungen, deshalb liest jeder Baustein seinen Prozessblock selbst. Gemeinsam sind Sollwert,
  Zwangssteuerung (je Gerät eigenes Enum), Befehl, Register 105 roh (`wMalfunction`, Bitbelegung im Kopf des Bausteins)
  und `xFaultActive`. `GetData()` liefert `ST_BelimoValveData`. Geräte ohne Register 100 (CQ, 6-Weg) lesen nur 101..104.

## Beispiele

Im Ordner `Beispiele/` liegt zu jedem Gerätebaustein ein Beispielprogramm `PRG_Bsp_<Gerät>` mit RTU-Kopf
(`PAMB.FB_MbRtuMaster`, Belimo-Werkseinstellung 38400 Bd 8N2), Beispielkonfiguration, Sollwert und `GetData()`.
Die Programme brauchen die Bibliothek SysCom (für die Schnittstellenparameter). Mit eingebundener Bibliothek
die Belimo-Typen mit `PAMBB.` qualifizieren. Alle 10 Beispiele sind in Universal_Modbus fehlerfrei übersetzt.

## Hinweise

- Register über 100 liegen im nichtflüchtigen Speicher. Deshalb nur mit `xWriteConfig` schreiben, nie zyklisch.
- 32-Bit-Werte (Volumenstrom in der gewählten Einheit) stehen niederwertiges Wort zuerst.
- 65535 bedeutet "Register nicht unterstützt".
- Fail-Safe-Register 190/191 werden nur mit `stConfig.xFailSafe := TRUE` geschrieben (nur elektronische Fail-Safe-Geräte).
- Beim EPIV werden Regelart und Einheit (Register 117/118) nur mit `stConfig.xWriteFlowCfg := TRUE` geschrieben,
  die Werte sind roh übergeben (siehe Belimo-Doku 2-way EPIV).
- Raumbediengerät: Die Vorgaben in `ST_BelimoRoomUnitCfg` sind Beispielwerte, die Doku nennt meist keine Werkseinstellung.
  Vor dem ersten `xWriteConfig` mit `stConfigActual` vergleichen. Sollwerte (Register 22, 23, 31..36) werden bei
  Änderung geschrieben. `xWriteEnable := FALSE` macht den Baustein rein lesend.
- EPIV FW 4, 6-Weg-EPIV und Energy Valve: Werkseinstellung der Sollwertquelle ist analog. Die Vorgabe in `stConfig` ist BUS,
  wirksam erst nach `xWriteConfig`. Beim Energy Valve löst eine Änderung der Regelart (Register 117) einen Reset aus.
- Energy Valve: Sollwert Spreizung (Register 40) wird nur mit `xWriteDeltaT := TRUE` geschrieben.
- CQ24A-BAC und VRU: keine Prüfung von Register 4 (Doku nennt für CQ keinen Typwert, beim VRU kann es inaktiv sein).
- VRU: Der Baustein liest 111..129 in einem Telegramm, darin liegen laut Doku unbelegte Register. Antwortet ein Gerät
  darauf mit Fehler, den Block aufteilen.

## Noch offen

Ohne Belimo-Registerbeschreibung und deshalb noch nicht umgesetzt: Energy Valve mit Firmware 3.x (EV..F), 6-Weg-PI-Zonenventil
C6..QP-B und VSR24A-LP1-MOD. Energy Valve FW 4.0/4.1 sollte mit `FB_BelimoEnergyValve` laufen, ist aber nicht gegen eine
eigene Doku geprüft.

## Signalaufbereitung

Sollwert (`stSigSetpoint`) und die wichtigsten Messwerte (`stSigFlow`, `stSigSensor1` …) lassen sich aufbereiten. Einstellungen und Hinweise: [Signal/README](../../Signal/README.md). Ohne Einstellung bleiben alle Werte unverändert. Braucht PA_Modbus 1.1.0.0.
