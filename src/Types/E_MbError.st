{attribute 'qualified_only'}
{attribute 'strict'}
TYPE E_MbError :
(
    NONE              := 0,
    TIMEOUT           := 1,   // keine Antwort innerhalb der Antwortzeit
    NOT_CONNECTED     := 2,   // Kopf nicht verbunden
    CONNECT_FAILED    := 3,   // Verbindungsaufbau fehlgeschlagen
    SEND_FAILED       := 4,   // Senden fehlgeschlagen
    CONNECTION_LOST   := 5,   // Verbindung waehrend des Auftrags verloren
    INVALID_RESPONSE  := 6,   // Antwort passt nicht zur Anfrage
    EXCEPTION         := 7,   // Geraet meldet Modbus-Exception (siehe byException)
    QUEUE_FULL        := 8,   // Warteschlange des Kopfes voll
    NO_MASTER         := 9,   // keine Referenz auf einen Kopf
    INVALID_PARAMETER := 10,  // Adresse, Laenge oder Betriebsart ungueltig
    TYPE_MISMATCH     := 11,  // Typ am ANY-Eingang passt nicht zu eDataType
    SIZE_MISMATCH     := 12,  // Groesse am ANY-Eingang nicht durch Elementgroesse teilbar
    AREA_MISMATCH     := 13,  // BOOL nur mit Coils/Discrete Inputs und umgekehrt
    READ_ONLY_AREA    := 14,  // Schreiben auf Discrete Inputs/Input Register
    UNSUPPORTED_TYPE  := 15,  // z. B. STRING oder Struktur
    DEVICE_FAILED     := 16,  // Geraet gilt als ausgefallen, wird nur im Pruefintervall abgefragt
    CRC_ERROR         := 17,  // Pruefsumme falsch (nur RTU, nur im Mitschnitt)
    FOREIGN           := 18   // Telegramm ohne eigene Anfrage, z. B. zweiter Master (nur im Mitschnitt)
);
END_TYPE
