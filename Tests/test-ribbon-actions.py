# Run with /usr/bin/python3 test-ribbon-actions.py on the Mac.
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
    func keyboardGetUnicodeString(maxStringLength:Int,actualStringLength:inout Int,unicodeString:inout [UniChar]){actualStringLength=code==24 ? 1 : 0;if code==24 {unicodeString[0]=61}}
}
typealias CGEventTapCallBack = (Int,Kind,InputData,Int)->Unmanaged<InputData>?
enum CGEvent { static func tapEnable(tap:Int,enable:Bool) { reenabled = enable } }
var reenabled=false
var tap:Int?=1
var duplicateAll=false, duplicateColumn=false, failItem="", windowVariant=false
var menuOptions: [String:[String]]=[
 "Delete":["Delete Cells…","Delete Sheet Rows","Delete Sheet Columns","Delete Sheet"],
 "Format":["Row Height…","AutoFit Row Height","Column Width…","AutoFit Column Width","Default Width…","Hide & Unhide","Rename Sheet","Move or Copy Sheet…","Tab Color","Protect Sheet…","Lock Cell","Format Cells…"],
 "Hide & Unhide":["Hide Rows","Hide Columns","Hide Sheet","Unhide Rows","Unhide Columns","Unhide Sheet…"],
 "Clear":["Clear All","Clear Formats","Clear Contents","Clear Comments and Notes","Clear Hyperlinks","Remove Hyperlinks"],
 "Margins":["Normal","Wide","Narrow","Last Custom Setting","Custom Margins…"],
 "Orientation":["Portrait","Landscape"],
 "Breaks":["Insert Page Break","Remove Page Break","Reset All Page Breaks"],
 "Print Area":["Set Print Area","Clear Print Area","Add to Print Area"],
 "Sort & Filter":["Sort Smallest to Largest","Sort Largest to Smallest","Custom Sort…","Filter","Clear","Reapply"],
 "Find & Select":["Find…","Replace…","Go To…","Go To Special…","Formulas","Notes","Conditional Formatting","Constants","Data Validation","Select Objects","Selection Pane…"],
 "AutoSum":["Sum","Average","Count Numbers","Max","Min","More Functions…"],
 "Themes":["Office","Browse for Themes…","Save Current Theme…"],
 "Fonts":["Aptos"],"Colors":["Office"],"Size":["Letter"]
]
let kAXFocusedWindowAttribute="fw",kAXMainWindowAttribute="mw",kAXMainAttribute="ma",kAXSelectedTextRangeAttribute="selected"
enum FakeRangeKind {case cfRange}
struct CFRange {let location:Int;let length:Int}
func AXValueCreate(_ kind:FakeRangeKind,_ data:inout CFRange)->Bool?{nil}
var hideOpen=false
var swapWindow=false, corruptDelete=false, observedAX=0, loseFocusAt="", duplicateInsert=false
var selectedWorkbook="workbook"
var editingActive=false, sheetOpen=false, sheetAt="", unsuccessful=""
struct AXUIElement { let name:String }
let kAXWindowsAttribute="window", kAXFocusedUIElementAttribute="focus", kAXDescriptionAttribute="description"
func AXUIElementCreateApplication(_ pid:pid_t)->AXUIElement { AXUIElement(name:"mock") }
let kAXMenuBarAttribute="bar"
let kAXParentAttribute="parent", kAXFocusedAttribute="focused", kCFBooleanTrue=true
var focusName:String?=nil
func attr(_ app:AXUIElement,_ a:String)->Any? {
    observedAX+=1
    if a==kAXEnabledAttribute && !sheetAt.isEmpty && title(app)==sheetAt {sheetOpen=true}
    if a==kAXEnabledAttribute && !loseFocusAt.isEmpty && title(app)==loseFocusAt {NSWorkspace.shared.frontmostApplication=nil}
    if a==kAXDescriptionAttribute && app.name=="formulaEnter" {return "enter formula"}
    if a==kAXWindowsAttribute {return windows}
    if a==kAXFocusedWindowAttribute && !windows.isEmpty {return AXUIElement(name:selectedWorkbook)}
    if a==kAXValueAttribute && app.name.hasPrefix("tab/") { return app.name == "tab/"+tabName ? 1 : 0 }
    if a==kAXDescriptionAttribute && app.name.hasSuffix(":") {return app.name}
    if a==kAXHelpAttribute && ["View Gridlines","Print Gridlines","View Headings","Print Headings"].contains(app.name) {return app.name}
    if a==kAXEnabledAttribute { return disabled != app.name && (disabled.isEmpty || disabled != title(app)) }
    if a==kAXMenuBarAttribute && swapWindow {NSWorkspace.shared.frontmostApplication=nil}
    if a==kAXMenuBarAttribute {return AXUIElement(name:"menuBar")}
    if a==kAXParentAttribute && app.name=="nestedCell" {return AXUIElement(name:"grid")}
    if a==kAXFocusedUIElementAttribute, let name=focusName {return AXUIElement(name:name)}
    return nil
}
func CFGetTypeID(_ value:Any)->Int {value is AXUIElement ? 1 : 0}
func AXUIElementGetTypeID()->Int {1}
func CFEqual(_ a:AXUIElement,_ b:AXUIElement)->Bool {a.name==b.name}
func AXUIElementSetAttributeValue(_ el:AXUIElement,_ a:String,_ v:Bool){calls.append("focus "+el.name)}

