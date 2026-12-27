# PA_Modbus_SplusS – Geräteinstanzen für S+S Regeltechnik

Eigene Bibliothek, die auf **PA_Modbus** (Namespace `PAMB`) aufsetzt, Vorschlag Namespace `PAMBS`.
Jede Instanz bekommt den Kopf (`PAMB.FB_MbRtuMaster` oder `PAMB.FB_MbTcpMaster` mit Gateway) über `itfMaster`
und die Geräteadresse über `byUnitId`. Die Registerbelegung stammt ausschließlich aus den Bedienungs- und
Konfigurationsanleitungen von S+S (Nummern in den Kommentaren der Bausteine). Die Anleitungen selbst liegen nicht im Repo.

Stand 18.12.2026: In CODESYS V3.5 SP22 Patch 3 fehlerfrei übersetzt, **nicht an der Hardware getestet.** Die gemeinsamen Anschlüsse (itfMaster, byUnitId, …) stehen in jedem Baustein selbst (direkt an der FUP/CFC-Box).

## Bausteine

| Baustein | Geräte (S+S) | S+S-Anleitung |
|---|---|---|
| `FB_SsThermasgard` | THERMASGARD ALTM 1, ALTM 2, ATM 2, HFTM, MWTM, RPTM 1, RPTM 2, TM 65 (-Modbus, -Modbus-SD, -Modbus-T3) | 31200, 36000, 44700 |
| `FB_SsThermasgardRtm1` | THERMASGARD RTM 1-Modbus (P) | 32400 |
| `FB_SsHygrasgard` | HYGRASGARD AFTF, KFTF (20), RPFTF (20), TW (extern), VFTF (-Modbus, -SD, -T3) | 31800, 35900, 44800 |
| `FB_SsHygrasgardFsftm` | HYGRASGARD FSFTM-Modbus (P) | 35400 |
| `FB_SsHygrasgardRftf` | HYGRASGARD RFTF-Modbus (P, T, 5L, D5, LCD) | 32800 |
| `FB_SsAerasgard` | AERASGARD RCO2, RLQ-CO2, RFTM-CO2 (P), RFTM-LQ-PS-CO2, ACO2, ALQ-CO2, AFTM-LQ-CO2, KCO2, KLQ-CO2, KFTM-LQ-CO2, FSFTM-CO2 (P) | 35500, 37900, 39200, 39300, 45800, 45900, 46000 |
| `FB_SsPremasgard232x` | PREMASGARD 2327 / 2328-Modbus (T3, LCD) | 35800 |
| `FB_SsPremasgard714x` | PREMASGARD 7147 / 7148-Modbus (LCD) | 39400 |
| `FB_SsPremasgard724x` | PREMASGARD 7245 / 7247 / 7249 (-T, -Q, LCD) | 39000 |
| `FB_SsPremasgard814x` | PREMASGARD 8147 / 8148-Modbus (LCD) | 35200 |
| `FB_SsLcdShd` | PREMASGARD LCD-SHD-Modbus (Display für SHD / SHD-SD / SHD 692) | 43700 |
| `FB_SsRymaskon500` | RYMASKON 500 Thermostat (z. B. 512-MOD-RH) | Registertabellen MOD6.201 |
| `FB_SsRymaskon700` | RYMASKON 700 Interface (z. B. 712-MOD-RH) | Registertabellen MOD3.102 |

Hilfstypen: `FB_SsBase` (gemeinsame Basis), `FB_SsTrigger` (versteckt), `FC_SsDpScale`, `E_SsSwitch`,
`E_SsDpRange`, `E_SsPrem724xType`, `E_SsAerasgardType`, `ST_SsStatus`.

## Zuordnung der gewünschten Typen

