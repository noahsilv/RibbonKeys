# Run with /usr/bin/python3 test-ribbon-shortcuts.py on the Mac.
# This substitutes in-memory data for every native keyboard and UI call.
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess, sys, re
out=Path(__file__).resolve().parent
base = r'''import Foundation
import struct CoreGraphics.CGRect
// Data-only doubles. No UI framework, no session access, no input generation.
struct FakeFront { let bundleIdentifier:String?; let processIdentifier:pid_t = 42 }
struct NSWorkspace { static var shared = NSWorkspace(); var frontmostApplication:FakeFront? = FakeFront(bundleIdentifier:"com.microsoft.Excel") }
typealias CGKeyCode = UInt16
enum Flag:Hashable { case maskAlternate, maskCommand, maskControl, maskShift }
enum Field {case keyboardEventKeycode,keyboardEventAutorepeat}
var simulateRepeat=false
enum Kind {case keyDown,flagsChanged,tapDisabledByTimeout,tapDisabledByUserInput}
final class InputData {
    let flags:Set<Flag>
    let code:Int64
    init(_ code:Int64, _ flags:Set<Flag>=[]){ self.flags=flags; self.code=code }
    func getIntegerValueField(_ f:Field)->Int64 { f == .keyboardEventAutorepeat ? (simulateRepeat ? 1 : 0) : code }
    func keyboardGetUnicodeString(maxStringLength:Int,actualStringLength:inout Int,unicodeString:inout [UniChar]){actualStringLength=0}
}
typealias CGEventTapCallBack = (Int,Kind,InputData,Int)->Unmanaged<InputData>?
enum CGEvent { static func tapEnable(tap:Int,enable:Bool) { reenabled = enable } }
var reenabled=false
var tap:Int?=1
struct AXUIElement { let name:String }
let kAXWindowsAttribute="window", kAXFocusedUIElementAttribute="focus", kAXDescriptionAttribute="description"
func AXUIElementCreateApplication(_ pid:pid_t)->AXUIElement { AXUIElement(name:"mock") }
let kAXMenuBarAttribute="bar"
let kAXParentAttribute="parent", kAXFocusedAttribute="focused", kCFBooleanTrue=true
var focusName:String?=nil
func attr(_ app:AXUIElement,_ a:String)->Any? {
    if FakeOffice.enabled {return FakeOffice.attr(app.name,a)}
    if a==kAXWindowsAttribute {return windows}
    if a==kAXValueAttribute && app.name.hasPrefix("tab/") { return app.name == "tab/"+tabName ? 1 : 0 }
    if a==kAXDescriptionAttribute && app.name.hasSuffix(":") {return app.name}
    if a==kAXHelpAttribute && ["View Gridlines","Print Gridlines","View Headings","Print Headings"].contains(app.name) {return app.name}
    if a==kAXEnabledAttribute { return disabled != app.name }
    if a==kAXMenuBarAttribute {return AXUIElement(name:"menuBar")}
    if a==kAXParentAttribute && app.name=="nestedCell" {return AXUIElement(name:"grid")}
    if a==kAXFocusedUIElementAttribute, let name=focusName {return AXUIElement(name:name)}
    return nil
}
func CFGetTypeID(_ value:Any)->Int {value is AXUIElement ? 1 : 0}
func AXUIElementGetTypeID()->Int {1}
func AXUIElementSetAttributeValue(_ el:AXUIElement,_ a:String,_ v:Bool){calls.append("focus "+el.name)}

typealias CFString=String
enum AXResult {case success,actionUnsupported,notImplemented,cannotComplete,invalidUIElement}
typealias AXError=AXResult
func CFEqual(_ a:AXUIElement,_ b:AXUIElement)->Bool{a.name==b.name}
func keyboardTarget()->FakeFront?{NSWorkspace.shared.frontmostApplication}
func onKeyboard(_ work:@escaping ()->Void){work()}
func ownEvent(_ event:InputData)->Bool{false}
func requestRecheck(){reenabled=true}
@discardableResult func setOfficeAttribute(_ item:AXUIElement,_ name:CFString,_ value:Bool) -> AXError {
    guard canAct(42) else{return .cannotComplete}
    AXUIElementSetAttributeValue(item,name,value)
    return .success
}

let kAXEnabledAttribute="enabled", kAXPressAction="press", kAXCancelAction="cancel"
let kAXHelpAttribute="help",kAXValueAttribute="value"
var tabName="Home", disabled="", editingOpen=false, submenuOpen="", lastHints=[String](), lastTabRequests=[String](), skipActions=false
var clearTarget="All"
var pageControls = ["Themes","Colors","Fonts","Margins","Orientation","Size","Print Area","Breaks","Background","Print Titles","Page Setup","Width:","Height:","View Gridlines","Print Gridlines","View Headings","Print Headings"]
var controlNames = ["Home":["formatButton","Editing","painter","Font Size:"],"Page Layout":pageControls,"Insert":["Pictures"],"Formulas":["Trace Precedents","AutoSum"],"Data":["Refresh All","Data Validation","Text to Columns"],"Review":["Translate","Protect Sheet"],"View":["Freeze Panes","Normal","Switch Windows"],"Automate":["View Scripts","New Script"],"Draw":["Eraser"]]
var attached=false
var layout="embedded"
func role(_ e:AXUIElement)->String {
   if FakeOffice.enabled {return FakeOffice.role(e.name)}
   if ["Clear All","Clear Formats","Clear Contents","Portrait","Landscape"].contains(e.name){return "AXMenuItem"}
   if e.name.hasPrefix("tab/"){return e.name=="tab/Insert" ? "AXRadioButton":"AXTabButton"}
   if e.name=="painter" || e.name.hasSuffix("Gridlines") || e.name.hasSuffix("Headings") {return "AXCheckBox"}
   if ["EditSub","clearList","fillList","findList","dataList","attachedMenu"].contains(e.name) {return "AXMenu"}
   if ["Editing","Clear","AutoSum","Sort & Filter","Margins","Orientation","Print Area","Breaks","Fill","Find & Select","Borders"].contains(e.name) {return "AXMenuButton"}
   if e.name=="editorGroup" {return "AXPopover"}
   if e.name.hasSuffix(":"){return "AXComboBox"}
   return ["formatMenu":"AXMenu","columnMenu":"AXMenu","nestedCell":"AXGroup","grid":"AXLayoutArea","editor":"AXTextArea","cell":"AXCell","workbook":"AXWindow","group":"AXTabGroup","formatButton":"AXMenuButton","childMenu":"AXMenu","Home":"AXTabButton","Insert":"AXRadioButton","AutoFit Column Width":"AXMenuItem","Row Height…":"AXMenuItem"][e.name] ?? "AXWindow"
}
func title(_ e:AXUIElement)->String {
    if FakeOffice.enabled {return FakeOffice.title(e.name)}
    if e.name=="ClearRoot"{return "Clear"}
    if e.name=="FillRoot"{return "Fill"}
    if e.name=="formatButton" || e.name=="painter" { return "Format" }
    if e.name.hasPrefix("tab/"){return String(e.name.dropFirst(4))}
    if e.name.hasSuffix("Gridlines") || e.name.hasSuffix("Headings") {return String(e.name.split(separator:" ")[0])}
    if e.name.hasSuffix(":"){return ""}
    return e.name
}
func subrole(_ e:AXUIElement)->String {e.name=="workbook" ? "AXStandardWindow" : "AXUnknown"}
func children(_ e:AXUIElement)->[AXUIElement]{
    if FakeOffice.enabled {return FakeOffice.children(e.name)}
    let names:[String]
    switch e.name{
    case "menuBar": names=["File","Edit","Format","Data"]
    case "Edit": names=["EditSub"]
    case "EditSub": names=["Find","ClearRoot","FillRoot","Select All"]
    case "ClearRoot": names=["clearList"]
    case "clearList": names=["All Filters",clearTarget,"Formats","Contents","Clear Comments and Notes","Hyperlinks"]
    case "FillRoot": names=["fillList"]
    case "fillList": names=["Down","Right","Up","Left","Series…","Flash Fill","Across Worksheets…","Justify"]
    case "Find": names=["findList"]
    case "findList": names=["Find…","Replace…","Go To…"]
    case "Data": names=["dataList"]
    case "dataList": names=["Sort…","AutoFilter","Clear Filters"]
    case "Editing": names=editingOpen ? ["editorGroup"]:[]
    case "editorGroup": names=["AutoSum","Fill","Clear","Sort & Filter","Find & Select"]
    case "Clear","AutoSum","Orientation","Margins","Sort & Filter","Find & Select","Breaks","Print Area":
        names=submenuOpen==e.name ? ["attachedMenu"] : []
    case "attachedMenu": names=submenuOpen=="Orientation" ? ["Portrait","Landscape"] : ["Clear All","Clear Formats","Clear Contents"]
    case "Format": names=["formatMenu"]
    case "formatMenu": names=["Cells…","Row","Column","Sheet"]
    case "Column": names=["columnMenu"]
    case "columnMenu": names=["Width...","AutoFit Selection","Hide","Unhide","Standard Width..."]
    case "workbook": names=["group","grid","editor"]
    case "group": names=Array(tabKeyTips.keys.sorted()).map{"tab/"+$0} + (controlNames[tabName] ?? [])
    case "formatButton": names=attached ? ["childMenu"] : []
    case "childMenu": names=["AutoFit Column Width","Row Height…"]
    default: names=[]
    }
    return names.map{AXUIElement(name:$0)}
}
func frameOf(_ e:AXUIElement)->CGRect? {
    if FakeOffice.enabled && FakeOffice.unframed.contains(FakeOffice.title(e.name)) {return nil}
    return CGRect(x:200,y:100,width:90,height:28)
}
@discardableResult func AXUIElementPerformAction(_ item:AXUIElement,_ action:String)->AXResult {
    if FakeOffice.enabled {return FakeOffice.perform(item.name,action)}
    calls.append(action+" "+item.name)
    if action=="cancel" {attached=false;return .success}
    if item.name=="Editing" { editingOpen=true;return .success }
    if item.name=="AutoFit Selection" || item.name=="All" { return .success }
    if action=="AXShowMenu" && layout != "timeout" {submenuOpen=item.name;return .success}
    if layout=="timeout" {return .cannotComplete}
    if layout=="floating" {windows=[AXUIElement(name:"Format")]}
    if layout=="embedded" {attached=true}
    return .success
}
func activeStandardWindow(_ app:AXUIElement,_ wins:[AXUIElement])->AXUIElement?{AXUIElement(name:"workbook")}
func isPopupMenuWindow(_ w:AXUIElement)->Bool { w.name=="Format" }
func hasExcelKeyTips(_ wins:[AXUIElement])->Bool { false }
func hasShowPopover(_ e:AXUIElement)->Bool{false}
var editingWorkbook=false
func hasBlockingEditor(_ e:AXUIElement)->Bool{editingWorkbook}
func closeShowPopovers(pid:pid_t){}

func openShowPopover(pid:pid_t){}
func openMacrosPopover(pid:pid_t){}
func openFocusCellMenu(pid:pid_t){}
func focusFirstGalleryItemIfNeeded(_ w:AXUIElement,menuName:String){}
func validSwitchWindowsKeys(pid:pid_t)->[String]{[]}
func switchExcelWindowByKey(pid:pid_t,key:String){}
func focusRibbonControl(pid:pid_t,descPrefix:String){}
struct MockWindow {let isVisible:Bool}
var badgeWindows:[MockWindow]=[],currentDrawnBuffer="",paintHints=false
func clearBadges(){ lastHints=[];badgeWindows=[];currentDrawnBuffer="" }
func showMenuHints(pid:pid_t,prefix:String,started:Date) {
    if armed && buffer==prefix && armedAt==started && NSWorkspace.shared.frontmostApplication?.processIdentifier==pid {
        lastHints=menuHints[prefix]?.map{$0.key} ?? []
        if paintHints {badgeWindows=[MockWindow(isVisible:true)];currentDrawnBuffer=prefix;hints.markVisible(started)}
        calls.append("show "+prefix)
    }
}
func refreshBadges(pid:pid_t,currentBuffer:String,after:Double){lastTabRequests.append(currentBuffer)}
func collectSwitchWindowsBadges(pid:pid_t)->[(String,CGRect)]{[]}
func setStatus(_ s:String){status=s}
final class Button { var title="" }
final class StatusItem { var button:Button? }
var statusItem:StatusItem?
struct SyncQueue {func async(_ body:()->Void) { if !skipActions {body()} } }
let actionQueue=SyncQueue()
var windows=[AXUIElement]()
var calls=[String](), status="", popupOpens=true, pressWorks=true
func selectRibbonTab(pid:pid_t,name:String){tabName=name;calls.append("tab "+name)}
func pressAXNamedItem(pid:pid_t,name:String)->Bool{
    calls.append("press "+name)
    if pressWorks { windows=[] }
    return pressWorks
}
func postKeyToPid(_ key:CGKeyCode,pid:pid_t){calls.append("dismiss \(key)");windows=[]}

func send(_ key:CGKeyCode,_ flags:Set<Flag>){fatalError("unexpected .keys action")}
enum Action {
    case pressAX(String),menu([String]),keys([(CGKeyCode,Set<Flag>)]),focusRibbon(String),custom((pid_t)->Void)
}

'''
tests = r'''
func check(_ test: @autoclosure ()->Bool, _ label:String) {
    if !test() { print("FAIL",label, "status",status,"armed",armed,"buffer",buffer,"calls",calls); exit(1) }
}
func feed(_ type:Kind,_ code:Int64,_ flags:Set<Flag>=[]) -> Bool {
    callback(0,type,InputData(code,flags),0) == nil
}
func optionTap() {
    check(!feed(.flagsChanged,58,[.maskAlternate]),"option down passes through")
    check(!feed(.flagsChanged,58),"option up passes through")
    check(armed && buffer.isEmpty && status=="⌥…","Option-release arms the sequence")
}

func pump(){RunLoop.current.run(until: Date().addingTimeInterval(0.24))}
func prefix(held:Bool=false){
    windows=[];calls=[];attached=false;layout="embedded"
    if held {
        check(!feed(.flagsChanged,58,[.maskAlternate]),"option down")
        check(feed(.keyDown,4,[.maskAlternate]),"held H consumed")
        check(!feed(.flagsChanged,58),"option release")
    } else {
        optionTap()
        check(feed(.keyDown,4),"H consumed")
    }
    check(armed && buffer=="H","H prefix")
    check(feed(.keyDown,31) && armed && buffer=="HO","O consumed")
}
func exercise(_ label:String,delay:Double,click:Bool=false,held:Bool=false){
    prefix(held:held)
    if delay>0 {
        RunLoop.current.run(until:Date().addingTimeInterval(delay))
        check(calls==["tab Home","show HO"] && armed && buffer=="HO","hints preserve focus without native menu")
    }
    if click { check(chooseMenuItem("I",pid:42),"hint selection routes to I") }
    else { check(feed(.keyDown,34),"I consumed") }
    check(!armed && buffer.isEmpty,"completion disarms")
    check(!feed(.keyDown,34),"next unarmed I passes through")
    pump()
    print(label, calls)
    check(!calls.contains("press formatButton"),"no native ribbon opened")
    check(calls.filter{$0=="press AutoFit Selection"}.count==1,"one AutoFit")
    check(calls.last=="press AutoFit Selection" && !calls.contains(where:{$0.hasPrefix("focus ")}),"no focus action before or after AutoFit")
}
check(Set(collectRibbonBadges(pid:42,mode:"tabs").map{$0.0})==Set(tabKeyTips.values),"shows all tab + radio hints")
check(!armed,"starts idle")
check(!feed(.keyDown,53),"the simulated Excel callback must pass idle Escape through")
check(calls.isEmpty && !armed,"idle Escape does not change grid focus")
print("PASS idle Escape passes through the simulated Excel callback")
exercise("fast HOI",delay:0)
exercise("paused HOI",delay:0.3)
exercise("held Option-H, then O and I",delay:0.25,held:true)
exercise("button dispatch",delay:0.25,click:true)
exercise("six-second pause",delay:6)
prefix();attached=true;check(feed(.keyDown,34) && calls == ["tab Home","cancel childMenu","press AutoFit Selection"], "preexisting attached menu dismissed once")
prefix();windows=[AXUIElement(name:"Format")];check(feed(.keyDown,34) && calls == ["tab Home","dismiss 53","press AutoFit Selection"], "preexisting floating menu dismissed once")
prefix();disarm(dismissKeyTips:false);pump();check(calls == ["tab Home"], "no delayed overlay or action after cancel")
prefix();armedAt=Date(timeIntervalSinceNow:-21);check(!feed(.keyDown,34) && !armed && calls==["tab Home"],"expired HO never auto-fits")
prefix();NSWorkspace.shared.frontmostApplication=FakeFront(bundleIdentifier:"com.apple.finder")
check(!feed(.keyDown,34) && !armed && calls==["tab Home"],"app change prevents AutoFit")
NSWorkspace.shared.frontmostApplication=FakeFront(bundleIdentifier:"com.microsoft.Excel")
prefix();check(feed(.keyDown,37),"L consumed");check(calls.contains("press Lock Cell") && !calls.contains("press AutoFit Selection"),"L is distinct");print("L routes to Lock Cell only")
prefix();check(feed(.keyDown,53),"Escape consumed");pump();check(calls==["tab Home"] && armed && buffer=="H","Escape goes back to Home")
check(feed(.keyDown,53) && armed && buffer=="","Escape goes back to root")
check(feed(.keyDown,53) && !armed,"Escape closes hints")
prefix();_ = feed(.flagsChanged,58,[.maskAlternate]);_ = feed(.flagsChanged,58);pump()
check(!armed && calls==["tab Home"],"second Option cancels with no delayed action")
for name in ["nestedCell","grid","cell","editor"] {
    focusName=name;calls=[];enqueueOffice(42) {restoreGridFocus(pid:42)};check(calls.isEmpty, "leave existing grid/editor focus alone")
}
focusName="formatButton"; calls=[]; restoreGridFocus(pid:42); check(calls.isEmpty,"orphaned focus requests are rejected")
enqueueOffice(42) {restoreGridFocus(pid:42)};check(calls==["focus grid"],"restore only grid")
for name in ["nestedCell","grid","cell"] {
    focusName=name;calls=[];check(!feed(.keyDown,124) && calls.isEmpty,"native Right Arrow passes through")
}
focusName="formatButton"
exercise("AutoFit leaves focus unchanged",delay:0.3)
focusName=nil
prefix();check(feed(.keyDown,32),"U consumed");pump();check(armed && buffer=="HOU" && calls.contains("show HOU"),"submenu still reachable");check(feed(.keyDown,53) && buffer=="HO","Escape back to HO");disarm(dismissKeyTips:false)
NSWorkspace.shared.frontmostApplication=FakeFront(bundleIdentifier:"com.apple.finder")
check(!feed(.flagsChanged,58,[.maskAlternate]) && !feed(.flagsChanged,58) && !feed(.keyDown,4) && !armed,"unrelated app untouched")
NSWorkspace.shared.frontmostApplication=FakeFront(bundleIdentifier:"com.microsoft.Excel")
optionTap(); armedAt=Date(timeIntervalSinceNow:-21)
check(!feed(.keyDown,4) && !armed,"expired prefix passes through")
optionTap(); check(!feed(.tapDisabledByTimeout,0) && reenabled && !armed && !optionDown,"timeout clears state")
let codes:[Character:Int64] = [
 "A":0,"S":1,"D":2,"F":3,"H":4,"G":5,"Z":6,"X":7,"C":8,"V":9,"B":11,"Q":12,
 "W":13,"E":14,"R":15,"Y":16,"T":17,"1":18,"2":19,"3":20,"4":21,"6":22,"5":23,
 "9":25,"7":26,"8":28,"0":29,"O":31,"U":32,"I":34,"P":35,"L":37,"J":38,"K":40,"N":45,"M":46
]
func letters(_ value:String){
    for ch in value {check(feed(.keyDown,codes[ch]!),"consumed \(value) at \(ch)")}
}
func resetTest(){
    if armed {disarm(dismissKeyTips:false)}
    optionDown=false;otherKeyUsed=false;windows=[];calls=[];layout="embedded";attached=false;disabled=""
    editingOpen=false;submenuOpen="";tabName="Home";lastTabRequests=[];clearTarget="All";focusName="nestedCell"
    NSWorkspace.shared.frontmostApplication=FakeFront(bundleIdentifier:"com.microsoft.Excel")
}
func clearTest(_ path:String, _ expected:String, pause:Double=0,click:Bool=false){
    resetTest();optionTap();letters(String(path.dropLast()))
    if pause>0 {
        RunLoop.current.run(until: Date().addingTimeInterval(pause))
        check(armed && buffer==String(path.dropLast()) && lastHints == ["A","F","C","M","L","R"],"readable HE choices")
        check(calls==["tab Home","show "+buffer],"no native or editing menu during preview")
    }
    if click {check(chooseMenuItem(String(path.suffix(1)),pid:42),"clicked \(path)")} else {letters(String(path.suffix(1)))}
    check(!armed && calls.filter{$0.hasPrefix("press ")}==["press "+expected],"exact command \(path)")
    check(!calls.contains(where:{$0.hasPrefix("focus ") || $0.hasPrefix("dismiss ")}),"focus retained for \(path)")
}
resetTest(); editingWorkbook=true
optionTap();pump()
check(!armed && !feed(.keyDown,4) && calls.isEmpty,"formula editor passes ordinary typing after rejected tap")
resetTest();editingWorkbook=true;optionTap();letters("HEA");editingWorkbook=false;pump()
check(!armed && calls.isEmpty,"early letters in rejected editor never dispatch after focus changes")
print("PASS formula editor disarms and cancels preflight")
clearTest("HEA","All"); clearTest("HEA","All",pause:6); clearTest("HEA","All",pause:0.18,click:true)
for prefix in ["HE","HEE"] {
    for (key,item) in [("A","All"),("F","Formats"),("C","Contents"),("L","Hyperlinks"),("M","Clear Comments and Notes"),("O","Hyperlinks")] {clearTest(prefix+key,item)}
}
resetTest();clearTarget="All hidden columns";optionTap();letters("HEA")
check(!armed && calls==["tab Home"],"no fuzzy match on Clear All")
resetTest();disabled="All";optionTap();letters("HEA");check(!armed && calls==["tab Home"],"disabled Clear All never pressed")
resetTest();optionTap();letters("HEX");check(armed && buffer=="HE" && calls==["tab Home"],"typo cannot leak to cell or clear data")
check(feed(.keyDown,53) && buffer=="H","Esc one level after HE")
check(feed(.keyDown,51) && buffer=="","Backspace to root")
resetTest();optionTap();letters("HE");check(!feed(.keyDown,0,[.maskCommand]) && !armed && calls==["tab Home"],"Cmd+A does not clear")
for key:Int64 in [0,14,45,32] {
    resetTest();optionTap();letters("HE")
    _ = feed(.flagsChanged,58,[.maskAlternate])
    check(!feed(.keyDown,key,[.maskAlternate]),"fresh Option chord belongs to Excel")
    _ = feed(.flagsChanged,58)
    check(!armed && calls==["tab Home"],"Option chord cannot choose Clear All or rearm")
}
resetTest();optionTap();letters("HE")
check(!feed(.keyDown,0,[.maskAlternate]) && !armed && calls==["tab Home"],"missed Option down cannot clear")
resetTest();_ = feed(.flagsChanged,58,[.maskAlternate])
for key:Int64 in [4,31,34] {check(feed(.keyDown,key,[.maskAlternate]),"held Option across HOI")}
_ = feed(.flagsChanged,58)
check(!armed && calls==["tab Home","press AutoFit Selection"],"held Option AutoFit still executes exactly once")
resetTest();_ = feed(.flagsChanged,58,[.maskAlternate]);_ = feed(.keyDown,4,[.maskAlternate])
_ = feed(.flagsChanged,58);letters("E");_ = feed(.flagsChanged,58,[.maskAlternate])
check(!feed(.keyDown,0,[.maskAlternate]),"re-press after Option-H cancels")
_ = feed(.flagsChanged,58)
check(!armed && calls==["tab Home"],"new Option after held tab cannot clear")
for key:Int64 in [51,53,36,76] {
    resetTest();optionTap()
    skipActions=true
    if key==36 || key==76 { letters("WZMR") }
    check(feed(.keyDown,key) && !armed,"control key closes hints")
    simulateRepeat=true
    check(feed(.keyDown,key) && feed(.keyDown,key),"held control key repeats stay out of Excel")
    simulateRepeat=false;skipActions=false
    check(!feed(.keyDown,key),"fresh control key passes through")
}
print("PASS fresh Option chords, continuous held shortcuts and control key repeats")
resetTest();optionTap();letters("HE");NSWorkspace.shared.frontmostApplication=FakeFront(bundleIdentifier:"com.microsoft.Word")
check(!feed(.keyDown,0) && !armed && calls==["tab Home"],"Excel Clear never runs in Word")
check(!feed(.flagsChanged,58,[.maskAlternate]) && !feed(.flagsChanged,58) && armed && officeNavigation?.host == .word,"Word enters the Office navigator")
resetKeyboardState()
resetTest();optionTap();letters("HE");_ = feed(.flagsChanged,58,[.maskAlternate]);_ = feed(.flagsChanged,58);pump()
check(!armed && calls==["tab Home"],"second Option cancels HE")
resetTest(); optionTap();letters("HEA")
simulateRepeat=true;check(feed(.keyDown,0) && calls==["tab Home","press All"],"held A never leaks into the cleared cell")
simulateRepeat=false;check(!feed(.keyDown,0),"the next deliberate A passes through")
resetTest();_ = feed(.flagsChanged,58,[.maskAlternate]);_ = feed(.flagsChanged,55,[.maskCommand,.maskAlternate]);_ = feed(.keyDown,4,[.maskCommand,.maskAlternate]);_ = feed(.flagsChanged,55,[.maskAlternate]);_ = feed(.flagsChanged,58)
check(!armed && calls.isEmpty,"Cmd Option H never arms on release")
resetTest();_ = feed(.flagsChanged,58,[.maskAlternate,.maskShift])
check(!feed(.keyDown,35,[.maskAlternate,.maskShift]),"Shift Option P passes through")
_ = feed(.flagsChanged,58);check(!armed,"modified Option release does not arm")
print("PASS Clear, partial input, repeats, disabled and non-exact items, cancellation and Word separation")
func tipSet(_ prefix:String)->Set<String>{Set(readBadgeTargets(pid:42,currentBuffer:prefix).map{$0.0})}
let allPage = Set(["TH","TC","TF","M","O","SZ","R","B","G","I","SP","W","H","VG","PG","VH","PH"])
for (tab,subset) in [("H",Set(["O","FP","FS","E","U","FI","FD","S"])),("P",allPage),("N",Set(["P1"])),("JI",Set(["E"])),("M",Set(["P","U"])),("A",Set(["R","V1","E"])),("R",Set(["L","PS"])),("W",Set(["F","L","W"])),("U",Set(["V","N"]))] {
    resetTest();optionTap();letters(tab)
    check(buffer==tab && lastTabRequests.contains(tab),"refresh requested after "+tab)
    check(tipSet(tab).isSuperset(of:subset),"tab \(tab) expected \(subset) got \(tipSet(tab))")
    check(feed(.keyDown,53) && armed && buffer.isEmpty,"Escape returns to tabs from "+tab)
}
resetTest();_ = feed(.flagsChanged,58,[.maskAlternate]);check(feed(.keyDown,35,[.maskAlternate]),"held Option P");_ = feed(.flagsChanged,58)
check(buffer=="P" && lastTabRequests.contains("P") && tipSet("P")==allPage,"held Option P shows labels")
letters("T");check(buffer=="PT" && tipSet("PT")==Set(["H","F","C"]),"partial P T")
check(feed(.keyDown,51) && buffer=="P","Backspace to P");letters("O");pump()
check(armed && buffer=="PO" && lastHints==["P","L"],"Orientation choices")
check(feed(.keyDown,53) && buffer=="P","Escape to Page Layout")
tabName="Home";check(tipSet("P").isEmpty,"wrong-tab render is rejected")
resetTest();optionTap();letters("P");check(tipSet("P")==allPage,"P labels")
RunLoop.current.run(until:Date().addingTimeInterval(6));check(armed && buffer=="P","P stays open six seconds")
letters("M");pump();check(armed && buffer=="PM" && lastHints==["N","W","R","L","C"],"P M labels")
for (k,value) in [("PVG","View Gridlines"),("PVH","View Headings"),("PPG","Print Gridlines"),("PPH","Print Headings")] {
    resetTest();optionTap();letters(k);check(calls.filter{$0.hasPrefix("press ")}==["press "+value],"exact Page Layout control "+k)
}
resetTest();let h=readBadgeTargets(pid:42,currentBuffer:"H");check(Set(h.filter{["U","FI","E","S","FD"].contains($0.0)}.map{$0.1.midX}).count==5,"collapsed badges do not overlap")
func scheduledOpen()->Bool {
    var done=false
    enqueueOffice(42) {done=openRibbonMenu(pid:42,name:"Clear")}
    return done
}
resetTest();check(scheduledOpen(),"open via collapsed Editing")
check(calls.filter{$0=="press Editing"}.count==1 && calls.filter{$0=="AXShowMenu Clear"}.count==1,"no duplicate nested open")
check(Set(collectAXBadges(pid:42,windowTitle:"Clear").map{$0.0})==Set(["A","C","F"]),"nested menu labels")
resetTest();layout="timeout";check(!scheduledOpen() && calls.filter{$0=="AXShowMenu Clear"}.count==1,"timeout never reopens the same menu")
print("PASS all nine tabs, 17 Page Layout labels, checkbox disambiguation and collapsed menus")
for (prefix,items) in menuHints {
    check(items.count==Set(items.map{$0.key}).count,"unique options for "+prefix)
    for (key,_) in items {check(sequences[prefix+key] != nil || menuHints[prefix+key] != nil,"mapped "+prefix+key)}
}
for (prefix,map) in ribbonTipsByTab {
    for key in map.values {
        check(sequences.keys.contains{$0.hasPrefix(prefix+key)} || prefix+key=="WW","unroutable ribbon badge "+prefix+key)
    }
}
// Traverse every sequence using the real callback with the action queue muted.
// No actual app, permission, AX or keyboard event is involved in these tests.
skipActions=true
for key in sequences.keys.sorted() {
    resetTest();optionTap();var expected=""
    for char in key {
        expected.append(char)
        check(feed(.keyDown,codes[char]!),"consumed "+expected)
        let more=sequences.keys.contains{$0.count>expected.count && $0.hasPrefix(expected)}
        if expected != key || more {check(armed && buffer==expected,"progress to "+expected+" for "+key)}
        else {check(!armed && status=="⌥ "+key,"selected "+key+" without claiming delivery")}
    }
    if armed {
        check(["WZMR","WZMU"].contains(buffer) && feed(.keyDown,36) && !armed,"Enter completes exactly the ambiguous aliases")
    }
}
skipActions=false;resetTest()
print("PASS traversed \(sequences.count) bindings with execution muted; \(menuHints.count) menus and \(ribbonTipsByTab.count) tabs")
prefix()
RunLoop.current.run(until: Date().addingTimeInterval(20.20))
check(!armed && buffer.isEmpty && calls==["tab Home","show HO"],"idle panel expires with no action")
paintHints=true;resetTest();optionTap();letters("HE")
RunLoop.current.run(until: Date().addingTimeInterval(20.20))
check(armed && buffer=="HE" && lastHints.contains("A") && calls==["tab Home","show HE"],"visible Clear hints survive 20 seconds")
letters("A");check(!armed && calls.last=="press All" && badgeWindows.isEmpty,"long pause selects once, hides panel")
print("PASS invisible prefixes expire and visible choices remain until dismissed")
'''
source=(out.parent/'AltKeysLite.swift').read_text()
def frag(a,b):
    i=source.index(a)
    return source[i:source.index(b,i)]+'\n'
