# Beispiel Lüftungsanlage

Kleine Lüftungsanlage mit zwei Brandschutzklappen, Ventilator, Filterwächter, Heizventil, Heizungspumpe und zwei Fühlern.
Die Geräte werden im Programm nachgebildet, das Beispiel läuft deshalb ohne Hardware.

| Kopf | Adresse | Gerät | Baustein |
|---|---|---|---|
| TCP (Gateway) | 1 | romutec FBM-4DI2DO-R, Brandschutzklappen | `PAMBR.FB_Fbm4DI2DOR` |
| RTU | 1 | romod 4DIO-R, Ventilator und Filterwächter | `PAMBR.FB_Romod4DIOR` |
| RTU | 2 | romod 8AI, Außentemperatur 0..10 V | `PAMBR.FB_Romod8AI` |
| RTU | 3 | S+S THERMASGARD, Zuluft | `PAMBD.FB_SsThermasgard` |
| RTU | 4 | Belimo ..24A-MOD, Heizventil | `PAMBD.FB_BelimoActuator` |
| RTU | 5 | Grundfos MAGNA3 | `PAMBD.FB_GrundfosMagna3` |

## Ausprobieren in der Simulation

1. Online > Simulation einschalten, einloggen, starten.
2. `GVL_Anlage` öffnen. Nach etwa 2 s steht `uiGeraeteOnline` auf 6.
3. `xAnlageEin` auf TRUE schreiben: Klappen auf, Ventilator an, danach regelt das Heizventil die Zuluft auf `rSollZuluft`.
4. In `GVL_Sim` Fehler auslösen, z. B. `xKlappeFaellt`, `xVentilatorDefekt`, `xFilterVoll` oder `axAusfallRtu[4]`.
   Die Ursache steht in `GVL_Anlage.sMeldung`, zurück geht es mit `xQuittieren`.
5. `xKonfigSchreiben` überträgt die Einstellungen aus `PRG_Geraete`, danach verschwindet `xKonfigAbweichung`.

## An echten Geräten

- In `GVL_Param` Gateway-IP und Adressen anpassen, in `PRG_Koepfe` Schnittstelle, Baudrate und Parität.
  Alle Geräte am RTU-Kopf brauchen dieselbe Baudrate und Parität.
- `xSimulation` auf FALSE setzen.
- `xKonfigSchreiben` einmal auf TRUE setzen, sonst sind Klappenüberwachung und Abschaltung bei Busausfall in den Modulen nicht eingestellt.
- Das Beispiel ersetzt keine Brandfallsteuerung und keinen Frostschutzwächter.

## Aufbau

`PLC_PRG` ruft der Reihe nach auf: `PRG_Kommunikation` (wählt echte oder nachgebildete Köpfe, ruft `PRG_Koepfe`), `PRG_Geraete`,
`PRG_Diagnose`, `PRG_Anlage`, `PRG_Simulation` und als Zusatz `PRG_Solidot`.
Die Simulation in CODESYS kennt weder Netzwerk noch Schnittstellen. `PRG_Koepfe` und `PRG_Solidot` sind dort per Pragma `IsSimulationMode` ausgenommen.

Bibliotheken: PA_Modbus 1.1.0.0, PA_Modbus_Romutec 1.3.0.0, PA_Modbus_Devices 1.1.0.0, SysCom, Standard. `PRG_Solidot` braucht
zusätzlich PA_Modbus_IO 1.2.0.0, die noch nicht in diesem Repo liegt. Ohne sie `PRG_Solidot` und seinen Aufruf in `PLC_PRG` weglassen.
