import SwiftUI
import QuartzCore
struct Sleeve {
    let name:String, song:Song
}
final class Tile:CALayer {
    let label=CATextLayer(),shade=CAGradientLayer(),edge=CALayer(),dimmer=CALayer()
    var slot = -1
    override init(){
        super.init()
        masksToBounds=true;contentsGravity = .resizeAspectFill
        shade.colors=[NSColor.clear.cgColor,NSColor.black.withAlphaComponent(0.87).cgColor]
        shade.locations=[0.42,1];shade.startPoint=CGPoint(x:0.5,y:1);shade.endPoint=CGPoint(x:0.5,y:0)
        addSublayer(shade)
        label.contentsScale=2;label.alignmentMode = .center;label.truncationMode = .end
        label.foregroundColor=NSColor.white.cgColor
        addSublayer(label); addSublayer(edge);addSublayer(dimmer);dimmer.backgroundColor=NSColor(calibratedWhite:0.05,alpha:1).cgColor
    }
    override init(layer:Any){super.init(layer:layer)}
    required init?(coder:NSCoder){fatalError()}
    func configure(_ entry:Sleeve,_ idx:Int,_ portrait:Bool){
        slot=idx;contents=nil
        let hue=Double(seed(entry.name)%360)/360
        backgroundColor=NSColor(calibratedHue:hue,saturation:0.54,brightness:0.46,alpha:1).cgColor
        label.string=entry.name
        shade.isHidden=false;label.isHidden=false
        Images.shared.request(entry.song,portrait:portrait){[weak self] image in
            guard let self,slot==idx else{return}
            CATransaction.begin();CATransaction.setDisableActions(true)
            self.contents=image?.cgImage(forProposedRect:nil,context:nil,hints:nil)
            self.shade.isHidden = !portrait && image != nil
            self.label.isHidden = !portrait && image != nil
            CATransaction.commit()
        }
    }
}
final class FlowView:NSView {
    var items=[Sleeve](),portrait=false,accent=NSColor.white,selected=0
    var choose:((Int)->Void)?,activate:(()->Void)?
    var pos=0.0,target=0.0
    var tiles=[Int:Tile]()
    var timer:CADisplayLink?,settle:DispatchWorkItem?
    var start=0.0,origin=0.0,last=0.0,speed=0.0,stamp=0.0
    var step:Double {max(50,bounds.height*(portrait ? 0.62:0.68))}
    override var acceptsFirstResponder:Bool {true}
    override func acceptsFirstMouse(for event:NSEvent?)->Bool {true}
    override init(frame:NSRect){super.init(frame:frame);wantsLayer=true;layer?.masksToBounds=true}
    required init?(coder:NSCoder){fatalError()}
    override func layout(){super.layout();paint()}
    func index(_ i:Int)->Int {(i%items.count+items.count)%items.count}
    func paint(){
        guard !items.isEmpty,bounds.width>0,bounds.height>0 else{return}
        CATransaction.begin();CATransaction.setDisableActions(true);defer{CATransaction.commit()}
        let h=bounds.height-12,w=h*(portrait ? 0.84:1)
        let side=min(7,Int(bounds.width/(2*step))+2)
        let nearest=Int(pos.rounded())
        var seen=Set<Int>()
        for d in 0...side {
            for j in (d==0 ? [0]:[d,-d]){
                let i=index(nearest+j)
                if !seen.insert(i).inserted {continue}
                let tile:Tile
                if let old=tiles[i]{tile=old}
                else {tile=Tile();tiles[i]=tile;layer?.addSublayer(tile);tile.configure(items[i],i,portrait)}
                let x=Double(nearest+j)-pos,dist=abs(x),a=min(1,dist)
                let scale=1-0.18*a-0.075*min(3,max(0,dist-1))
                let sign=x<0 ? -1.0:1.0
                let center=bounds.midX+sign*(min(1,dist)*w*0.91+max(0,dist-1)*w*0.56)
                tile.bounds=CGRect(x:0,y:0,width:w,height:h)
                tile.position=CGPoint(x:center,y:bounds.midY)
                tile.zPosition=CGFloat(10-dist)
                var t=CATransform3DIdentity;t.m34 = -1/820
                t=CATransform3DRotate(t,-sign*a*0.54,0,1,0)
                tile.transform=CATransform3DScale(t,scale,scale,1)
                tile.cornerRadius=portrait ? 16:7
                tile.dimmer.frame=tile.bounds;tile.dimmer.opacity=Float(min(0.8,dist*0.23))
                tile.borderColor=accent.withAlphaComponent(1-a).cgColor;tile.borderWidth=2
                tile.shade.frame=tile.bounds
                tile.label.frame=CGRect(x:8,y:12,width:w-16,height:29)
                tile.label.font=NSFont.systemFont(ofSize:18,weight:.bold);tile.label.fontSize=min(19,w/10)
                tile.edge.frame=CGRect(x:3,y:0,width:2,height:h)
                tile.edge.backgroundColor=NSColor.white.withAlphaComponent(portrait ? 0:0.16).cgColor
            }
        }
        for i in tiles.keys.filter({!seen.contains($0)}){tiles.removeValue(forKey:i)?.removeFromSuperlayer()}
    }
    func glide(_ to:Double){
        target=to
        guard timer==nil else{return}
        let link=displayLink(target:self,selector:#selector(stepFrame(_:)))
        timer=link;link.add(to:.main,forMode:.common)
    }
    @objc func stepFrame(_ link:CADisplayLink){
        let dt=min(0.05,max(0.006,link.targetTimestamp-link.timestamp))
        pos+=(target-pos)*(1-exp(-21*dt))
        if abs(target-pos)<0.002 {pos=target;link.invalidate();timer=nil}
        paint()
    }
    override func viewWillMove(toWindow newWindow:NSWindow?){
        if newWindow==nil {timer?.invalidate();timer=nil;settle?.cancel()}
        super.viewWillMove(toWindow:newWindow)
    }
    func snap(_ to:Double){
        settle?.cancel();let dest=to.rounded()
        glide(dest);selected=index(Int(dest));choose?(selected)
    }
    func sync(_ idx:Int){
        guard idx != selected else{return}
        selected=idx;settle?.cancel()
        let delta=Double(idx-index(Int(pos.rounded()))),count=Double(items.count)
        let next=pos.rounded()+delta-(delta/count).rounded()*count
        if abs(next-pos)>5 {pos=next;target=next;paint()}else{glide(next)}
    }
    override func scrollWheel(with e:NSEvent){
        guard items.count>1 else{return}
        let v=abs(e.scrollingDeltaX)>abs(e.scrollingDeltaY) ? e.scrollingDeltaX:e.scrollingDeltaY
        if e.hasPreciseScrollingDeltas {
            if e.phase == .began {target=pos}
            glide(target-v/step)
            settle?.cancel()
            let work=DispatchWorkItem{[weak self] in if let self {self.snap(self.target)}}
            settle=work;DispatchQueue.main.asyncAfter(deadline:.now()+0.115,execute:work)
        }else if v != 0 {snap(target.rounded()+(v>0 ? -1:1))}
    }
    override func mouseDown(with e:NSEvent){
        window?.makeFirstResponder(self);timer?.invalidate();timer=nil;settle?.cancel()
        origin=pos;start=e.locationInWindow.x;last=start;stamp=e.timestamp;speed=0
    }
    override func mouseDragged(with e:NSEvent){
        let x=e.locationInWindow.x
        speed=0.6*speed+0.4*(last-x)/max(0.005,e.timestamp-stamp)/step
        last=x;stamp=e.timestamp
        if items.count>1 {pos=origin+(start-x)/step;paint()}
    }
    override func mouseUp(with e:NSEvent){
        let point=convert(e.locationInWindow,from:nil)
        if abs(start-e.locationInWindow.x)>4 && items.count>1 {
            snap(pos+(e.timestamp-stamp<0.08 ? min(2,max(-2,speed*0.075)):0))
        }else if let i=tiles.sorted(by:{$0.value.zPosition>$1.value.zPosition}).first(where:{$0.value.frame.contains(point)})?.key {
            if i==selected {snap(pos);activate?()} else {sync(i);choose?(i)}
        }else{snap(pos)}
    }
    override func keyDown(with e:NSEvent){
        if e.keyCode==123 || e.keyCode==124 {snap(target+(e.keyCode==123 ? -1:1))}
        else if e.keyCode==36 {activate?()}else{super.keyDown(with:e)}
    }
}
struct Flow:NSViewRepresentable {
    let items:[Sleeve],portrait:Bool,selected:Int,tint:Color,choose:(Int)->Void,activate:()->Void
    func makeNSView(context:Context)->FlowView{
        let v=FlowView();v.items=items;v.portrait=portrait;v.selected=selected;v.pos=Double(selected);v.target=v.pos
        v.accent=NSColor(tint);return v
    }
    func updateNSView(_ v:FlowView,context:Context){
        v.choose=choose;v.activate=activate
        v.sync(selected)
        if v.accent != NSColor(tint){v.accent=NSColor(tint);v.paint()}
    }
}
