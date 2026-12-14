import SwiftUI
import MetalKit
let scenes=["Sonnenwind","Pulsar","Faltung","Helix","Polarlicht","Kometen"]
let source = """
#include <metal_stdlib>
using namespace metal;
struct Point {float4 pos [[position]];float size [[point_size]];float3 color;};
float2 spin(float2 p,float a){return float2(p.x*cos(a)-p.y*sin(a),p.x*sin(a)+p.y*cos(a));}
float hash(float n){return fract(sin(n*37.837f)*42758.51f);}
float3 form(int style,float u,float v,float t,float bass,float freq,float seed){
    float a=6.2831853*u,b=6.2831853*v;
    float3 p;
    if(style==0){
        float r=.61+.12*cos(3*a+t+seed)+.08*sin(5*a-t)+.11*freq;
        float d=b+2*a+.7*sin(4*a+t);
        p=float3((r+.19*cos(d))*cos(a),(r+.19*cos(d))*sin(a),.34*sin(3*a+t)+.22*sin(d));
        p.yz=spin(p.yz,.48+.34*sin(t*.71));p.xy=spin(p.xy,t*.15);
    }else if(style==1){
        float phi=acos(2*v-1);
        float r=.67+.085*sin(6*a+t*2+phi*5)*sin(phi)+.1*cos(9*phi+t)+.16*freq;
        p=r*float3(cos(a)*sin(phi),cos(phi),sin(a)*sin(phi));
        p.xz=spin(p.xz,t*.52);p.xy=spin(p.xy,.55);
    }else if(style==2){
        float r=.47+.23*cos(3*a+t*.35);
        p=float3(r*cos(2*a),r*sin(2*a),.36*sin(3*a+t*.35));
        p+=float3(cos(b)*cos(2*a),cos(b)*sin(2*a),sin(b))*(.145+.11*freq);
        p.yz=spin(p.yz,.7*sin(.73*t));p.xy=spin(p.xy,-t*.31);
    }else if(style==3){
        float d=2*a+t+floor(v*2)*3.14159+.9*fract(v*2);
        p=float3(1.86*(u-.5),(.41+freq*.3)*sin(d),.54*cos(d));
        p.xy=spin(p.xy,.6+.23*sin(t*.36));
    }else if(style==4){
        p=float3((u-.5)*2.1,.38*sin(1.3*a+t+v*1.6)+.13*cos(3*a-t+b*.3)+.50*(v-.5)+.22*freq,.65*cos(b*.5));
        p.xy=spin(p.xy,.19*sin(t*.56));
    }else{
        float d=t*.62+a*1.7+floor(v*7)*.8976;
        float r=.05+.85*u+.05*sin(5*d+t)+freq*.12;
        p=float3(r*cos(d),r*sin(d),.3*sin(3*d+t)+.37*fract(v*7));
        p.yz=spin(p.yz,.64+.28*sin(.5*t));
    }
    return p*(.93+.18*bass);
}
vertex Point cloud(uint id [[vertex_id]],constant float* f [[buffer(0)]]) {
    float u=float(id%512)/512.,v=float(id/512)/96.;
    float t=f[0],ratio=f[1],bass=f[2],seed=f[3];
    float q=(.5-.5*cos(u*6.28318))*31;
    float freq=mix(f[16+int(q)],f[16+min(31,int(q)+1)],fract(q));
    int scene=int(f[4]);
    float3 p=form(scene,u,v,t,bass,freq,seed);
    if(f[5]>0)p=mix(p,form((scene+1)%6,u,v,t,bass,freq,seed),f[5]);
    float z=1./(1.-p.z*.27);
    float2 xy=p.xy*z*float2(min(1.f,1.f/ratio),min(1.f,ratio));
    Point o;
    float intensity=.12+.48*pow(.5+.5*cos(v*31.416+t+3*u),4.f)+.17*freq;
    float3 c=mix(float3(f[8],f[9],f[10]),float3(f[11],f[12],f[13]),.5+.5*sin(u*6.28+t*.47+v*2.7));
    if(id%23==0){
        xy+=float2(hash(float(id))-.5,hash(float(id)+.3)-.5)*(.34+.36*bass);
        intensity*=1.6;
    }
    o.pos=float4(xy,0,1);o.size=clamp(f[6]*z*(1.1+freq*.72+hash(float(id))*.6),1.f,6.f);
    o.color=c*intensity*z*z;return o;
}
fragment float4 ink(Point p [[stage_in]],float2 uv [[point_coord]]){
    float r=length(uv-.5);
    return float4(p.color*(1.-smoothstep(.04,.5,r)),1);
}
"""
final class Painter:NSObject,MTKViewDelegate {
    static let device=MTLCreateSystemDefaultDevice()
    static let pipeline:MTLRenderPipelineState? = {
        guard let gpu=device else{return nil}
        do {
            let lib=try gpu.makeLibrary(source:source,options:nil)
            let d=MTLRenderPipelineDescriptor()
            d.vertexFunction=lib.makeFunction(name:"cloud");d.fragmentFunction=lib.makeFunction(name:"ink")
            let a=d.colorAttachments[0]!
            a.pixelFormat = .bgra8Unorm;a.isBlendingEnabled=true
            a.sourceRGBBlendFactor = .one;a.destinationRGBBlendFactor = .one
            return try gpu.makeRenderPipelineState(descriptor:d)
        }catch{NSLog("Metal: %@",error.localizedDescription);return nil}
    }()
    let queue=device?.makeCommandQueue()
    var uniforms=[Float](repeating:0,count:48)
    var meter:Meter?,mode = -1,offset=0,active=false
    var prev=CACurrentMediaTime(),time=0.0
    let profiling=CommandLine.arguments.contains("--frame-test")
    var samples=[Double]()
    func sample(_ stamp:Double) {
        guard stamp>0,samples.count<181 else{return}
        samples.append(stamp)
        if samples.count==181 {
            let stats="180 frames: "+String(180.0/(stamp-samples[0]))+" FPS"
            try? stats.write(to:folder.appendingPathComponent("Frames.txt"),atomically:true,encoding:.utf8)
        }
    }
    func mtkView(_ view:MTKView,drawableSizeWillChange size:CGSize){}
    func draw(in view:MTKView){
        guard let pipeline=Self.pipeline,let desc=view.currentRenderPassDescriptor,let drawable=view.currentDrawable,let cmd=queue?.makeCommandBuffer(),let encoder=cmd.makeRenderCommandEncoder(descriptor:desc) else{return}
        let now=CACurrentMediaTime();time+=min(0.06,now-prev)*(active ? 1:0.22);prev=now
        let bands=meter?.read() ?? []
        for i in bands.indices {uniforms[16+i]+=0.22*((active ? Float(bands[i]):0)-uniforms[16+i])}
        let phase=time/14
        uniforms[0]=Float(time)+uniforms[3]
        uniforms[1]=Float(view.drawableSize.width/max(1,view.drawableSize.height))
        uniforms[2]=uniforms[16...23].reduce(0,+)/8
        uniforms[4]=Float(mode<0 ? (Int(phase)+offset)%6:mode)
        let v=max(0,(phase-floor(phase)-0.84)/0.16)
        uniforms[5]=mode<0 ? Float(v*v*(3-2*v)):0
        uniforms[6]=Float(min(3,max(1.25,min(view.drawableSize.height,view.drawableSize.width)/395)))
        encoder.setRenderPipelineState(pipeline)
        encoder.setVertexBytes(&uniforms,length:uniforms.count*4,index:0)
        encoder.drawPrimitives(type:.point,vertexStart:0,vertexCount:512*96)
        encoder.endEncoding()
        if profiling && samples.count<181 {
            drawable.addPresentedHandler { [weak self] d in
                let t=d.presentedTime
                DispatchQueue.main.async{self?.sample(t)}
            }
        }
        cmd.present(drawable);cmd.commit()
    }
}
struct Light: NSViewRepresentable {
    let m:Model,theme:Theme,s:Song
    @Environment(\.accessibilityReduceMotion) var reduce
    func makeCoordinator()->Painter {Painter()}
    func makeNSView(context:Context)->MTKView{
        let v=MTKView(frame:.zero,device:Painter.device)
        v.delegate=context.coordinator;v.clearColor=MTLClearColorMake(0.032,0.033,0.047,1)
        return v
    }
    func updateNSView(_ v:MTKView,context:Context){
        let p=context.coordinator
        p.active=m.playing;p.mode=m.mode;p.offset=theme.shape;p.meter=m.deck.meter
        p.uniforms[3]=Float(seed(s.path)%100)*0.065
        for (i,color) in [theme.light,theme.deep].enumerated(){
            let c=NSColor(color).usingColorSpace(.sRGB) ?? .white
            p.uniforms.replaceSubrange((8+i*3)..<(11+i*3),with:[Float(c.redComponent),Float(c.greenComponent),Float(c.blueComponent)])
        }
        v.preferredFramesPerSecond=reduce ? 1:60
    }
}
