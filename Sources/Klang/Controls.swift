import SwiftUI
struct Glyph:View {
    let icon:String,help:String,size:CGFloat,action:()->Void
    @State var hover=false
    init(_ icon:String,_ help:String,_ size:CGFloat=15,action:@escaping ()->Void){
        self.icon=icon;self.help=help;self.size=size;self.action=action
    }
    var body:some View {
        Button(action:action){Image(systemName:icon).font(.system(size:size,weight:.medium)).frame(width:size+15,height:size+15).background(.white.opacity(hover ? 0.13:0),in:Circle()).contentShape(Circle())}.buttonStyle(.plain).help(help).accessibilityLabel(help).onHover{hover=$0}
    }
}
struct Rail:View {
    let value:Double,color:Color,change:(Double)->Void
    @State var drag:Double?
    @State var hover=false
    var body:some View {
        GeometryReader {geo in
            let w=geo.size.width
            let p=max(0,min(1,drag ?? value))
            ZStack(alignment:.leading){
                Capsule().fill(.white.opacity(0.17)).frame(height:4)
                Capsule().fill(color).frame(width:w*p,height:4)
                Circle().fill(color).frame(width:hover ? 12:8).offset(x:w*p-(hover ? 6:4))
            }.frame(maxHeight:.infinity).contentShape(Rectangle()).onHover{hover=$0}
            .gesture(DragGesture(minimumDistance:0).onChanged{drag=max(0,min(1,$0.location.x/w))}.onEnded{v in change(max(0,min(1,v.location.x/w)));drag=nil})
        }.frame(height:20)
    }
}
struct Transport:View {
    @ObservedObject var m:Model
    let tint:Color
    var body:some View {
        HStack(spacing:16){
            Glyph("shuffle","Zufallswiedergabe"){m.shuffle.toggle()}.foregroundStyle(m.shuffle ? tint:.secondaryWhite)
            Glyph("backward.fill","Zurück",19){m.next(-1)}
            Button(action:m.toggle){Image(systemName:m.playing ? "pause.fill":"play.fill").font(.system(size:20,weight:.bold)).offset(x:m.playing ? 0:1).foregroundStyle(.black).frame(width:48,height:48).background(tint,in:Circle()).shadow(color:tint.opacity(0.22),radius:12)}.buttonStyle(.plain).help("Wiedergabe / Pause").accessibilityLabel("Wiedergabe / Pause")
            Glyph("forward.fill","Weiter",19){m.next()}
            Glyph(m.loop==2 ? "repeat.1":"repeat","Wiederholen · Aus / Liste / Titel"){m.loop=(m.loop+1)%3}.foregroundStyle(m.loop>0 ? tint:.secondaryWhite)
            TimelineView(.periodic(from:.now,by:0.25)){_ in HStack(spacing:12){
                Text(clock(m.time))
                Rail(value:m.time/max(1,m.duration),color:tint){m.seek($0*m.duration)}
                Text(clock(m.duration))
            }.font(.system(size:12,weight:.medium,design:.monospaced)).foregroundStyle(Color.secondaryWhite).padding(.horizontal,12)}
            HStack(spacing:5){
                Glyph(m.volume==0 ? "speaker.slash.fill":"speaker.wave.2.fill","Stummschalten",14){m.volume=m.volume>0 ? 0:0.55;m.deck.node.volume=Float(m.volume)}
                Rail(value:m.volume,color:.white){m.volume=$0;m.deck.node.volume=Float($0)}.frame(width:92)
            }
        }.padding(.horizontal,22).frame(height:76)
    }
}
extension Color {static let secondaryWhite=Color(0xbbb9c6)}
