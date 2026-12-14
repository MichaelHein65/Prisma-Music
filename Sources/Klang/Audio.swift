import Foundation
import AVFoundation

final class Meter: @unchecked Sendable {
    private let lock = NSLock()
    private var levels = [Double](repeating:0,count:32)
    func read() -> [Double] { lock.lock(); defer {lock.unlock()}; return levels }
    func consume(_ buffer: AVAudioPCMBuffer) {
        guard let data = buffer.floatChannelData?[0] else {return}
        let n = min(2048,Int(buffer.frameLength))
        guard n > 0 else {return}
        var result = [Double]()
        for bin in 0..<32 {
            let w = 2 * Double.pi * 48 * pow(250,Double(bin)/31) / buffer.format.sampleRate
            let c = 2*cos(w)
            var a=0.0,b=0.0
            for i in 0..<n {
                let v = Double(data[i]) + c*a - b
                b=a; a=v
            }
            result.append(min(1,sqrt(max(0,a*a+b*b-c*a*b))/Double(n)*18))
        }
        lock.lock()
        for i in 0..<32 {levels[i] = max(result[i],levels[i]*0.83)}
        lock.unlock()
    }
}
final class Deck {
    let engine=AVAudioEngine(), node=AVAudioPlayerNode(), meter=Meter()
    var file:AVAudioFile?
    var token=0, offset=0.0
    var ended:(()->Void)?
    var duration:Double {guard let file else{return 0};return Double(file.length)/file.processingFormat.sampleRate}
    var position:Double {
        guard let time=node.lastRenderTime,let t=node.playerTime(forNodeTime:time) else{return offset}
        return min(duration,offset+Double(t.sampleTime)/t.sampleRate)
    }
    init(){
        engine.attach(node)
        engine.mainMixerNode.installTap(onBus:0,bufferSize:2048,format:nil){[meter] buffer,_ in meter.consume(buffer)}
    }
    func load(_ url:URL) throws {
        token += 1; node.stop();engine.stop(); file=nil
        let input=try AVAudioFile(forReading:url)
        guard input.length>0 else {throw CocoaError(.fileReadCorruptFile)}
        engine.connect(node,to:engine.mainMixerNode,format:input.processingFormat)
        file=input
        try seek(0,play:true)
    }
    func seek(_ seconds:Double,play:Bool) throws {
        guard let file else{return}
        token += 1; let id=token
        node.stop()
        offset=max(0,min(seconds,duration-0.05))
        let start=AVAudioFramePosition(offset*file.processingFormat.sampleRate)
        node.scheduleSegment(file,startingFrame:start,frameCount:AVAudioFrameCount(file.length-start),at:nil,completionCallbackType:.dataPlayedBack){[weak self] _ in
            DispatchQueue.main.async {guard let self,self.token==id else{return};self.ended?()}
        }
        if play {try resume()}
    }
    func resume() throws {if !engine.isRunning {try engine.start()};node.play()}
}
