"""Exercise actual Office dispatch and cancellation guards against inert window doubles."""
from pathlib import Path
import subprocess, tempfile
source=(Path(__file__).resolve().parent.parent/'AltKeysLite.swift').read_text()
def fragment(a,b):
    i=source.index(a)
    return source[i:source.index(b,i)]
def fn(a): return fragment(a,'\n}')+'\n}\n'
model=r'''
import Foundation
struct Window { var processIdentifier:pid_t=42 }
struct NSWorkspace {static var shared=NSWorkspace();var frontmostApplication:Window?=Window()}
struct SyncQueue {func async(_ body:()->Void) {body()}}
let actionQueue=SyncQueue()
typealias AXUIElement=String
typealias CFString=String
typealias CFTypeRef=Any
enum AXError {case success,attributeUnsupported,cannotComplete,invalidUIElement}
func CFEqual(_ a:String,_ b:String)->Bool{a==b}
func CFGetTypeID(_ a:Any)->Int{a is String ? 1 : 0}
func AXUIElementGetTypeID()->Int{1}
func AXUIElementCreateApplication(_ pid:pid_t)->String{"app"}
let kAXWindowsAttribute="wins",kAXFocusedWindowAttribute="focused",kAXMainWindowAttribute="main",kAXMainAttribute="isMain",kAXChildrenAttribute="children",kAXRoleAttribute="role",kAXSubroleAttribute="subrole",kAXDescriptionAttribute="description",kAXTitleAttribute="title",kAXEnabledAttribute="enabled"
var windows=["bookA","bookB"], focus:String?="bookA", editing=false, sheet=false
var calls=[String](), reads=0
var badRead:AXError?=nil,badAction:AXError?=nil
func AXUIElementCopyAttributeValue(_ e:String,_ n:String,_ out:inout Any?)->AXError {
    reads+=1
    if let err=badRead {badRead=nil;return err}
    switch n {
    case "wins":out=windows
    case "focused":out=focus
    case "subrole":out=e.hasPrefix("book") ? "AXStandardWindow":"AXDialog"
    case "children":out=sheet ? ["ok","sheet"]:["ok"]
    case "role":out=e=="sheet" ? "AXSheet":"AXButton"
    case "description":out="Enter Formula"
    case "enabled":out=editing
    default:return .attributeUnsupported
    }
    return .success
}
func AXUIElementPerformAction(_ item:String,_ name:String)->AXError {
    calls.append(name+" "+item)
    return badAction ?? .success
}
func AXUIElementSetAttributeValue(_ item:String,_ name:String,_ v:Any)->AXError {
    calls.append(name+" "+item)
    return .success
}
'''+fragment('private final class Cancellation {','func frameOf(')+fn('func activeStandardWindow(')+fn('func hasBlockingEditor(')+r'''
func check(_ result:@autoclosure ()->Bool, _ title:String){
    if !result(){print("FAIL",title,calls,reads);exit(1)}
}
func fresh(){
    cancelCommands();calls=[];reads=0;badRead=nil;badAction=nil
    windows=["bookA","bookB"];focus="bookA";editing=false;sheet=false
    NSWorkspace.shared.frontmostApplication=Window()
}
func commands(){
    performOfficeAction("Clear","press")
    setOfficeAttribute("Grid","focus",true)
}
fresh();commands();check(calls.isEmpty,"outside queue")
fresh();enqueueOffice(42){commands()};check(calls==["press Clear","focus Grid"],"ordinary dispatch")
fresh();enqueueOffice(42){focus="bookB";commands()};check(calls.isEmpty,"window changed after dispatch")
fresh();enqueueOffice(42){NSWorkspace.shared.frontmostApplication=Window(processIdentifier:99);commands()};check(calls.isEmpty,"pid changed during dispatch")
fresh();enqueueOffice(42){NSWorkspace.shared.frontmostApplication=nil;commands()};check(calls.isEmpty,"no foreground")
fresh();enqueueOffice(42){currentTurn.cancellation.cancel();commands()};check(calls.isEmpty,"ordinary typing cancelled")
fresh();currentTurn.update("HE");enqueueOffice(42,prefix:"HE"){currentTurn.update("H");commands()};check(calls.isEmpty,"back one level")
fresh();currentTurn.update("HE");enqueueOffice(42,prefix:"HE"){currentTurn.update("HEA");commands()};check(calls.count==2,"valid continuation")
fresh();editing=true;enqueueOffice(42){commands()};check(calls.isEmpty,"active formula editor")
fresh();enqueueOffice(42){sheet=true;commands()};check(calls.isEmpty,"modal sheet")
fresh();windows.append("dialog");enqueueOffice(42){commands()};check(calls.isEmpty,"dialog")
fresh();focus=nil;enqueueOffice(42){commands()};check(calls.isEmpty,"ambiguous workbooks")
fresh();focus=nil;windows=["bookA"];enqueueOffice(42){commands()};check(calls.count==2,"unambiguous workbook")
for failure in [AXError.cannotComplete,AXError.invalidUIElement] {
    fresh();badRead=failure
    enqueueOffice(42){commands()}
    check(calls.isEmpty && reads==1,"one bad read terminates request")
    fresh();badAction=failure
    enqueueOffice(42){commands();commands()}
    check(calls==["press Clear"],"never replay action after ambiguous failure")
}
fresh();enqueueOffice(42){commands()};check(calls.count==2,"fresh job after failure")
print("PASS real window, command, focus and timeout guards with two mock workbooks; no stale replay")
'''
assert all(x not in model for x in ["import Cocoa","import AppKit","import ApplicationServices","import CoreGraphics","CGEvent.","AXIsProcessTrusted"])
with tempfile.TemporaryDirectory() as t:
    f=Path(t)/'guards.swift'
    f.write_text(model)
    proc=subprocess.run(['/usr/bin/swift','-warnings-as-errors',str(f)],capture_output=True,text=True,timeout=20)
    print(proc.stdout,proc.stderr[:1200])
    raise SystemExit(proc.returncode)
