import AppKit

let manager = FileManager.default
let app = URL(fileURLWithPath: manager.currentDirectoryPath).appendingPathComponent("Prisma.app")
let desktop = try manager.url(for: .desktopDirectory, in: .userDomainMask, appropriateFor: nil, create: false)
let alias = desktop.appendingPathComponent("Prisma")
guard manager.isExecutableFile(atPath: app.appendingPathComponent("Contents/MacOS/Prisma").path) else {
    fatalError("Bitte zuerst ./build.sh ausführen.")
}
if !manager.fileExists(atPath: alias.path) {
    let data = try app.bookmarkData(options: .suitableForBookmarkFile, includingResourceValuesForKeys: nil, relativeTo: nil)
    try URL.writeBookmarkData(data, to: alias)
}
let target = try URL(resolvingAliasFileAt: alias, options: [.withoutUI, .withoutMounting])
guard target.standardizedFileURL.path == app.standardizedFileURL.path else {
    fatalError("Ein anderer Eintrag namens Prisma liegt bereits auf dem Schreibtisch.")
}
guard let icon = NSImage(contentsOf: app.appendingPathComponent("Contents/Resources/Prisma.icns")),
      NSWorkspace.shared.setIcon(icon, forFile: alias.path, options: []) else {
    fatalError("Das App-Symbol konnte nicht gesetzt werden.")
}
print(alias.path, "→", target.path)