typealias CFString=String
enum AXResult {case success,actionUnsupported,notImplemented,cannotComplete}
let kAXEnabledAttribute="enabled", kAXPressAction="press", kAXCancelAction="cancel"
let kAXHelpAttribute="help",kAXValueAttribute="value"
var tabName="Home", disabled="", editingOpen=false, submenuOpen="", lastHints=[String](), lastTabRequests=[String](), skipActions=false
var clearTarget="All"
var pageControls = ["Themes","Colors","Fonts","Margins","Orientation","Size","Print Area","Breaks","Background","Print Titles","Page Setup","Width:","Height:","View Gridlines","Print Gridlines","View Headings","Print Headings"]
var controlNames = ["Home":["formatButton","Editing","painter","Font Size:","Delete"],"Page Layout":pageControls,"Insert":["Pictures"],"Formulas":["Trace Precedents","AutoSum"],"Data":["Refresh All","Data Validation","Text to Columns"],"Review":["Translate","Protect Sheet"],"View":["Freeze Panes","Normal","Switch Windows"],"Automate":["View Scripts","New Script"],"Draw":["Eraser"]]
var attached=false
var layout="embedded"
func role(_ e:AXUIElement)->String {
   if e.name=="formulaEnter" {return "AXButton"}
   if e.name=="attachedSheet" {return "AXSheet"}
   if e.name.hasPrefix("popup/") || ["Background","Print Titles","Page Setup"].contains(e.name){return "AXMenuItem"}
   if ["Themes","Colors","Fonts","Size"].contains(e.name){return "AXMenuButton"}
   if e.name=="insMenu" || e.name=="insSheetMenu" || e.name=="editSheetMenu" || e.name=="hideList" {return "AXMenu"}
   if e.name.hasPrefix("tab/"){return e.name=="tab/Insert" ? "AXRadioButton":"AXTabButton"}
   if e.name=="painter" || e.name.hasSuffix("Gridlines") || e.name.hasSuffix("Headings") {return "AXCheckBox"}
   if ["EditSub","clearList","fillList","findList","dataList","attachedMenu"].contains(e.name) {return "AXMenu"}
   if ["Delete","Editing","Clear","AutoSum","Sort & Filter","Margins","Orientation","Print Area","Breaks","Fill","Find & Select","Borders"].contains(e.name) {return "AXMenuButton"}
   if e.name=="editorGroup" {return "AXPopover"}
   if e.name.hasSuffix(":"){return "AXComboBox"}
   return ["formatMenu":"AXMenu","columnMenu":"AXMenu","nestedCell":"AXGroup","grid":"AXLayoutArea","editor":"AXTextArea","cell":"AXCell","workbook":"AXWindow","group":"AXTabGroup","formatButton":"AXMenuButton","childMenu":"AXMenu","Home":"AXTabButton","Insert":"AXRadioButton","AutoFit Column Width":"AXMenuItem","Row Height…":"AXMenuItem"][e.name] ?? "AXWindow"
}
func title(_ e:AXUIElement)->String {
    if e.name.hasPrefix("popup/"){return String(e.name.dropFirst(6))}
    if e.name=="insSheet" || e.name=="editSheet" {return "Sheet"}
    if e.name=="ClearRoot"{return "Clear"}
    if e.name=="float" {return submenuOpen}
    if e.name=="FillRoot"{return "Fill"}
    if e.name=="formatButton" || e.name=="painter" { return "Format" }
    if e.name.hasPrefix("tab/"){return String(e.name.dropFirst(4))}
    if e.name.hasSuffix("Gridlines") || e.name.hasSuffix("Headings") {return String(e.name.split(separator:" ")[0])}
    if e.name.hasSuffix(":"){return ""}
    return e.name
}
func subrole(_ e:AXUIElement)->String {e.name=="modal" ? "AXDialog" : (["workbook","otherBook"].contains(e.name) ? "AXStandardWindow" : "AXUnknown")}
func children(_ e:AXUIElement)->[AXUIElement]{
    let names:[String]
    switch e.name{
    case "menuBar": names=["File","Edit","Format","Data","Insert"]
    case "Insert": names=["insMenu"]
    case "insMenu": names=["Cells…","Rows","Columns","insSheet"] + (duplicateInsert ? ["Rows"]:[])
    case "insSheet": names=["insSheetMenu"]
    case "insSheetMenu": names=["Insert Sheet"]
    case "editSheet":names=["editSheetMenu"]
    case "editSheetMenu": names=corruptDelete ? ["Delete Sheet Contents"]:["Delete Sheet"]
    case "Edit": names=["EditSub"]
    case "EditSub": names=["Find","ClearRoot","FillRoot","Select All","Delete…","editSheet"]
    case "ClearRoot": names=["clearList"]
    case "clearList": names=["All Filters",clearTarget,"Formats","Contents","Clear Comments and Notes","Hyperlinks"] + (duplicateAll ? ["All"]:[])
    case "FillRoot": names=["fillList"]
    case "fillList": names=["Down","Right","Up","Left","Series…","Flash Fill","Across Worksheets…","Justify"]
    case "Find": names=["findList"]
    case "findList": names=["Find…","Replace…","Go To…"]
    case "Data": names=["dataList"]
    case "dataList": names=["Sort…","AutoFilter","Clear Filters"]
    case "Editing": names=editingOpen ? ["editorGroup"]:[]
    case "editorGroup": names=["AutoSum","Fill","Clear","Sort & Filter","Find & Select"]
    case "Delete","Clear","AutoSum","Orientation","Margins","Sort & Filter","Find & Select","Breaks","Print Area","Colors","Fonts","Size","Themes":
        names=submenuOpen==e.name && !windowVariant ? ["attachedMenu"] : []
    case "attachedMenu": names=menuOptions[submenuOpen]!.map{"popup/"+$0}
    case "popup/Hide & Unhide": names=hideOpen ? ["hideList"]:[]
    case "hideList":names=menuOptions["Hide & Unhide"]!.map{"popup/"+$0}
    case "float":names=menuOptions[submenuOpen]!.map{"popup/"+$0}
    case "Format": names=["formatMenu"]
    case "formatMenu": names=["Cells…","Row","Column","Sheet"] + (duplicateColumn ? ["Column"]:[])
    case "Column": names=["columnMenu"]
    case "columnMenu": names=["Width...","AutoFit Selection","Hide","Unhide","Standard Width..."]
    case "workbook": names=["group","grid","editor"] + (editingActive ? ["formulaEnter"]:[]) + (sheetOpen ? ["attachedSheet"]:[])
    case "otherBook": names=["popup/Background"]
    case "group": names=Array(tabKeyTips.keys.sorted()).map{"tab/"+$0} + (controlNames[tabName] ?? [])
    case "formatButton": names=attached ? ["childMenu"] : []
    case "childMenu": names=menuOptions["Format"]!.map{"popup/"+$0}
    default: names=[]
    }
    return names.map{AXUIElement(name:$0)}
}
func frameOf(_ e:AXUIElement)->CGRect? {CGRect(x:200,y:100,width:90,height:28)}
@discardableResult func AXUIElementPerformAction(_ item:AXUIElement,_ action:String)->AXResult {
    let countedName=item.name.hasPrefix("popup/") ? title(item):item.name
    calls.append(action+" "+countedName)
    if countedName==failItem {return .cannotComplete}
    if countedName==unsuccessful {return .actionUnsupported}
    if item.name.hasPrefix("tab/") {tabName=title(item);return .success}
    if item.name=="popup/Hide & Unhide" {hideOpen=true;return .success}
    if item.name.hasPrefix("popup/") {return .success}
    if action=="cancel" {attached=false;return .success}
    if item.name=="Editing" { editingOpen=true;return .success }
    if item.name=="AutoFit Selection" || item.name=="All" { return .success }
    if action=="AXShowMenu" && layout != "timeout" {submenuOpen=item.name;if windowVariant {windows.append(AXUIElement(name:"float"))};return .success}
    if layout=="timeout" {return .cannotComplete}
    if layout=="floating" {windows=[AXUIElement(name:"Format")]}
    if layout=="embedded" {attached=true}
    return .success
}
func hasShowPopover(_ e:AXUIElement)->Bool{false}
func closeShowPopovers(pid:pid_t){}

