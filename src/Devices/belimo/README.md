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

Alle Bausteine sind nach der Doku erstellt und noch nicht übersetzt und nicht an der Hardware getestet.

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

## Noch offen

Laut Wunschliste fehlen noch: Energy Valve (EV..R+BAC FW 4.x, EV..F FW 3.x), 2-Weg-EPIV mit FW 4.x (EP..R2+BAC),
VAV-Universal VRU-D3-BAC, ZoneTight CQ24A-BAC, 6-Weg-Geräte (EPIV, PI-Zonenventil C6..QP-B) sowie VSR24A-LP1-MOD.
