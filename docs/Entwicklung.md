# Entwicklung und Tests

[Zurück zur Übersicht](../README.md)

## Projektstruktur

| Datei in `Sources/Klang/` | Aufgabe |
| --- | --- |
| `App.swift` | Fenster, Suche, Menüs und Tastaturbefehle |
| `Model.swift` | Musikordner, Index, Auswahl, Favoriten und Warteschlange |
| `Audio.swift` | AVAudioEngine, Positionierung und Analyse von 32 Frequenzbändern |
| `Browser.swift` | Bühne, Alben, Interpreten und Titel-Popup |
| `Flow.swift` | AppKit-Karussells, Core Animation und Gesten |
| `Controls.swift` | Transport, Fortschritt und Lautstärke |
| `Stage.swift` | Genrefarben und asynchroner Bildcache |
| `Light.swift` | Metal-Shader, Partikelsystem und Übergänge |

## Bauen

```bash
swift build
./build.sh
codesign --verify --deep --strict Prisma.app
```

Das Shellskript erstellt die Release-Version, erzeugt beim ersten Build das Icon mit AppKit und verpackt alles in ein App-Bundle. Die Ad-hoc-Signatur dient der lokalen Nutzung. Für eine Veröffentlichung als signierter Download sind eine passende Developer-ID und die Notarisierung separat erforderlich.

## Musikordner anpassen

Ändere bei Bedarf `musicRoot` in `Model.swift` und die Pfade in `Tools/Audit.swift` und `Tools/Covers.swift`. Baue die App erneut. Sichere bei geschlossenem Player die bisherige `Library.json` außerhalb des Prisma-Datenordners, damit der nächste Start einen neuen Index erstellt. Die App speichert relative Dateipfade im Index und in den Favoriten.

## Lokale Prüfungen

Starte die App mindestens einmal mit einer lokalen Musiksammlung. Führe die folgenden Befehle im Projektordner aus.

```bash
swift Tools/Audit.swift
swiftc -O Sources/Klang/Audio.swift Sources/Klang/Model.swift Tools/Check.swift -o .build/Check
.build/Check
```

Der Audit prüft die ersten 512 Audioframes jeder erfassten Datei. Der zweite Test rendert je ein verfügbares Beispiel für MP3, M4A, WAV und AIFF offline und prüft das Frequenzsignal. Er erwartet ein hörbares Signal ab Sekunde acht. Eine stille Passage kann daher zu einem fehlgeschlagenen Test führen.

Für die grafische Prüfung öffnest du ein Album, wechselst die Auswahl und schließt die Titelliste mit Esc. Beide Karussells sollten sichtbar bleiben. Prüfe danach die sechs Formen in der großen Bühne.

```bash
open -n Prisma.app --args --frame-test
```

Nach 181 präsentierten Bildern steht der Durchschnitt der 180 Bildintervalle in `~/Library/Application Support/Prisma/Frames.txt`. Die Messung gilt für den aktuellen Fensterzustand und die aktuelle Systemlast.

## Cover und Datenschutz

`swift Tools/Covers.swift` liest eingebettete Bilder lokal aus und legt fehlende Cover im Bildcache an. Das Hilfsprogramm überspringt vorhandene Dateien. Diagnoseausgaben können Titel und Dateipfade enthalten. Prüfe sie vor dem Teilen. Kataloge, Bildbestände, private Hilfsskripte, Backups und kompilierte Apps gehören nicht ins Repository.
