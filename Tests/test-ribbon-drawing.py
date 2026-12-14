# In-memory regression checks for RibbonKeys's badge geometry and window lifecycle.
# No application, session, event creation, Accessibility or AppKit is imported.
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess
src = (Path(__file__).resolve().parent.parent / "Sources" / "RibbonKeys.swift").read_text()
def grab(a,b):
    start=src.index(a)
    return src[start:src.index(b,start)]
geometry=grab("struct HintGeometry {","// AppKit is only touched")
renderer=grab("private var hintCanvasPanel:", "// Only accessibility reads happen")
assert "let anchor = hintAnchors[anchorKey]" in src
assert "AXUIElement" not in geometry+renderer
assert renderer.count("NSPanel(contentRect:")==1
assert "orderOut" not in grab("let callback: CGEventTapCallBack", "// MARK: - Main & Menu Bar AppDelegate")
model=r'''import Foundation
import struct CoreGraphics.CGRect
import struct CoreGraphics.CGPoint
import struct CoreGraphics.CGSize
struct Display { let frame: CGRect }
enum NSScreen { static var screens=[Display(frame: CGRect(x:0,y:0,width:1512,height:945)),
                                     Display(frame: CGRect(x:-1920,y:-135,width:1920,height:1080)),
                                     Display(frame: CGRect(x:0,y:945,width:1920,height:1080))] }
enum Mode:Hashable { case borderless,nonactivatingPanel,canJoinAllSpaces,fullScreenAuxiliary }
enum Attribute { case buffered, popUpMenu, clear }
var created=0,orderedIn=0,orderedOut=0,frameChanges=0
final class HintCanvas {
    var items:[(label:String,local:CGRect)]=[]
    var needsDisplay=false
    var frame:CGRect
    init(frame:CGRect){self.frame=frame}
}
final class NSPanel {
    var frame:CGRect
    var level:Attribute = .popUpMenu
    var backgroundColor:Attribute = .clear
    var isOpaque=true,isReleasedWhenClosed=true,hasShadow=true,ignoresMouseEvents=false,isVisible=false
    var collectionBehavior:Set<Mode>=[]
    var contentView:Any?
    init(contentRect:CGRect,styleMask:Set<Mode>,backing:Attribute,defer lazy:Bool) {
        precondition(styleMask.contains(.nonactivatingPanel))
        frame=contentRect;created += 1
    }
    func setFrame(_ frame:CGRect,display:Bool){ self.frame=frame;frameChanges += 1 }
    func orderOut(_ sender:Int?){isVisible=false; orderedOut+=1}
    func orderFrontRegardless(){isVisible=true; orderedIn+=1}
}
var armed=true, buffer=""
var badgeWindows:[NSPanel]=[],currentDrawnBuffer="",currentMenuRect=CGRect.zero
func check(_ c:@autoclosure ()->Bool, _ label:String) {if !c(){print("FAIL:",label);exit(1)}}
func cycle(){RunLoop.current.run(until:Date().addingTimeInterval(0.05))}
'''
tests=r'''
func render(_ labels:[(String,CGRect)],_ prefix:String) {
    buffer=prefix
    let rect=labels.reduce(CGRect.null){$0.union($1.1)}
    drawBadges(labels,forBuffer:prefix,menuRect:rect)
}
let cases=[("tabs",9),("H",43),("P",17),("N",25),("A",18),("MU",6),("R",16),("W",15),("U",4)]
var checked=0
for disp in NSScreen.screens {
    for (prefix,count) in cases {
        let left=disp.frame.minX+22.5
        let top=945-disp.frame.maxY+40.25
        let labels=(0..<count).map { i -> (String,CGRect) in
            let label = i==2 ? "E" : (i==4 ? "O" : String(i))
            let f=CGRect(x:left+CGFloat(i)*27,y:top+CGFloat(i%3)*27,
                         width:label.count>1 ? 22:16,height:16)
            return (label,f)
        }
        clearBadges()
        render(labels,prefix)
        check(badgeWindows.count==1,"exactly one active panel")
        let panel=badgeWindows[0],canvas=panel.contentView as! HintCanvas
        check(panel.isVisible && panel.ignoresMouseEvents && !panel.isOpaque,"visible, clickthrough panel")
        check(canvas.items.count==count,"every button")
        check(panel.frame.width<disp.frame.width && panel.frame.height<=72,"bounded geometry")
        for (i,item) in canvas.items.enumerated() {
            let original=labels[i]
            let visible=item.local.offsetBy(dx:panel.frame.minX,dy:panel.frame.minY)
            let expected=CGRect(x:original.1.minX,y:945-original.1.maxY,width:original.1.width,height:original.1.height)
            check(item.label==original.0 && visible.equalTo(expected),"exact placement at fractional screen coordinates")
            check(hintAnchors[item.label]==expected,"menu anchored to its own label")
            check(panel.frame.contains(visible),"label is on canvas")
            checked+=1
        }
        if prefix=="H" {check(hintAnchors["O"] != hintAnchors["E"],"distinct Format and Clear targets")}
        cycle()
        check(panel.isVisible,"late hide cannot hide a reused panel")
        let changes=frameChanges
        render(labels,prefix)
        check(frameChanges==changes,"duplicate scan did not resize the panel")
    }
}
check(created==1,"single reusable panel for all renders")
let invisible=[("A",CGRect(x:12000,y:0,width:16,height:16)),("B",CGRect.zero)]
check(HintGeometry(invisible,primaryTop:945,screens:NSScreen.screens.map{$0.frame})==nil,"no unseeable hints")
let duplicate=[("R",CGRect(x:14,y:13,width:16,height:16)),("R",CGRect(x:80,y:12,width:16,height:16))]
let g=HintGeometry(duplicate,primaryTop:945,screens:NSScreen.screens.map{$0.frame})!
check(g.items.count==2 && g.anchors["R"]?.minX==14,"preserve duplicate menu labels")
let before=orderedOut
clearBadges()
check(badgeWindows.isEmpty && hintAnchors.isEmpty && orderedOut==before,"no synchronous hide in key handler")
cycle()
check(orderedOut==before+1,"one hide after leaving callback")
armed=false
render(duplicate,"H")
check(badgeWindows.isEmpty,"no stale panel after a dismissal")
print("PASS",checked,"label positions on three displays, primary, left and above. All 27 levels used",created,"panel. Anchors, repeated labels, offscreen filtering, cancellation and stale-hide checks passed.")
'''
code=model+geometry+renderer+tests
assert all(term not in code for term in ['import Cocoa','import AppKit','import ApplicationServices','NSApplication','AXUIElement','tapCreate','postKeyToPid'])
with TemporaryDirectory(prefix='RibbonKeys-render-') as d:
    f=Path(d)/'drawing.swift'
    f.write_text(code)
    subprocess.run(['/usr/bin/swift','-warnings-as-errors',str(f)],check=True)
