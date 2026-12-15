"""Exercise the production Office overlay and click path with inert panels."""
from pathlib import Path
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
source = (root / 'AltKeysLite.swift').read_text()
first = source.index('private func renderOfficePage(')
end = source.index('private extension ShortcutList', first)
production = source[first:end]
stubs = r'''
import CoreGraphics
struct NSScreen {
    let frame = CGRect(x:0,y:0,width:1240,height:820)
    let visibleFrame = CGRect(x:0,y:20,width:1240,height:770)
    static let screens = [NSScreen()]
    static let main = screens.first
}
struct App {var processIdentifier:pid_t = 74}
final class NSWorkspace {
    static let shared = NSWorkspace()
    var frontmostApplication:App? = App()
}
final class Panel {
    var isVisible=false
    func orderFrontRegardless(){isVisible=true}
}
final class HintState {
    var shown=0
    func matches(_ time:Date,_ letters:String)->Bool {time==armedAt && letters==buffer}
    func markVisible(_ time:Date){precondition(time==armedAt);shown+=1}
}
final class Nav {
    let pid:pid_t=74
    let host=OfficeHost.word
    var flow=OfficeFlow()
    var results=[OfficeEffect]()
    func transition(_ next:OfficeEffect){results.append(next)}
}
let hints=HintState()
let nav=Nav()
var officeNavigation:Nav?=nav
var armed=true,armedAt=Date(),buffer="H"
func onKeyboard(_ action:()->Void){action()}
var hintAnchors=[String:CGRect]()
var dimmed=Set<String>()
var hintCanvasPanel:Panel?=Panel()
var badgeWindows=[Panel]()
var currentDrawnBuffer:String?
var currentMenuRect:CGRect?
var lostPanel=false
func drawBadges(_ hits:[(String,CGRect)],forBuffer text:String,menuRect:CGRect,disabled:Set<String>){
    hintAnchors=Dictionary(uniqueKeysWithValues:hits)
    currentDrawnBuffer=text
    hintCanvasPanel?.isVisible = !lostPanel
    dimmed=disabled
}
func clearBadges(){hintAnchors.removeAll();hintCanvasPanel?.isVisible=false}
final class ShortcutList {
    let panel=Panel()
    var bounds=CGRect.zero
    var labels=[String](),titles=[String](),selected=[Int]()
    var actions=[()->Void]()
    func prepare(frame:CGRect,count:Int,rowHeight:CGFloat)->Panel {
        precondition(NSScreen.screens[0].visibleFrame.contains(frame))
        bounds=frame
        labels=[];titles=[];selected=[];actions=[]
        return panel
    }
    func configureOffice(_ i:Int,frame:CGRect,key:String,title:String,item:OfficeItem,host:OfficeHost,
                         layer:OfficeLayer,highlighted:Bool,_ action:@escaping ()->Void) {
        precondition(actions.count==i && !key.isEmpty && item.title==title)
        precondition(CGRect(origin:.zero,size:bounds.size).contains(frame))
        labels.append(key);titles.append(title);actions.append(action)
        if highlighted {selected.append(i)}
    }
}
let officeList=ShortcutList()
'''
checks = r'''
let box=CGRect(x:140,y:125,width:94,height:25)
let button=CGRect(x:340,y:125,width:30,height:28)
let rows=[OfficeItem(title:"Bold",key:"1",rect:button),
          OfficeItem(title:"Font",key:"FF",rect:box),
          OfficeItem(title:"Font Size",key:"FS"),
          OfficeItem(title:"Italic",key:"2",enabled:false,rect:CGRect(x:390,y:125,width:25,height:28)),
          OfficeItem(title:"Font Color",key:"FC",rect:CGRect(x:3000,y:20,width:38,height:24))]
let sample=OfficePage(layer:.buttons("Home"),rows:rows,depth:0)
func render(_ page:OfficePage, _ typed:String="",_ index:Int?=nil){
    buffer="H"+typed
    renderOfficePage(page,host:nav.host,pid:nav.pid,prefix:buffer,stamp:armedAt,typed:typed,selected:index)
}
precondition(nav.flow.accept(.page(sample)) == .render)
render(sample)
precondition(Set(hintAnchors.keys)==["1","FF","2"] && dimmed==["2"])
precondition(officeList.labels==["FS","FC"] && officeList.titles==["Font Size","Font Color"])
precondition(officeList.bounds.maxY < 820 - hintAnchors.values.map{$0.maxY}.max()!)
let stale=officeList.actions[1]
precondition(nav.flow.input("F") == .render)
render(sample,"F")
precondition(officeList.labels==["S","C"] && Set(hintAnchors.keys)==["F"])
stale();precondition(nav.results.isEmpty)
NSWorkspace.shared.frontmostApplication=nil
officeList.actions[0]();precondition(nav.results.isEmpty)
NSWorkspace.shared.frontmostApplication=App()
officeList.actions[0]()
precondition(nav.results == [.send(.choose(2))])
render(sample,"F",4)
precondition(officeList.labels==["F","S","C"] && officeList.selected==[2] && hintAnchors.isEmpty)
lostPanel=true;render(sample)
precondition(officeList.labels==rows.map{$0.key} && hintAnchors.isEmpty)
lostPanel=false
let overlap=(1...9).map{OfficeItem(title:"Choice "+String($0),key:String($0),rect:box)}
render(OfficePage(layer:.buttons("Home"),rows:overlap,depth:0))
precondition(hintAnchors.count==5 && officeList.labels.count==4)
precondition(Set(hintAnchors.keys).isDisjoint(with:officeList.labels))
precondition(Set(hintAnchors.keys).union(officeList.labels)==Set(overlap.map{$0.key}))
render(OfficePage(layer:.menu("Font"),rows:rows,depth:1))
precondition(officeList.labels==rows.map{$0.key} && hintAnchors.isEmpty)
let many=(0..<20).map{OfficeItem(title:"Field "+String($0),key:"Q"+String($0))}
let bottom=OfficeItem(title:"Visible",key:"A",rect:CGRect(x:140,y:764,width:40,height:25))
render(OfficePage(layer:.buttons("Home"),rows:[bottom]+many,depth:0))
precondition(hintAnchors.count==1 && officeList.labels.count==20 && officeList.bounds.width>=160)
precondition(officeList.bounds.minY > 820 - hintAnchors["A"]!.minY)
let opposite=OfficeItem(title:"High",key:"B",rect:CGRect(x:200,y:42,width:40,height:25))
render(OfficePage(layer:.buttons("Home"),rows:[bottom,opposite]+many,depth:0))
precondition(hintAnchors.isEmpty && officeList.labels.count==22 && officeList.bounds.width>=160)
precondition(hints.shown==8 && badgeWindows.count==1)
print("PASS mixed badge and list rendering, partial suffixes, click identity, disabled hints, stale clicks, bottom-edge recovery and missing canvas")
'''
with tempfile.TemporaryDirectory(prefix='AltKeysLite-render-') as directory:
    path=Path(directory)/'main.swift'
    path.write_text((root/'OfficeKeys.swift').read_text()+'\n'+stubs+'\n'+production+'\n'+checks)
    subprocess.run(['/usr/bin/swift','-warnings-as-errors',str(path)],check=True,timeout=65)
