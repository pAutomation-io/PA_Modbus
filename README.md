# PA_Modbus

Lizenzfreier Modbus-Treiber für CODESYS: **Modbus TCP und Modbus RTU, Master und Slave**, als CODESYS-Bibliothek.
PA_Modbus nutzt nur die freien Systembibliotheken der CODESYS-Runtime (SysSocket, SysCom). Pro Steuerung fallen deshalb keine Zusatzlizenzen für Modbus an.

Herausgeber: **pAutomation.io**

## Leistungsmerkmale

- Modbus TCP Master und Modbus RTU Master (RS-485) mit gleicher Schnittstelle (`I_MbMaster`)
- Modbus TCP Slave (bis 8 Verbindungen) und Modbus RTU Slave auf einem gemeinsamen Registerabbild
- Universeller Wert-Baustein `FB_MbValue` mit ANY-Eingang: Einzelwerte und Arrays, die Registeranzahl wird automatisch berechnet
- 15 Datentypen (BOOL bis LREAL), vier Byte-Reihenfolgen
- Betriebsarten: zyklisch lesen, lesen/schreiben auf Trigger, schreiben bei Änderung
- Signalaufbereitung je Kanal in allen Geräteinstanzen: Kennlinie, Offset, Grenzwert, Filter, Negation, Verzögerung, Softwarehand (`src/Signal`)
- Gerätestatus: ausgefallene Teilnehmer werden nur noch im Prüfintervall abgefragt
- Mitschnitt aller Telegramme und Busscan auf unbekannte Geräte, zur Anzeige im Webinterface der IPC Box (`src/Trace`)
- Diagnose je Kopf und je Wert, sauberes Freigeben von Socket/COM bei Download und Online-Change
- Geräteinstanzen für romutec romod-Module (16DI, 8DO, 8DO-R, 4DIO-R, 4DO-R, 8AO, 8AI, 4DI2DO-R-3P), FBX-8UX2DO-R und FBM-Module in der eigenen Bibliothek PA_Modbus_Romutec (Namespace `PAMBR`)
- Geräteinstanzen für Belimo (Stellantriebe ..24A-MOD, PR..-Antriebe, VAV-Compact, 2-Weg-EPIV FW 3 und FW 4, 6-Weg-EPIV, Energy Valve, CQ24A-BAC, VAV-Universal VRU, Raumbediengerät P-22RT) in der eigenen Bibliothek PA_Modbus_Devices (Namespace `PAMBD`), siehe `src/Devices/belimo`
- Geräteinstanzen für S+S Regeltechnik und Grundfos MAGNA3, ebenfalls in PA_Modbus_Devices, siehe `src/Devices/spluss` und `src/Devices/grundfos`

## Systemvoraussetzungen

- CODESYS V3.5 und CODESYS Control Runtime (getestet mit Runtime 4.22)
- Getestet auf CODESYS Control for Linux ARM64 SL (Raspberry Pi CM5, Waveshare IPC-Box) und auf einem x86-Industrie-PC mit CODESYS Control for Linux, jeweils unter Debian 13, mit RS-485 und Ethernet

## Ordner

| Ordner | Inhalt |
|---|---|
| `library/` | `PA_Modbus.library`, `PA_Modbus_Romutec.library` und `PA_Modbus_Devices.library` |
| `examples/` | Beispiel- und Testprojekt `Universal_Modbus.project` |
| `src/` | Quellcode als Text (Structured Text), damit Änderungen in Git lesbar sind |
| `docs/` | Benutzerhandbuch (PDF) |

## Schnellstart

1. In CODESYS **Tools > Bibliotheks-Repository > Installieren** und `library/PA_Modbus.library` wählen.
2. Im Bibliotheksverwalter der Applikation **PA_Modbus** hinzufügen (Namespace `PAMB`).
3. Kopf anlegen und Werte daran hängen:

```iecst
VAR
    fbTcp  : PAMB.FB_MbTcpMaster := (xEnable := TRUE, sIpAddress := '192.168.0.100');
    fbTemp : PAMB.FB_MbValue;
    arTemp : ARRAY[1..8] OF REAL;
END_VAR

fbTcp();   // Kopf zuerst
fbTemp(itfMaster := fbTcp, anyValue := arTemp, byUnitId := 1,
       eArea := PAMB.E_MbArea.INPUT_REGISTER, uiAddress := 0,
       eDataType := PAMB.E_MbDataType.REAL_,
       eMode := PAMB.E_MbMode.READ_CYCLIC, tInterval := T#1S);
```

Details stehen im [Benutzerhandbuch](docs/PA_Modbus_Benutzerhandbuch.pdf).

## Lizenz

PA_Modbus ist Open Source unter der [Apache License 2.0](LICENSE). Das gilt für den Treiber und für die Geräteinstanzen (PA_Modbus_Romutec, PA_Modbus_Devices). Du darfst den Code frei nutzen, ändern und weitergeben, auch kommerziell. Bitte behalte dabei die Hinweise aus [NOTICE](NOTICE) bei.

© 2026 pAutomation.io

## Mitmachen und Unterstützung

Fehler und Wünsche bitte als Issue melden. Pull Requests, besonders für neue Geräteinstanzen, sind willkommen.

Du brauchst Unterstützung bei Inbetriebnahme, eine Geräteinstanz für dein Gerät oder ein komplettes CODESYS-Projekt? pAutomation.io bietet das als Dienstleistung an: https://pautomation.io

CODESYS ist eine Marke der CODESYS GmbH. romod und FBX sind Produkte der romutec Steuer- u. Regelsysteme GmbH. Dieses Projekt steht in keiner Verbindung zu diesen Unternehmen.
