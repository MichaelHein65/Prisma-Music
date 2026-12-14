import AppKit
let image=NSImage(size:NSSize(width:1024,height:1024))
image.lockFocus()
let shape=NSBezierPath(roundedRect:NSRect(x:53,y:53,width:918,height:918),xRadius:211,yRadius:211)
NSGradient(colors:[NSColor(red:0.23,green:0.15,blue:0.33,alpha:1),NSColor(red:0.045,green:0.04,blue:0.09,alpha:1)])!.draw(in:shape,angle:-62)
for i in 0..<6 {
    let h:CGFloat=[190,354,520,316,413,183][i]
    NSGraphicsContext.saveGraphicsState()
    let transform=NSAffineTransform()
    transform.translateX(by:CGFloat(256+102*i),yBy:512);transform.rotate(byDegrees:-17);transform.concat()
    let p=NSBezierPath(roundedRect:NSRect(x:-39,y:-h/2,width:78,height:h),xRadius:39,yRadius:39)
    NSGradient(colors:[NSColor(red:0.49,green:0.28,blue:1,alpha:1),NSColor(red:1,green:0.33,blue:0.64,alpha:1),NSColor(red:1,green:0.8,blue:0.49,alpha:1)])!.draw(in:p,angle:90)
    NSGraphicsContext.restoreGraphicsState()
}
image.unlockFocus()
try NSBitmapImageRep(data:image.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"Tools/Icon.png"))