@discardableResult func openShowPopover(pid:pid_t)->Bool{true}
@discardableResult func openMacrosPopover(pid:pid_t)->Bool{true}
func openFocusCellMenu(pid:pid_t){}
func focusFirstGalleryItemIfNeeded(_ w:AXUIElement,menuName:String,pid:pid_t){}
func validSwitchWindowsKeys(pid:pid_t)->[String]{[]}
func switchExcelWindowByKey(pid:pid_t,key:String){}
struct MockWindow {let isVisible:Bool}
var badgeWindows:[MockWindow]=[],currentDrawnBuffer="",paintHints=false
func clearBadges(){ lastHints=[];badgeWindows=[];currentDrawnBuffer="" }
func showMenuHints(pid:pid_t,prefix:String,started:Date) {
    if armed && buffer==prefix && armedAt==started && NSWorkspace.shared.frontmostApplication?.processIdentifier==pid {
        lastHints=menuHints[prefix]?.map{$0.key} ?? []
        if paintHints {badgeWindows=[MockWindow(isVisible:true)];currentDrawnBuffer=prefix}
        calls.append("show "+prefix)
    }
}
func refreshBadges(pid:pid_t,currentBuffer:String,after:Double){lastTabRequests.append(currentBuffer)}
func collectSwitchWindowsBadges(pid:pid_t)->[(String,CGRect)]{[]}
func setStatus(_ s:String){status=s}
final class Button { var title="" }
final class StatusItem { var button:Button? }
var statusItem:StatusItem?
var delayQueue=false, delayed=[()->Void]()
func flushQueued(){delayQueue=false;let old=delayed;delayed=[];for body in old {body()}}
struct SyncQueue {func async(_ body:@escaping ()->Void) { if !skipActions {if delayQueue{delayed.append(body)}else{body()}} } }
let actionQueue=SyncQueue()
var windows=[AXUIElement]()
var calls=[String](), status="", popupOpens=true, pressWorks=true
func postKeyToPid(_ key:CGKeyCode,pid:pid_t,flags:Set<Flag>=[]){calls.append(flags.isEmpty ? "dismiss \(key)" : "mock chord \(key) to \(pid)");windows=[]}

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
func resetPath() {
    delayQueue=false;delayed=[];editingActive=false;sheetOpen=false;sheetAt="";unsuccessful="";loseFocusAt="";observedAX=0;corruptDelete=false;duplicateInsert=false;selectedWorkbook="workbook"
    resetTest()
    duplicateAll=false;duplicateColumn=false;failItem="";hideOpen=false;windowVariant=false;swapWindow=false
    windows=[AXUIElement(name:"workbook")]
    tabName="Data"
}
func finalCalls()->[String] {
    calls.filter({$0.hasPrefix("press ") && !$0.hasPrefix("press tab/") && !["press formatButton","press Editing","press Hide & Unhide"].contains($0)})
}
func route(_ sequence:String, expected:String, click:Bool=false, floating:Bool=false) {
    resetPath();windowVariant=floating
    optionTap()
    let pre=String(sequence.dropLast())
    if click {
        letters(pre)
        check(armed && buffer==pre,"menu ready before click "+pre)
        check(chooseMenuItem(String(sequence.suffix(1)),pid:42),"click "+sequence)
    } else {
        letters(sequence)
    }
    check(!armed && finalCalls()==["press "+expected], "called exactly once "+sequence+" -> "+expected)
    check(calls.filter{$0=="press Editing"}.count <= 1 && calls.filter{$0.hasPrefix("AXShowMenu ")}.count <= 1,"opened exactly once "+sequence)
    check(!calls.contains("focus editor"),"no formula focus "+sequence)
}
let expectedActions:[String:String] = [
    "HOH":"Row Height…","HOA":"AutoFit Row Height","HOW":"Column Width…","HOI":"AutoFit Selection","HOD":"Default Width…","HOR":"Rename Sheet","HOM":"Move or Copy Sheet…","HOT":"Tab Color","HOP":"Protect Sheet…","HOL":"Lock Cell","HOE":"Format Cells…",
    "HOUR":"Hide Rows","HOUC":"Hide Columns","HOUS":"Hide Sheet","HOUO":"Unhide Rows","HOUL":"Unhide Columns","HOUH":"Unhide Sheet…",
    "HEA":"All","HEF":"Formats","HEC":"Contents","HEM":"Clear Comments and Notes","HEL":"Hyperlinks","HER":"Remove Hyperlinks",
    "HEEA":"All","HEEF":"Formats","HEEC":"Contents","HEEM":"Clear Comments and Notes","HEEL":"Hyperlinks","HEER":"Remove Hyperlinks",
    "HII":"Cells…","HIR":"Rows","HIC":"Columns","HIS":"Insert Sheet","HDD":"Delete…","HDR":"Delete Sheet Rows","HDC":"Delete Sheet Columns","HDS":"Delete Sheet",
    "HUS":"Sum","HUA":"Average","HUC":"Count Numbers","HUM":"Max","HUI":"Min","HUF":"More Functions…",
    "HSS":"Sort Smallest to Largest","HSO":"Sort Largest to Smallest","HSU":"Sort…","HSF":"AutoFilter","HSC":"Clear Filters","HSY":"Reapply",
    "HFID":"Down","HFIR":"Right","HFIU":"Up","HFIL":"Left","HFIA":"Across Worksheets…","HFIS":"Series…","HFIJ":"Justify","HFIF":"Flash Fill",
    "HFDF":"Find…","HFDR":"Replace…","HFDG":"Go To…","HFDS":"Go To Special…","HFDU":"Formulas","HFDM":"Notes","HFDC":"Conditional Formatting","HFDO":"Constants","HFDV":"Data Validation","HFDB":"Select Objects","HFDP":"Selection Pane…",
    "PMN":"Normal","PMW":"Wide","PMR":"Narrow","PML":"Last Custom Setting","PMC":"Custom Margins…",
    "POP":"Portrait","POL":"Landscape","PRS":"Set Print Area","PRC":"Clear Print Area","PRA":"Add to Print Area","PBI":"Insert Page Break","PBR":"Remove Page Break","PBA":"Reset All Page Breaks"
]
let choices=menuHints.flatMap { (prefix,rows) in rows.map{prefix+$0.key}.filter{menuHints[$0]==nil} }
check(Set(choices)==Set(expectedActions.keys),"cover every selectable row")
for key in choices.sorted() {
    route(key,expected:expectedActions[key]!)
}
print("PASS actual action dispatch against in-memory controls for \(choices.count) rows across \(menuHints.count) hint lists.")
for seq in ["HOI","HOL","HEA","HEC","HEF","HEEA","HSS","HFIF","HFDG","PMW","POL","PRC","PBA"] {
    route(seq,expected:expectedActions[seq]!,click:true)
}
for seq in ["POP","PMW","PRC","PBA","HUS","HSS","HFDS","HER","HDR","HDC"] {
    route(seq,expected:expectedActions[seq]!,floating:true)
}
print("PASS secondary path via 13 clicks and ten floating menus.")
for (key,value) in [("PG","Background"),("PI","Print Titles"),("PSP","Page Setup"),("PSO","Page Setup"),("PVG","View Gridlines"),("PVH","View Headings"),("PPG","Print Gridlines"),("PPH","Print Headings"),("HFP","painter")] {
    route(key,expected:value)
}
for (key,label) in [("PW","Width:"),("PH","Height:")] {
    resetPath();optionTap();letters(key)
    check(!armed && calls.filter{$0.hasPrefix("focus ")} == ["focus "+label],key+" focuses only its own control")
}
for (key,label) in [("PTC","Colors"),("PTF","Fonts"),("PSZ","Size")] {
    resetPath();optionTap();letters(key)
    check(!armed && calls.filter{$0.hasPrefix("AXShowMenu ")} == ["AXShowMenu "+label],key+" opens its own gallery once")
}
for (key,value) in [("PTHO","Office"),("PTHB","Browse for Themes…"),("PTHS","Save Current Theme…")] {
    route(key,expected:value)
}
print("PASS all 17 Page Layout targets, controls, galleries and Format Painter.")
resetPath();duplicateAll=true;optionTap();letters("HEA")
check(finalCalls().isEmpty,"ambiguous All command cannot execute")
resetPath();duplicateColumn=true;optionTap();letters("HOI")
check(finalCalls().isEmpty,"ambiguous Column hierarchy cannot execute")
resetPath();swapWindow=true;optionTap();letters("HEA")
check(finalCalls().isEmpty,"app changed during menu search")
for (key,name) in [("HEA","All"),("HEF","Formats"),("HEC","Contents"),("HOI","AutoFit Selection"),("POL","Landscape"),("PVG","View Gridlines"),("HSS","Sort Smallest to Largest"),("HFDF","Find…")] {
    resetPath();disabled=name;optionTap();letters(key)
    check(finalCalls().isEmpty,"unavailable control \(key)")
    resetPath();failItem=name;optionTap();letters(key)
    check(finalCalls()==["press "+name],"no second attempt after uncertain result \(key)")
}
resetPath();controlNames["Page Layout"]!.append("View Headings");optionTap();letters("PVH")
check(finalCalls().isEmpty,"duplicate control ignored")
print("PASS disabled, ambiguous or slow controls, duplicate intermediate menus, focus changes and no double press.")

