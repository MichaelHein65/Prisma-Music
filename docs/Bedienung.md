# Prisma bedienen

[Zurück zur Übersicht](../README.md)

## Musik auswählen

Die linke Bühne zeigt das laufende Stück. Rechts kannst du in Ruhe durch die Sammlung blättern. Erst wenn du einen Titel oder ein Album startest, wechselt die Wiedergabe.

* **Karussells** lassen sich mit Trackpad, Mausrad, Ziehen und den Pfeilen bedienen. Klicke auf eine seitliche Karte, um sie in die Mitte zu holen. Nach einem Klick funktionieren auch die Pfeiltasten.
* **Titelliste** öffnet ein Popup zum ausgewählten Album. Ein Klick auf das mittlere Albumcover öffnet es ebenfalls. Die Liste schließt sich nach der Titelwahl, mit Esc, dem Schließsymbol oder einem Klick außerhalb.
* **Zurück zum laufenden Album** gelangst du über den Interpretennamen auf der Bühne oder das Menü mit den drei Punkten.
* **Suche** findet Interpreten, Alben, Titel und Genres. Wählst du einen Treffer, bilden die Suchergebnisse die neue Wiedergabeliste.
* **Herz** am Titel speichert oder entfernt einen Favoriten. Das Herz in der Kopfzeile öffnet die Favoritenansicht.
* **Würfel** startet einen zufällig ausgewählten Titel aus der Sammlung. Die gekreuzten Pfeile aktivieren die Zufallswiedergabe innerhalb der aktuellen Liste.
* **Wiederholen** schaltet zwischen Liste, Einzeltitel und Aus um.

## Tastatur

| Taste | Funktion |
| --- | --- |
| Leertaste | Wiedergabe oder Pause |
| ⌘← | Zurück, nach vier Sekunden zum Titelanfang |
| ⌘→ | Nächster Titel |
| ⌘F | Suche |
| ⌘I | Große Bühne ein- oder ausblenden |
| Esc | Popup schließen oder zur normalen Ansicht zurückkehren |

## Licht und Musik

Das Menü **Automatik** bietet Sonnenwind, Pulsar, Faltung, Helix, Polarlicht und Kometen. Im automatischen Modus gehen die Formen fließend ineinander über. Eine manuell gewählte Form bleibt aktiv, bis du wieder Automatik wählst. Fehlt das Genre eines Titels, prüft Prisma die Genreangaben des Albums und danach des Interpreten.

## Sammlung pflegen

Öffne **Wiedergabe → Neue Titel einlesen**, wenn du Musik hinzugefügt oder verschoben hast. Bereits bekannte Dateien behalten beim erneuten Einlesen ihre gespeicherten Metadaten. Favoriten beziehen sich auf den relativen Dateipfad. Nach dem Verschieben musst du sie eventuell erneut markieren.

Wenn keine Titel erscheinen, öffne in Finder mit **⇧⌘G** den Ordner `~/Music/Music/Media.localized/Music`. Prüfe, ob dort lokal verfügbare Dateien liegen. Der Scanner erkennt MP3, M4A, WAV, AIFF, FLAC und AAC. Die Wiedergabe hängt vom Codec und der Unterstützung durch macOS ab.

## Bilder ergänzen

Prisma sucht Bilder unter `~/Library/Application Support/Prisma/`. Das folgende Beispiel zeigt die Dateinamen für einen fiktiven Interpreten und ein Album.

```text
Prisma/
├── Library.json
├── Artists/
│   └── Nordlicht/
│       └── portrait
└── Covers/
    └── Nordlicht/
        └── Nachtzug/
            └── cover
```

Verwende dieselben Ordnernamen wie im Musikverzeichnis. Lege ein JPEG oder PNG unter dem Namen `portrait` oder `cover` ohne Dateiendung ab. Beende und öffne Prisma erneut, um bereits zwischengespeicherte Motive zu aktualisieren. Verwende nur Bilder, für die du die erforderlichen Rechte hast.