| Gewünschter Typ | Baustein | Einstellung |
|---|---|---|
| AFTM-LQ-CO2 | `FB_SsAerasgard` | `eType := DUCT` |
| FSFTM-CO2 | `FB_SsAerasgard` | `eType := FSFTM` |
| FSFTM-CO2 mit Poti | `FB_SsAerasgard` | `eType := FSFTM, xPotentiometer := TRUE` |
| KFTM-LQ-CO2 | `FB_SsAerasgard` | `eType := DUCT` |
| RFTM-CO2 mit Poti | `FB_SsAerasgard` | `eType := ROOM, xPotentiometer := TRUE` |
| RFTM-LQ-PS-CO2 (ohne Poti, ab 2022) | `FB_SsAerasgard` | `eType := ROOM` |
| RFTM-… (übrige Raumfühler) | `FB_SsAerasgard` | `eType := ROOM` |
| AFTF, KFTF, RPFTF, TW, VFTF | `FB_SsHygrasgard` | – |
| FSFTM, FSFTM mit Poti | `FB_SsHygrasgardFsftm` | – |
| RFTF | `FB_SsHygrasgardRftf` | – |
| LCD-SHD-Modbus | `FB_SsLcdShd` | – |
| 714x | `FB_SsPremasgard714x` | `eRange` 7147 = `PA_7000`, 7148 = `PA_500` |
| 724x | `FB_SsPremasgard724x` | `eType` |
| 2327 LCD / 2328 LCD | `FB_SsPremasgard232x` | 2327 = `PA_7000`, 2328 = `PA_500` |
| 8147 LCD / 8148 LCD | `FB_SsPremasgard814x` | 8147 = `PA_7000`, 8148 = `PA_500` |
| RYMASKON 5xx | `FB_SsRymaskon500` | – |
| RYMASKON 7xx | `FB_SsRymaskon700` | – |
| ALTM1, ALTM2, ATM2, HFTM, MWTM, RPTM1, RPTM2, TM65 (alle Generationen) | `FB_SsThermasgard` | – |
| RTM1 | `FB_SsThermasgardRtm1` | – |
| RYMASKON 2xx, 2xx V2, 21x, 22x | **fehlt** | S+S veröffentlicht für die 200er-Serie keine Registertabelle (Anleitung verweist auf die Webseite, dort nicht vorhanden). Tabelle bei S+S anfragen. |

Die Funk-Varianten (wModbus) sind nicht abgedeckt; sie hängen an einem eigenen Gateway.

## Verhalten

- Messwerte werden zyklisch mit `tInterval` gelesen (Default 2 s), in einem Telegramm je Registerblock.
- Registernummern stehen wie in der Anleitung im Code. `3x0001` wird als Telegrammadresse 0 gesendet
  (Zählung ab 1). RYMASKON und LCD-SHD zählen laut S+S ab 0. Kommen Werte um ein Register verschoben an,
  `iAddrOffset` auf +1 bzw. -1 setzen.
- Einstellungen (Einheitensystem, Kalibrierung, LEDs, Overrides …) schreibt der Baustein bei Änderung und
  zusätzlich jedes Mal, wenn das Gerät wieder antwortet, sowie alle `tResend` (Default 10 min). Wichtig für
  Werte, die S+S nur flüchtig speichert (k-Faktor, Autozero-Zeit, Höhe bei PREMASGARD).
- `E_SsSwitch.KEEP` bzw. die `xWrite…`-Freigaben lassen die Einstellung im Gerät unverändert. Bei den
  RYMASKON-Bausteinen sind alle Schreibgruppen standardmäßig aus.
- Bei THERMASGARD/HYGRASGARD/PREMASGARD steht `eUnits` auf `OFF` (= SI wird geschrieben), damit die Skalierung stimmt.
- Befehle (Autozero, Taster löschen) werden auf steigende Flanke einmal geschrieben.
- `xOnline` folgt der Hauptabfrage, `xError`/`eError` sammeln alle Lese- und Schreibbausteine, `GetStatus()` liefert `ST_SsStatus`.

## Beispiele

Im Ordner [Beispiele](Beispiele) liegt zu jedem Gerätebaustein ein Beispielprogramm `PRG_Bsp_Ss…` mit RTU-Kopf, Geräteaufruf, Übernahme der Messwerte und Status für GVL oder Visualisierung. Die Programme laufen zyklisch in einer Task. Baudrate, Parität und Adresse müssen zur Einstellung am Gerät passen. Mit eingebundener Bibliothek werden die Gerätetypen mit `PAMBS.` qualifiziert.

## Busparameter (Werkseinstellung laut S+S)

- THERMASGARD/HYGRASGARD -SD: 19200 Baud 8E1, Adresse und Busparameter per DIP-Schalter.
- Übrige THERMASGARD/HYGRASGARD/AERASGARD/PREMASGARD: Adresse und Busparameter per DIP-Schalter, siehe jeweilige Anleitung.
- LCD-SHD: 9600 Baud 8N1, Einstellung im Displaymenü.
- RYMASKON 500/700: 9600 Baud 8N1, Register 300..303.

## Signalaufbereitung

Die ungefilterten Messwerte haben je einen Eingang `stSig...`. Die im Gerät gefilterten Werte bleiben unverändert. Einstellungen und Hinweise: [Signal/README](../../Signal/README.md). Ohne Einstellung bleiben alle Werte unverändert. Braucht PA_Modbus 1.1.0.0.
