import Cocoa

// No application launch, document access, event taps or UI automation.
// Check the actual image returned to a row, including a concrete bitmap.
@main
struct ImageTests {
    static func visible(_ image: NSImage, in appearance: NSAppearance) -> Bool {
        guard image.isValid, image.size.width > 0, image.size.height > 0,
              let bitmap = NSBitmapImageRep(bitmapDataPlanes:nil, pixelsWide:40, pixelsHigh:40,
                    bitsPerSample:8, samplesPerPixel:4, hasAlpha:true, isPlanar:false,
                    colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0),
              let context = NSGraphicsContext(bitmapImageRep:bitmap) else { return false }
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        NSGraphicsContext.current = context
        let bounds = NSRect(x:0,y:0,width:40,height:40)
        NSColor.clear.setFill()
        bounds.fill(using:.copy)
        appearance.performAsCurrentDrawingAppearance {
            image.draw(in:bounds,from:.zero,operation:.sourceOver,fraction:1)
        }
        var painted = 0
        for y in stride(from:0,to:40,by:2) {
            for x in stride(from:0,to:40,by:2) {
                if (bitmap.colorAt(x:x,y:y)?.alphaComponent ?? 0) > 0.06 { painted += 1 }
            }
        }
        return painted >= 4
    }

    static func main() {
        let operations = OfficeKeys.align + OfficeKeys.arrange + OfficeKeys.rotate
        let menus: [(String,[String])] = [
            ("Line and Paragraph Spacing",["1.0","1.15","1.5","2.0","2.5","3.0","Line Spacing Options…"]),
            ("Paragraph Alignment",["Left","Center","Right","Justify"]),
            ("Layout",["Title Slide","Title and Content","Section Header","Two Content","Comparison",
                       "Title Only","Blank","Content with Caption","Picture with Caption"]),
            ("Margins",["Narrow","Normal","Wide","Moderate","Mirrored","Custom Margins…"]),
            ("Orientation",["Portrait","Landscape"]),
            ("Styles",["Heading 1","More choices"]),
            ("Controls",["Bold","Italic","Underline","Font Color","Bullets","Numbering","New Slide",
                         "Shape Fill","Shape Outline","Shape Effects","unknown test item"])
        ]
        for host in OfficeHost.allCases {
            let start = Date()
            let info = OfficeResources.index(for:host)
            print(host.name,"installed image bundle",OfficeResources.bundle(host) != nil,
                  "index ms",Int(-start.timeIntervalSinceNow*1000))
            for dark in [false,true] {
                let appearance = NSAppearance(named:dark ? .darkAqua : .aqua)!
                var originals = 0, tested = 0
                func verify(_ item:OfficeItem, _ menu:String) {
                    let image = OfficeResources.image(host,.menu(menu),item,appearance)
                    precondition(visible(image,in:appearance),"Blank icon for "+host.name+" "+item.title)
                    precondition(image === OfficeResources.image(host,.menu(menu),item,appearance),"image not reused")
                    tested += 1
                }
                for (key,title,id) in operations {
                    if OfficeResources.original(host,id,dark:dark) != nil { originals += 1 }
                    verify(OfficeItem(title:title,key:key,image:id),"Align")
                }
                for (menu,labels) in menus {
                    for label in labels { verify(OfficeItem(title:label,image:info.icon(label)),menu) }
                }
                print("PASS",host.name,dark ? "dark":"light",tested,"icons rendered and reused,",
                      originals,"of",operations.count,"Arrange items with native assets")
            }
        }
    }
}