var failures=0
func requirement(_ ok:Bool,_ label:String){
    if !ok{failures+=1}
    print(ok ? "PASS":"FAIL",label,Array(calls.prefix(7)))
}
resetPath();let esc=feed(.keyDown,53);requirement(!esc && observedAX==0,"ordinary Escape belongs to Excel")
resetPath();let ret=feed(.keyDown,36);requirement(!ret && observedAX==0,"ordinary Return has no AX waits")
resetPath();optionTap();let invalidKey=feed(.keyDown,6);requirement(invalidKey && armed && buffer.isEmpty,"an unassigned letter cannot replace a cell")
resetPath();optionTap();letters("J");let wrongDraw=feed(.keyDown,6);requirement(wrongDraw && armed && buffer=="J","a typo under Draw stays out of the sheet")
resetPath();optionTap();letters("HE");let enter=feed(.keyDown,36);requirement(enter && armed && buffer=="HE" && finalCalls().isEmpty,"Enter at Clear must not move the selection")
resetPath();corruptDelete=true;optionTap();letters("HDS");requirement(finalCalls().isEmpty,"Delete Sheet is never approximated by a longer menu item")
resetPath();duplicateInsert=true;optionTap();letters("HIR");requirement(finalCalls().isEmpty,"duplicate Insert Rows fails closed")
resetPath();loseFocusAt="All";optionTap();letters("HEA");requirement(finalCalls().isEmpty,"do not clear after focus changes during AXEnabled")
resetPath();loseFocusAt="Lock Cell";optionTap();letters("HOL");requirement(finalCalls().isEmpty,"do not lock after focus changes during AXEnabled")
print("Expect a missing Background control below. The second workbook must stay untouched.")
resetPath();windows.append(AXUIElement(name:"otherBook"));controlNames["Page Layout"]?.removeAll(where:{$0=="Background"});optionTap();letters("PG");requirement(finalCalls().isEmpty,"do not search another workbook for a missing control")
controlNames["Page Layout"]=pageControls
resetPath();delayQueue=true;optionTap();letters("P");_ = feed(.keyDown,53);_ = feed(.keyDown,53);flushQueued();requirement(calls.isEmpty,"cancel pending tab requests")
resetPath();delayQueue=true;optionTap();letters("HEA");_ = feed(.keyDown,53);flushQueued();requirement(!calls.contains("press All"),"Escape cancels a queued clear before it executes")
resetPath();delayQueue=true;optionTap();letters("HEA");NSWorkspace.shared.frontmostApplication=FakeFront(bundleIdentifier:"com.microsoft.Word")
_ = feed(.keyDown,4)
NSWorkspace.shared.frontmostApplication=FakeFront(bundleIdentifier:"com.microsoft.Excel");flushQueued();requirement(!calls.contains("press All"),"switch away and back invalidates pending commands")
resetPath();optionTap();letters("HE");_ = feed(.keyDown,0,[.maskCommand]);requirement(!armed && finalCalls().isEmpty,"Command-A never completes Clear All")


