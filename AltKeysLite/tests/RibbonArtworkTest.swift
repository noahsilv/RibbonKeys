// Exercise the same ribbon row artwork used by the combined helper list.
// Render to memory. Do not open Office or copy art from the application.
import Cocoa

@main
struct RibbonArtworkTest {
    static func visible(_ image: NSImage, appearance: NSAppearance) -> Bool {
        let canvas = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 24, pixelsHigh: 24,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        let context = NSGraphicsContext(bitmapImageRep: canvas)!
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        NSGraphicsContext.current = context
        context.cgContext.clear(CGRect(x:0,y:0,width:24,height:24))
        appearance.performAsCurrentDrawingAppearance {
            image.draw(in:NSRect(x:2,y:2,width:20,height:20),from:.zero,operation:.sourceOver,fraction:1)
        }
        for y in 0..<24 {
            for x in 0..<24 where (canvas.colorAt(x:x,y:y)?.alphaComponent ?? 0) > 0.08 { return true }
        }
        return false
    }

    static func main() throws {
        let raw = try Data(contentsOf:URL(fileURLWithPath:"tests/RibbonPositions.json"))
        let samples = try JSONSerialization.jsonObject(with:raw) as! [String:[String:[Any]]]
        var sum=0
        var unavailable=Set<String>()
        for (app,tabs) in samples {
            let host:OfficeHost = app=="slides" ? .slides:.word
            let index=OfficeResources.index(for:host)
            for dark in [false,true] {
                let appearance=NSAppearance(named: dark ? .darkAqua:.aqua)!
                var total=0, native=0
                for (tab,record) in tabs {
                    let layer=OfficeLayer.buttons(tab)
                    for group in (record[0] as! String).split(separator:";") {
                        let pair=group.split(separator:"=",maxSplits:1)
                        for value in pair[1].split(separator:"|") {
                            var text=String(value).replacingOccurrences(of:"\u{2011}",with:"-")
                            if pair[0]=="c" { text=String(text.prefix(while:{$0 != ":"})) }
                            let menu=pair[0]=="m" || pair[0]=="p"
                            let item=OfficeItem(title:text,expandable:menu,image:index.icon(text))
                            let symbol=OfficeResources.symbol(item.caption,layer,menu)
                            precondition(!["menucard","square.dotted"].contains(symbol),"missing symbol "+text)
                            if NSImage(systemSymbolName:symbol,accessibilityDescription:nil)==nil {
                                unavailable.insert(symbol)
                            }
                            let id=OfficeResources.artworkID(host,layer,item)
                            if host == .word && tab=="Layout" && ["Left:","Right:","Before:","After:"].contains(text) {
                                precondition(id.isEmpty && symbol.hasSuffix(".to.line"),"indent or spacing "+text)
                            }
                            if OfficeResources.original(host,id,dark:dark) != nil { native+=1 }
                            let output=OfficeResources.image(host,layer,item,appearance)
                            precondition(output.isValid && visible(output,appearance:appearance),"invisible "+host.name+" "+tab+" "+text)
                            total+=1
                        }
                    }
                }
                precondition(total==(host == .word ? 174:193))
                sum+=total
                print("ART",host.name,dark ? "dark":"light",total,"rows",native,"locally resolved Office icons")
            }
        }
        precondition(sum==734)
        if !unavailable.isEmpty { print("Unavailable system symbols",unavailable.sorted()) }
        print("PASS 734 light and dark renderings for the 367 captured Word and PowerPoint controls")
    }
}
