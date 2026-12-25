import AppKit
let size = NSSize(width:1024,height:1024)
let im = NSImage(size:size, flipped:false) { _ in
    let r = NSRect(x:85,y:85,width:854,height:854)
    let shell = NSBezierPath(roundedRect:r,xRadius:190,yRadius:190)
    NSGraphicsContext.saveGraphicsState()
    shell.addClip()
    NSGradient(starting:NSColor(srgbRed:0.08,green:0.20,blue:0.35,alpha:1), ending:NSColor(srgbRed:0.09,green:0.68,blue:0.72,alpha:1))!.draw(in:r,angle:55)
    NSGraphicsContext.restoreGraphicsState()
    NSColor.white.withAlphaComponent(0.94).setStroke()
    let desktop=NSBezierPath(roundedRect:NSRect(x:205,y:365,width:465,height:340),xRadius:36,yRadius:36); desktop.lineWidth=32; desktop.stroke()
    let base=NSBezierPath(); base.move(to:NSPoint(x:160,y:320)); base.line(to:NSPoint(x:715,y:320)); base.lineWidth=30; base.lineCapStyle = .round; base.stroke()
    let phoneR=NSRect(x:610,y:270,width:205,height:350)
    NSColor(srgbRed:0.07,green:0.26,blue:0.40,alpha:1).setFill(); let phone=NSBezierPath(roundedRect:phoneR,xRadius:40,yRadius:40); phone.fill(); NSColor.white.setStroke(); phone.lineWidth=24; phone.stroke()
    let line=NSBezierPath(); line.move(to:NSPoint(x:675,y:305)); line.line(to:NSPoint(x:750,y:305)); line.lineWidth=12; line.lineCapStyle = .round; line.stroke()
    NSColor(srgbRed:0.55,green:1,blue:0.89,alpha:1).setStroke()
    let wave=NSBezierPath(); wave.move(to:NSPoint(x:665,y:690)); wave.curve(to:NSPoint(x:830,y:610),controlPoint1:NSPoint(x:735,y:705),controlPoint2:NSPoint(x:810,y:670)); wave.lineWidth=22; wave.lineCapStyle = .round; wave.stroke()
    return true
}
let rep=NSBitmapImageRep(data:im.tiffRepresentation!)!
try rep.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:CommandLine.arguments[1]))
