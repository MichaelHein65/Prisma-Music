import Foundation
import AVFoundation
let root=FileManager.default.homeDirectoryForCurrentUser
let base=root.appendingPathComponent("Library/Application Support/Prisma")
let data=try Data(contentsOf:base.appendingPathComponent("Library.json"))
let songs=try JSONSerialization.jsonObject(with:data) as! [[String:Any]]
let covers=base.appendingPathComponent("Covers")
try FileManager.default.createDirectory(at:covers,withIntermediateDirectories:true)
var seen=Set<String>()
for s in songs {
    let path=s["path"] as! String
    let album=(path as NSString).deletingLastPathComponent
    if seen.contains(album) || FileManager.default.fileExists(atPath:covers.appendingPathComponent(album).appendingPathComponent("cover").path) {continue}
    let url=root.appendingPathComponent("Music/Music/Media.localized/Music").appendingPathComponent(path)
    autoreleasepool {
        let asset=AVURLAsset(url:url)
        if let data=asset.commonMetadata.first(where:{$0.commonKey == .commonKeyArtwork})?.dataValue {
            let out=covers.appendingPathComponent(album)
            try? FileManager.default.createDirectory(at:out,withIntermediateDirectories:true)
            try? data.write(to:out.appendingPathComponent("cover"),options:.atomic)
            seen.insert(album)
        }
    }
}
print(seen.count)
