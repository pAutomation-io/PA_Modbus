# Signalaufbereitung (ab PA_Modbus 1.1.0.0)

Zwei Bausteine für alle Bibliotheken auf PA_Modbus. Ohne Einstellung geht jedes Signal unverändert durch, bestehende Anwendungen laufen ohne Änderung weiter.

| Baustein | Einstellung | Reihenfolge |
|---|---|---|
| `FB_MbAnaSignal` | `ST_MbAnaCfg` | Zwei-Punkt-Kennlinie, Offset, Grenzwert, Filter 1. Ordnung, Softwarehand |
| `FB_MbBinSignal` | `ST_MbBinCfg` | Negation, Ein-/Ausschaltverzögerung, Softwarehand |

Bei verletztem Grenzwert (`eLimitMode`): nur melden, begrenzen (Vorgabe), Ersatzwert ausgeben oder letzten guten Wert halten.

## In den Gerätebausteinen

| Bibliothek | Eingänge | Meldungen |
|---|---|---|
| Romutec | je Kanal `astDi`, `astDo`, `astAi`, `astAo`, beim 3-Punkt-Modul `astTarget` | `axLimitAlarm`, beim FBX `axLimitAlarmAi`/`axLimitAlarmAo` |
| Belimo, Grundfos | `stSigSetpoint` und je Messwert `stSig...` (Belimo P-22RT: nur Raumtemperatur und Feuchte) | `xLim...`, `rSetpointOut` |
| S+S | je Messwert `stSig...` | `xLim...` |

`xOverrideActive` meldet überall mindestens ein Signal auf Softwarehand. Bei romutec zeigt `xManualActive` weiterhin die Schalter am Modul.

Gut zu wissen:

- Negation und Eingangsverzögerung gibt es bei romutec auch im Modul (`stConfig`). Nur an einer Stelle einstellen, sonst hebt sich die Negation auf.
- Der Sicherheitszustand bei Busausfall (`stConfig`) liegt im Modul und kennt die Negation aus `astDo` nicht.
- Relais der FBM-Module haben wegen der Brandschutzklappen bewusst keine Softwarehand. `astBsk` nutzt immer die Rohwerte der Endlagen.
- Beim 3-Punkt-Modul wird die Zielposition weiterhin nur auf Flanke `axMove` gesendet, auch bei Softwarehand.
- Rohwerte (`aiRaw`, `wDI` usw.) bleiben unverändert.

Beispiel: `examples/signal/PRG_Bsp_Signal.st`. Test in der Simulation: `examples/signal/PRG_TestSignal.st`.
