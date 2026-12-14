# Prisma Music

Prisma ist ein nativer Musikplayer für macOS. Zwei Karussells führen von den Interpreten zu ihren Alben. Während die Musik spielt, formt Metal aus 49.152 Lichtpunkten bewegte Skulpturen. Farben und Formen folgen dem Genre und dem Audiosignal.

**[Bedienung](docs/Bedienung.md) · [Entwicklung und Tests](docs/Entwicklung.md)**

## Installation

Du brauchst einen Mac mit macOS 14 oder neuer, Metal-Unterstützung und Xcode mit Swift 5.9 oder neuer. Das Projekt verwendet ausschließlich Apple-Frameworks.

```bash
git clone https://github.com/MichaelHein65/Prisma-Music.git
cd Prisma-Music
./build.sh
open Prisma.app
```

Der Build erzeugt eine lokal signierte App im Projektordner. Zum Entwickeln kannst du auch `Package.swift` in Xcode öffnen.

### Auf dem Schreibtisch ablegen

```bash
swift Tools/DesktopAlias.swift
```

Der Befehl erzeugt einen Finder-Alias mit dem Prisma-Symbol. Die App bleibt im Projektordner. Ist der Name „Prisma“ auf dem Schreibtisch bereits anderweitig belegt, bricht das Skript ab.

## Erste Wiedergabe

Prisma liest beim ersten Start den lokalen Musikordner `~/Music/Music/Media.localized/Music` ein. Die erwartete Struktur ist `Interpret/Album/Titel`. Beim ersten Einlesen einer großen Sammlung kann es etwas dauern, bis die Karussells erscheinen.

1. Wähle im oberen Karussell einen Interpreten.
2. Wähle im unteren Karussell ein Album.
3. Klicke auf **Abspielen** oder öffne **Titelliste**, um mit einem bestimmten Stück zu beginnen.
4. Mit **⌘I** vergrößerst du die Visualisierung.

## Lokale Daten

Prisma spielt lokale Dateien ab und ändert weder ihre Tags noch die Apple-Music-Datenbank. Katalog, Favoriten und Bildcache bleiben auf dem Mac. Die App nutzt eingebettete Cover, lokal bereitgestellte Bilder und generierte Ersatzgrafiken. Das Repository enthält weder Musik noch fremde Cover oder Künstlerfotos.

Der Musikordner ist derzeit fest im Quellcode eingestellt. Streaming, Cloud-Titel ohne lokale Datei und kopiergeschützte Musik werden nicht unterstützt.