resetPath();optionTap();letters("HE");selectedWorkbook="otherBook";letters("A")
requirement(finalCalls().isEmpty,"a different workbook in the same process cannot inherit Clear All")
resetPath();windows.append(AXUIElement(name:"modal"));optionTap();letters("HEA")
requirement(calls.isEmpty,"modal sheets block spreadsheet edits")
resetPath();editingActive=true;optionTap();letters("HEA")
requirement(calls.isEmpty,"never accept, cancel, or clear a pending formula")
resetPath();delayQueue=true;optionTap();letters("HEA");_ = feed(.keyDown,124);flushQueued()
requirement(calls.isEmpty,"navigation cancels a queued edit")
resetPath();delayQueue=true;optionTap();letters("HEA");cancelPendingCommands();flushQueued()
requirement(calls.isEmpty,"a mouse cancellation invalidates all pending actions")
resetPath();delayQueue=true;optionTap();letters("HOI");optionTap();letters("HEA");flushQueued()
requirement(finalCalls()==["press AutoFit Selection","press All"],"two rapid complete commands run once in order")
resetPath();optionTap();letters("J")
let partial = readBadgeTargets(pid:42,currentBuffer:"J")
requirement(partial.map{$0.0}==["I"] && lastTabRequests.contains("J"),"Draw shows the remaining letter after J")
resetPath();optionTap();letters("HE");let punctuation=feed(.keyDown,24)
requirement(punctuation && buffer=="HE" && finalCalls().isEmpty,"formula punctuation stays out of cells")
resetPath();optionTap();letters("H1")
requirement(calls.contains("mock chord 11 to 42"),"key actions bind to the original Office PID")
resetPath();optionTap();letters("HDC")
requirement(finalCalls()==["press Delete Sheet Columns"] && !calls.contains(where:{$0.contains("mock chord")}),"Delete Columns never uses a selection shortcut")
resetPath();optionTap();letters("HDR")
requirement(finalCalls()==["press Delete Sheet Rows"] && !calls.contains(where:{$0.contains("mock chord")}),"Delete Rows never uses a selection shortcut")
resetPath();disabled="Delete Sheet Columns";optionTap();letters("HDC")
requirement(finalCalls().isEmpty,"disabled column deletion has no fallback")
resetPath();optionTap();letters("HE");editingActive=true;letters("A")
requirement(finalCalls().isEmpty,"a formula opened while reading hints blocks Clear All")
resetPath();optionTap();letters("HE");sheetOpen=true;letters("A")
requirement(finalCalls().isEmpty,"a sheet attached during the shortcut blocks Clear All")
resetPath();sheetAt="All";optionTap();letters("HEA")
requirement(finalCalls().isEmpty,"a sheet appearing during the enabled check blocks Clear All")
resetPath();delayQueue=true;optionTap();letters("HEA");let returnPassed = !feed(.keyDown,36);flushQueued()
requirement(returnPassed && calls.isEmpty,"Return moves on and cancels pending edits")
resetPath();delayQueue=true;optionTap();letters("HEA");let textPassed = !feed(.keyDown,7);flushQueued()
requirement(textPassed && calls.isEmpty,"ordinary typing cancels pending edits")
resetPath();menuOptions["Delete"]!.append("Delete Sheet Rows");optionTap();letters("HDR")
requirement(finalCalls().isEmpty,"duplicate Delete Sheet Rows fails closed")
menuOptions["Delete"]!.removeLast()
resetPath();unsuccessful="Delete Sheet Columns";optionTap();letters("HDC")
requirement(finalCalls()==["press Delete Sheet Columns"],"never retry a rejected destructive press")
requirement(!popupWindowMatches("Conditional Formatting", "Format") && !popupWindowMatches("Clear Rules","Clear") && popupWindowMatches("Format", "format"), "popup names use whole labels")
check(failures==0,"focus and cancellation regression suite")

