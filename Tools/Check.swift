import Foundation
import AVFoundation
@main struct Check {
 static func main() throws {
    let tracks=try JSONDecoder().decode([Song].self,from:Data(contentsOf:indexURL))
    print(tracks.count,group(tracks).count)
    for ext in ["mp3","m4a","wav","aiff"]{
        guard let s=tracks.first(where:{$0.url.pathExtension.lowercased()==ext && $0.duration>12}) else{continue}
        let d=Deck()
        let fmt=AVAudioFormat(standardFormatWithSampleRate:44100,channels:2)!
        try d.engine.enableManualRenderingMode(.offline,format:fmt,maximumFrameCount:4096)
        try d.load(s.url)
        try d.seek(8,play:true)
        let buffer=AVAudioPCMBuffer(pcmFormat:fmt,frameCapacity:4096)!
        var peak=0.0
        for _ in 0..<18 {
            if try d.engine.renderOffline(4096,to:buffer) == .success {
                d.meter.consume(buffer)
                peak=max(peak,d.meter.read().max() ?? 0)
            }
        }
        print(ext,s.title,peak,d.duration)
        precondition(peak>0)
        d.node.pause();try d.resume();d.engine.stop()
    }
 }
}
