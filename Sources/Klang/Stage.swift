import SwiftUI
import AVFoundation
extension Color {
    init(_ rgb:Int){self.init(red:Double(rgb>>16)/255,green:Double((rgb>>8)&255)/255,blue:Double(rgb&255)/255)}
}
struct Theme {
    let light,mid,deep:Color
    let shape:Int
    init(_ genre:String){
        let s=genre.lowercased()
        func has(_ terms:String...)->Bool {terms.contains{s.contains($0)}}
        let colors:(Int,Int,Int,Int)
        if has("metal","punk","hard","core"){colors=(0xff754f,0xff2646,0x78152b,2)}
        else if has("jazz","soul","blues","r&b"){colors=(0xffcc79,0xff8540,0x9c3350,1)}
        else if has("rap","hip","hop"){colors=(0xd7ff60,0x56f69a,0x117f77,2)}
        else if has("elect","dance","house","ambient","techno"){colors=(0x61f5ff,0x228dff,0x5236ee,1)}
        else if has("pop","disco"){colors=(0xff99db,0xf34fb9,0x793cf8,0)}
        else if has("folk","country","world","classic","soundtrack"){colors=(0x85fbd2,0x24c8ab,0x185b78,1)}
        else {colors=(0xffb785,0xff679d,0x8855ff,0)}
        (light,mid,deep,shape)=(Color(colors.0),Color(colors.1),Color(colors.2),colors.3)
    }
}
func artwork(_ song:Song)->NSImage? {
    let asset=AVURLAsset(url:song.url)
    guard let data=asset.commonMetadata.first(where:{$0.commonKey == .commonKeyArtwork})?.dataValue,
          let src=CGImageSourceCreateWithData(data as CFData,nil),
          let cg=CGImageSourceCreateThumbnailAtIndex(src,0,[kCGImageSourceCreateThumbnailFromImageAlways:true,kCGImageSourceThumbnailMaxPixelSize:520] as CFDictionary) else {return nil}
    return NSImage(cgImage:cg,size:NSSize(width:cg.width,height:cg.height))
}
final class Images {
    static let shared=Images()
    let cache=NSCache<NSString,NSImage>()
    let loader=OperationQueue()
    init(){cache.countLimit=140;loader.maxConcurrentOperationCount=3;loader.qualityOfService = .userInitiated}
    func sleeve(_ song:Song,_ portrait:Bool)->NSImage? {
        guard let c=CGContext(data:nil,width:500,height:500,bitsPerComponent:8,bytesPerRow:0,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue) else{return nil}
        let n=seed(portrait ? song.artist:song.album)
        let hue=Double(n%360)/360
        let color=NSColor(calibratedHue:hue,saturation:0.72,brightness:0.98,alpha:1).cgColor
        c.setFillColor(NSColor(calibratedHue:hue,saturation:0.62,brightness:0.23,alpha:1).cgColor)
        c.fill(CGRect(x:0,y:0,width:500,height:500))
        c.translateBy(x:250,y:286);c.setStrokeColor(color);c.setLineWidth(2)
        for i in 1...62 {
            let r=CGFloat(80+i*2)
            c.rotate(by:CGFloat(3+n%9)*0.007)
            c.strokeEllipse(in:CGRect(x:-r,y:-r*0.56,width:2*r,height:r*1.12))
        }
        guard let cg=c.makeImage() else{return nil}
        return NSImage(cgImage:cg,size:NSSize(width:500,height:500))
    }
    func request(_ s:Song,portrait:Bool,done:@escaping(NSImage?)->Void) {
        let sub=(s.path as NSString).deletingLastPathComponent
        let artist=s.path.components(separatedBy:"/")[0]
        let key:NSString = (portrait ? "Artists/"+artist+"/portrait" : "Covers/"+sub+"/cover") as NSString
        if let img=cache.object(forKey:key){done(img);return}
        loader.addOperation {
            var result:NSImage?
            let files=portrait ? [key as String,"Covers/"+sub+"/cover"]:[key as String]
            for file in files {
                let url=folder.appendingPathComponent(file)
                if let data=try? Data(contentsOf:url),let source=CGImageSourceCreateWithData(data as CFData,nil),let cg=CGImageSourceCreateThumbnailAtIndex(source,0,[kCGImageSourceCreateThumbnailFromImageAlways:true,kCGImageSourceThumbnailMaxPixelSize:600,kCGImageSourceShouldCacheImmediately:true] as CFDictionary){
                    result=NSImage(cgImage:cg,size:NSSize(width:cg.width,height:cg.height));break
                }
            }
            let image=result ?? artwork(s) ?? self.sleeve(s,portrait)
            if let image {self.cache.setObject(image,forKey:key)}
            DispatchQueue.main.async{done(image)}
        }
    }
}
struct Cover:View {
    let song:Song
    @State var image:NSImage?
    @State var id=""
    var body:some View {
        ZStack{
            if let image {Image(nsImage:image).resizable().aspectRatio(contentMode:.fill)}
            else {Color(0x252327);Image(systemName:"opticaldisc").font(.title)}
        }.aspectRatio(1,contentMode:.fit).clipped().onChange(of:song.path,initial:true){_,key in
            id=key;image=nil;Images.shared.request(song,portrait:false){if id==key{image=$0}}
        }
    }
}
