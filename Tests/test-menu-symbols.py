# Draw the app's actual icon set in memory. No Office interaction or desktop events.
from pathlib import Path
import subprocess, tempfile
root=Path(__file__).resolve().parent
src=(root.parent/'Sources'/'RibbonKeys.swift').read_text()
def grab(a,b):
    first=src.index(a)
    return src[first:src.index(b,first)]
model=('import AppKit\n'+grab("typealias ShortcutHint =", "final class ShortcutHintButton:")
       +grab("private enum ShortcutSymbols {", "// Reuse the menu and its controls."))
assert 'setAccessibilityElement(false)' in src
assert 'row.icon.image = image' in src and 'row.button.selectItem = nil' in src
assert 'row.button.isHidden = index >= count' in src
assert 'let width: CGFloat = 288' in src and 'let row: CGFloat = 26' in src
assert 'title.frame = NSRect(x: 68, y: 4, width: frame.width - 80' in src
assert 'icon = NSImageView(frame: NSRect(x: 40, y: 3, width: 20, height: 20)' in src
assert all(w not in model for w in ['NSApplication.shared','NSPanel(', 'CGEvent','AXUIElement','NSRunningApplication'])
assert model.count('NSWorkspace')==model.count('NSWorkspace.shared.urlForApplication(')==1
swift=r'''
let menus=[["HO","HOU","HS","HU"],["HE","HI","HD","HFI","HFD"],["PM","PO","PR","PB"]]
let warmStart = ProcessInfo.processInfo.systemUptime
ShortcutSymbols.prepare(appearance: NSAppearance(named:.aqua)!)
let warmTime = ProcessInfo.processInfo.systemUptime - warmStart
let cycles = 200
let hotStart = ProcessInfo.processInfo.systemUptime
for _ in 0..<cycles { ShortcutSymbols.prepare(appearance: NSAppearance(named:.aqua)!) }
let hotTime = (ProcessInfo.processInfo.systemUptime - hotStart)/Double(cycles)
print("AppKit icon preparation ms for all 82 rows. Cold",warmTime*1000,"cached",hotTime*1000)
let titleStyle:[NSAttributedString.Key:Any] = [.font:NSFont.systemFont(ofSize:13),.foregroundColor:NSColor.labelColor]
var widest:CGFloat=0
var n=0
var ids=Set<String>()
var missing=[String]()
for (prefix,rows) in menuHints {
    for (key,title) in rows {
        let name=ShortcutSymbols.name(prefix,key)
        let icon=ShortcutSymbols.image(name)
        ids.insert(name)
        n+=1
        precondition(icon===ShortcutSymbols.image(name))
        let fallback=ShortcutSymbols.fallbackImage(name)
        precondition(fallback.isValid && fallback.size.width>0 && fallback.size.height>0)
        precondition(icon.size.width>0 && icon.size.height>0)
        if let symbol=ShortcutSymbols.systemNames[name],NSImage(systemSymbolName:symbol,accessibilityDescription:nil)==nil {
            missing.append(name+" -> "+symbol)
        }
        widest=max(widest,(title as NSString).size(withAttributes:titleStyle).width)
    }
}
print("Rows",n,"unique command images",ids.count,"widest title",widest,"of 208 points; unavailable system symbols",missing)
precondition(n==82 && ids.count==76 && widest<=208)
for (mode,appearance) in [("light",NSAppearance.Name.aqua),("dark",NSAppearance.Name.darkAqua)] {
    NSAppearance(named:appearance)!.performAsCurrentDrawingAppearance {
        let a = NSAppearance(named:appearance)!
        ShortcutSymbols.prepare(appearance:a)
        for id in ids {
            let selected=ShortcutSymbols.image(id,appearance:a)
            precondition(selected.isValid && selected === ShortcutSymbols.image(id))
            let native=ShortcutSymbols.officeImage(id,dark:mode=="dark")
            if let native=native { precondition(selected.tiffRepresentation==native.tiffRepresentation) }
        }
        let office = ids.filter{ ShortcutSymbols.officeImage($0, dark:mode=="dark") != nil }
        let fromOffice=menuHints.reduce(0){ n,kv in n+kv.value.filter{ office.contains(ShortcutSymbols.name(kv.key,$0.key)) }.count }
        print(mode,fromOffice,"of 82 rows use Excel images.",office.count,"command IDs,",ids.count-office.count,"fallbacks. Unavailable",Set(ShortcutSymbols.officeNames.keys).subtracting(office).sorted())
        precondition(Set(ShortcutSymbols.officeNames.keys).isSubset(of:ids))
        let width=924,height=1080
        let bitmap=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:width,pixelsHigh:height,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
        let ctx=NSGraphicsContext(bitmapImageRep:bitmap)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current=ctx
        NSColor.windowBackgroundColor.setFill()
        NSRect(x:0,y:0,width:width,height:height).fill()
        for (column,prefixes) in menus.enumerated() {
            let x=CGFloat(12+column*304)
            var top=CGFloat(height)-8
            for prefix in prefixes {
                let rows=menuHints[prefix]!
                top-=21
                (prefix as NSString).draw(at:NSPoint(x:x+10,y:top+3),withAttributes:[.font:NSFont.boldSystemFont(ofSize:12),.foregroundColor:NSColor.secondaryLabelColor])
                let boxHeight=CGFloat(rows.count*26+16)
                let pan=NSRect(x:x,y:top-boxHeight,width:288,height:boxHeight)
                NSColor.controlBackgroundColor.setFill()
                NSBezierPath(roundedRect:pan,xRadius:10,yRadius:10).fill()
                for (i,row) in rows.enumerated(){
                    let base=top-8-CGFloat(i+1)*26
                    let badge=NSRect(x:x+10,y:base+4,width:21,height:18)
                    NSColor(white:0.18,alpha:1).setFill()
                    NSBezierPath(roundedRect:badge,xRadius:4,yRadius:4).fill()
                    (row.key as NSString).draw(at:NSPoint(x:x+16.5,y:base+5),withAttributes:[.font:NSFont.monospacedSystemFont(ofSize:13,weight:.bold),.foregroundColor:NSColor.white])
                    let name=ShortcutSymbols.name(prefix,row.key)
                    let original=ShortcutSymbols.image(name)
                    let image=original.isTemplate ? (original.withSymbolConfiguration(.init(paletteColors:[ShortcutSymbols.tint(name)])) ?? original) : original
                    let scale=min(1,20/image.size.width,20/image.size.height)
                    let rect=NSRect(x:x+50-(image.size.width*scale)/2,y:base+13-(image.size.height*scale)/2,width:image.size.width*scale,height:image.size.height*scale)
                    image.draw(in:rect,from:.zero,operation:.sourceOver,fraction:1)
                    (row.title as NSString).draw(at:NSPoint(x:x+68,y:base+5),withAttributes:titleStyle)
                }
                top-=boxHeight+4
                precondition(top>0)
            }
        }
        NSGraphicsContext.restoreGraphicsState()
        let url=URL(fileURLWithPath:CommandLine.arguments[1]).appendingPathComponent("symbols-"+mode+".png")
        try! bitmap.representation(using:.png,properties:[:])!.write(to:url)
        print("Drew",mode,"preview")
    }
}

'''
with tempfile.TemporaryDirectory(prefix='HintSymbols-') as tmp:
    f=Path(tmp)/'preview.swift'
    f.write_text(model+swift)
    subprocess.run(['/usr/bin/swift','-warnings-as-errors',str(f),str(root)],check=True)