state=frag("var optionDown =", "var statusItem:")
commands=frag("let sequences:","let targetApps:")
keys=re.findall(r'^\s*"([A-Z0-9]+)":',commands,re.M)
assert len(keys)==len(set(keys)) and len(keys)>=593
assert "findFormulaBar(" not in source
assert 'let autoFitColumnPath = ["Format", "Column", "AutoFit Selection"]' in source
assert all(v in source for v in ['4: "H"', '31: "O"', '34: "I"', '37: "L"'])
assert 'shouldRestoreGrid = false' in frag("let isAutoFit = path", "let closesFormatPopup")
assert "chooseMenuItem(key, pid: pid)" in frag("func showMenuHints(", "func collectRibbonBadges(")
assert 'buffer == prefix, armedAt == started' in source
assert 'let started = armedAt' in frag('func refreshBadges(', 'func setStatus(')
actionMap='var sequences = Dictionary(uniqueKeysWithValues: Set(' + str(keys).replace("'",'"') + ').map { ($0, Action.pressAX("unrelated")) })\n'
for key,act in re.findall(r'^    "([A-Z0-9]+)":\s*(.*),\s*(?://.*)?$',commands,re.M):
    if act.startswith(('.pressAX(','.menu(','.focusRibbon(')) or 'pressPageLayoutCheck(' in act:
        actionMap += 'sequences["'+key+'"] = '+act+'\n'
