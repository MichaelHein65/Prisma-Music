import Foundation
import AVFoundation
let root=FileManager.default.homeDirectoryForCurrentUser
let data=try Data(contentsOf:root.appendingPathComponent("Library/Application Support/Prisma/Library.json"))
let songs=try JSONSerialization.jsonObject(with:data) as! [[String:Any]]
var count=0
for s in songs {
    autoreleasepool {
        let path=s["path"] as! String
        let url=root.appendingPathComponent("Music/Music/Media.localized/Music").appendingPathComponent(path)
        guard let f=try? AVAudioFile(forReading:url), f.length>0, let buf=AVAudioPCMBuffer(pcmFormat:f.processingFormat,frameCapacity:512), (try? f.read(into:buf,frameCount:512)) != nil,buf.frameLength>0 else {print(path);return}
        count+=1
    }
}
print(count,"von",songs.count)
