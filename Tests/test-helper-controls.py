"""Exercise the actual row widgets without creating a real window or sending events."""
from pathlib import Path
import subprocess, tempfile
root=Path(__file__).resolve().parent
src=(root.parent/'Sources'/'RibbonKeys.swift').read_text()
start=src.index("typealias ShortcutHint =")
end=src.index("private let shortcutList = ShortcutList()",start)
model=src[start:end]
# Substitute only the panel and visual-effect background. Keep the production row
# views, geometry, NSButton hit testing, NSImageView, callbacks and reset logic.
start=model.index("            let window = NSPanel(")
end=model.index("            window.contentView = view",start)
model=model[:start]+'''            let window = TestContainer(frame: frame)
            let view = NSView(frame: NSRect(origin: .zero, size: frame.size))
'''+model[end:]
model=model.replace("NSPanel","TestContainer").replace("NSVisualEffectView?","NSView?")
model=model.replace("private var controls:","fileprivate var controls:")
model=model.replace("private final class ShortcutList {","fileprivate final class ShortcutList {")
assert model.count('NSWorkspace')==model.count('NSWorkspace.shared.urlForApplication(')==1
assert all(w not in model for w in ['NSApplication.shared','NSPanel','CGEvent','AXUIElement','NSRunningApplication','orderFront','NSWindow('])
stub='''import AppKit
final class TestContainer {
    var contentView:NSView?
    var frame:NSRect
    init(frame:NSRect) { self.frame=frame }
    func setFrame(_ rect:NSRect, display:Bool) { frame=rect }
}
'''
tests=r'''
let keys=menuHints.keys.sorted()
private let list=ShortcutList()
var matrix=0, choices=0, hidden=0
var expectedPanel: TestContainer?
var selected: [String]=[]
func show(_ prefix:String, _ generation:Int) {
    let rows=menuHints[prefix]!
    let frame=NSRect(x:4,y:16,width:288,height:CGFloat(rows.count*26+16))
    let panel=list.prepare(frame:frame,count:rows.count,rowHeight:26)
    if let first=expectedPanel { precondition(panel===first) } else { expectedPanel=panel }
    precondition(panel.frame==frame)
    precondition(panel.contentView!.frame.size==frame.size)
    for (i,row) in rows.enumerated(){
        list.configure(i,prefix:prefix,key:row.key,title:row.title) {
            selected.append(String(generation)+"-"+prefix+row.key)
        }
    }
    for (i,r) in list.controls.enumerated(){
        selected.removeAll()
        if i>=rows.count {
            precondition(r.button.isHidden && r.button.selectItem==nil)
            r.button.choose()
            precondition(selected.isEmpty)
            hidden+=1
            continue
        }
        let item=rows[i], f=r.button.frame
        precondition(!r.button.isHidden && f.height==26 && f.width==288)
        precondition(f.minY==frame.height-8-CGFloat(i+1)*26)
        precondition(r.key.stringValue==item.key && r.title.stringValue==item.title)
        precondition(r.key.frame.maxX < r.icon.frame.minX && r.icon.frame.maxX < r.title.frame.minX)
        precondition(r.icon.image===ShortcutSymbols.image(ShortcutSymbols.name(prefix,item.key),appearance:r.icon.effectiveAppearance))
        precondition(r.icon.image!.isValid && r.title.frame.maxX<=f.width)
        for x in [20,50,80,275] {
            let hit=r.button.hitTest(NSPoint(x:CGFloat(x),y:f.midY))
            precondition(hit===r.button,"Unexpected target: \(prefix) \(item.key), x=\(x)")
        }
        r.button.choose()
        precondition(selected==[String(generation)+"-"+prefix+item.key])
        choices+=1
    }
}
for a in keys {
    for b in keys {
        show(a,matrix*2)
        show(b,matrix*2+1)
        matrix+=1
    }
}
precondition(matrix==196 && list.controls.count==12 && choices==2296 && hidden>0)
print("PASS",matrix,"ordered menu transitions,",choices,"row callbacks,",choices*4,"hit tests and",hidden,"inactive rows. Exactly one mock panel, 12 reusable controls.")
'''
with tempfile.TemporaryDirectory(prefix='HintControls-') as tmp:
    f=Path(tmp)/'controls.swift'
    f.write_text(stub+model+tests)
    subprocess.run(['/usr/bin/swift','-warnings-as-errors',str(f)],check=True)