officeKeys=(out.parent/'OfficeKeys.swift').read_text()
driver=(out.parent/'OfficeRibbon.swift').read_text().replace('import Cocoa','').replace('import ApplicationServices','')
fixtures=(out/'OfficeFixtures.swift').read_text()
test=(base+officeKeys+fixtures+driver+frag('func officeJobIsValid(', 'func setStatus(')+frag('let autoFitColumnPath =','// Windows shortcuts')+actionMap+state
      +frag('let targetApps:','// MARK: - Accessibility Helpers')
      +frag('private final class Cancellation {','@discardableResult\nfunc setOfficeAttribute(')
      +frag('let tabKeyTips:', 'final class ShortcutHintButton:')
      +frag('func popupWindowMatches(', 'func hasShowPopover(')
      +frag('func ribbonDropdownChild(', '@discardableResult\nfunc openRibbonPopover(')
      +frag('let insertTabMenus:', 'func focusFirstGalleryItemIfNeeded(')
      +frag('@discardableResult\nfunc openRibbonMenu(', 'func focusRibbonControl(')
      +frag('func entries(', 'func activeStandardWindow(')
      +frag('func pressPageLayoutCheck(', 'func pressFormatPainter(')
      +frag('func parentMenuForPopupItem(', 'let actionQueue = DispatchQueue(')
      +frag('func run(_ action:', '// MARK: - Grid Focus Restoration')
      +r'''private struct RibbonNode {
    let element: AXUIElement
    let kind: String
    let text: String
    let detail: String
    let help: String
    let rect: CGRect?
    let nested: [AXUIElement]
    init(_ e: AXUIElement) {
        element=e
        kind=role(e)
        text=title(e)
        detail=attr(e,kAXDescriptionAttribute) as? String ?? ""
        help=attr(e,kAXHelpAttribute) as? String ?? ""
        rect=frameOf(e)
        nested=children(e)
    }
    var isTab:Bool{kind=="AXTabButton" || kind=="AXRadioButton"}
    var selected:Bool{isTab && (attr(element,kAXValueAttribute) as? Int)==1}
}
'''
      +frag('func collectRibbonBadges(', '// Compute screen coordinates')
      +frag('func readBadgeTargets(', 'func refreshBadges(')
      +frag("func findContentArea(", "// MARK: - State Machine")
      +frag('func disarm(dismissKeyTips:', '// MARK: - Main & Menu Bar AppDelegate')+tests)
assert 'CGEvent.tapCreateForPid(' in source and 'CGEvent.tapCreate(' not in source
assert 'forceTerminate(' not in source and 'commitCellEditIfNeeded(' not in source
assert 'import Cocoa' not in test and 'import ApplicationServices' not in test and '.post(' not in test and '.tapCreate(' not in test and 'NSApplication.shared' not in test
if __name__ == "__main__":
    with TemporaryDirectory(prefix='AltKeysLite-tests.') as tmp:
        model=Path(tmp)/'repaired-model.swift'
        model.write_text(test)
        result=subprocess.run(['/usr/bin/swift','-warnings-as-errors',str(model)],capture_output=True,text=True,timeout=125)
    print('\n'.join(line for line in result.stdout.splitlines() if not line.startswith('[AltKeys] Executed ')),result.stderr[:3000])
    sys.exit(result.returncode)