'''
source=(out.parent/'Sources'/'RibbonKeys.swift').read_text()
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
assert '.post(tap:' not in source and '.forceTerminate(' not in source
assert 'func send(' not in source and 'commitCellEditIfNeeded(' not in source
assert 'pressAX("Delete > Delete Sheet Rows")' in commands and 'pressAX("Delete > Delete Sheet Columns")' in commands
actionMap=commands
test=(base+frag('let autoFitColumnPath =','// Windows shortcuts')+actionMap+state
      +frag('let targetApps:','// MARK: - Accessibility Helpers')
      +frag('let tabKeyTips:', 'final class ShortcutHintButton:')
      +frag('func activeStandardWindow(', 'func hasShowPopover(')
      +frag('func ribbonDropdownChild(', '@discardableResult\nfunc openRibbonPopover(')
      +frag('func hasExcelKeyTips(', 'func focusFirstGalleryItemIfNeeded(')
      +frag('@discardableResult\nfunc openRibbonMenu(', 'func focusRibbonControl(')
      +frag('func entries(', 'func activeStandardWindow(')
      +frag('func focusRibbonControl(', 'func postKeyToPid(')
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
      +frag('private final class CommandEpoch {', '// MARK: - Main & Menu Bar AppDelegate')+tests)
assert 'import Cocoa' not in test and 'import ApplicationServices' not in test and '.post(' not in test and '.tapCreate(' not in test and 'NSApplication.shared' not in test
temp=TemporaryDirectory(prefix='RibbonKeys-tests.')
model=Path(temp.name)/'repaired-model.swift'
model.write_text(test)
result=subprocess.run(['/usr/bin/swift','-warnings-as-errors',str(model)],capture_output=True,text=True)
temp.cleanup()
print(result.stdout, result.stderr[:4000])
sys.exit(result.returncode)
