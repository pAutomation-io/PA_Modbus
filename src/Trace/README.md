# Modbus-Mitschnitt und Busscan

Gibt die Telegramme der Köpfe an ein Programm auf demselben Gerät weiter, zum Beispiel an das Webinterface der IPC Box. Ausgeschaltet entsteht kein Aufwand, und der Kopf wartet nie auf den Mitschnitt: Ist der Puffer voll, werden Einträge verworfen und gezählt.

| Baustein | Aufgabe |
|---|---|
| `I_MbTraceSource` | Schnittstelle, umgesetzt von `FB_MbRtuMaster`, `FB_MbTcpMaster` und `FB_MbTcpSlave` |
| `FB_MbTraceBuffer` | Ringpuffer mit 32 Einträgen je Kopf |
| `FB_MbBusScan` | Ablauf des Busscans am RTU-Kopf |
| `FB_MbTraceServer` | Weitergabe per UDP auf 127.0.0.1 |

`I_MbMaster` ist unverändert. Beispiel: `examples/mitschnitt/PRG_Bsp_Mitschnitt.st`

## Verwenden

`FB_MbTraceServer` einmal je Task anlegen, die Köpfe dieser Task in `aitfSource` eintragen und jeden Zyklus aufrufen. Bei mehreren Tasks bekommt jeder Server einen eigenen Port (17502 bis 17505).

## Fremde Telegramme

Nur solange der Mitschnitt läuft, liest `FB_MbRtuMaster` auch in den Pausen zwischen eigenen Aufträgen mit. Was ohne eigene Anfrage ankommt, erscheint mit `E_MbError.FOREIGN`. Grenzen:

- Ein Slave, den niemand fragt, sendet nicht und bleibt unsichtbar. Den findet nur der Busscan.
- Bei anderer Baudrate oder Parität kommen nur unlesbare Bytes an.
- Während der Kopf selbst sendet, wird nicht mitgelesen. Je nach Taskzyklus stehen mehrere Telegramme in einem Eintrag oder eines ist geteilt.

## Busscan

Fragt jede Adresse im gewählten Bereich einmal ab (FC 03, Register 0, Anzahl 1). Auch eine Exception zählt als Antwort. Adressen, die das Programm selbst abfragt, werden ausgelassen. Der Scan wechselt sich mit den Aufträgen des Programms ab und ändert weder Gerätestatus noch Fehlerzähler. Eine Adresse ohne Gerät belegt den Bus für `tScanTimeout` (200 ms). Geräte, die langsamer antworten, findet er nicht. Sperren: `xAllowScan := FALSE` am `FB_MbTraceServer`.

## Datagramme

Alle beginnen mit `PMT1`, dann folgt die Art. Zahlen mit dem höchsten Byte zuerst.

Anforderungen an den Server:

| Art | Inhalt | Wirkung |
|---|---|---|
| `S` | | einschalten bzw. verlängern, mindestens alle 10 s (`tTimeout`) |
| `E` | | ausschalten, bricht auch den Busscan ab |
| `C` | Kopf, von, bis (je 1 Byte) | Busscan starten |
| `X` | Kopf (1 Byte) | Busscan abbrechen |

Antworten, Byte 5 ist immer die Nummer des Kopfs in `aitfSource`:

| Art | Inhalt ab Byte 6 |
|---|---|
| `N` | verworfene Einträge (4), Länge (1), Name: `RTU:<Port>`, `TCP:<IP>:<Port>` oder `SLAVE:<Port>` |
| `B` | Stand (1: 0 = aus, 1 = läuft, 2 = gesperrt), aktuelle Adresse (1), letzte Adresse (1), Merker für Adresse 1 bis 247 (je 1, siehe `ST_MbScan`) |
| `T` | Fehler `E_MbError` (1), Versuch (1, 255 = Busscan), Dauer in ms (4), Länge Anfrage (2), Länge Antwort (2), IP des Masters am TCP-Slave (4), Anfrage, Antwort |
