"""Real Foundation input loop and registration policy, with inert tap doubles only."""
from pathlib import Path
import subprocess,tempfile
s=(Path(__file__).resolve().parent.parent/'AltKeysLite.swift').read_text()
def between(a,b):
    i=s.index(a)
    return s[i:s.index(b,i)]
hosts=(Path(__file__).resolve().parent.parent/'OfficeKeys.swift').read_text()
core=hosts[hosts.index("enum OfficeHost:"):hosts.index("struct OfficeItem")]+between('private struct OfficeTarget', 'private let altKeysEventTag')+between('private var monitoredTarget','private func updateHeader')+between('private func releaseKeyboard()', 'private func requestRecheck()')
gate = between('        if let front = target, front.bundleIdentifier == OfficeHost.outlook.rawValue', '        watchOutlook(nil)')
assert gate.index("prepareForComposeCheck(front, windowChanged: false)") < gate.index("actionQueue.async")
assert 'self.eligibility == revision' in gate and 'watchOutlook(front)' in gate
assert 'kAXFocusedWindowChangedNotification' in s
assert 'prepareForComposeCheck(target, windowChanged: true)' in s
assert 'CGEvent.tapCreate(' not in s
assert 'CGEvent.tapCreateForPid(' in core
assert 'tapCreate(' not in core and 'import ' not in core
model=r'''
import Foundation
import CoreFoundation
var active=0, total=0, resets=0, fail=false, noSource=false, rejectEnable=false
var last=""
func resetKeyboardState(){ resets+=1 }
func updateHeader(_ s:String){last=s}
enum CGEventType: Int {case keyDown=10,flagsChanged=12}
typealias CGEventMask=UInt64
enum Placement {case headInsertEventTap}
enum Options {case defaultTap}
final class FakePort {
    var valid=true
    var enabled=false
    let pid:pid_t
    init(_ pid:pid_t){self.pid=pid;active+=1;total+=1;precondition(active==1)}
}
var tap:FakePort?
let callback=0
enum CGEvent {
    static func tapCreateForPid(pid:pid_t,place:Placement,options:Options,eventsOfInterest:CGEventMask,callback:Int,userInfo:Int?)->FakePort? {
        precondition(!Thread.isMainThread && eventsOfInterest==0x1400)
        return fail ? nil : FakePort(pid)
    }
    static func tapEnable(tap:FakePort, enable:Bool){ tap.enabled=enable && !rejectEnable }
    static func tapIsEnabled(tap:FakePort)->Bool {tap.enabled}
}
func CFMachPortInvalidate(_ p:FakePort){precondition(p.valid);p.valid=false;active-=1}
func CFMachPortIsValid(_ p:FakePort)->Bool{p.valid}
func CFMachPortCreateRunLoopSource(_ a:CFAllocator?,_ p:FakePort,_ order:Int)->FakePort? { noSource ? nil : p }
func CFRunLoopAddSource(_ loop:CFRunLoop?,_ fake:FakePort,_ mode:CFRunLoopMode) {
    precondition(CFRunLoopGetCurrent() === inputLoop)
}
'''+core+r'''
let done=DispatchSemaphore(value:0)
var ready=false
startInputLoop {ready=true}
let end=Date().addingTimeInterval(3)
while !ready && Date()<end{RunLoop.main.run(until:Date().addingTimeInterval(0.01))}
precondition(ready)
onKeyboard {
    precondition(!Thread.isMainThread)
    let excel=OfficeTarget(processIdentifier:111,bundleIdentifier:"com.microsoft.Excel")
    let next=OfficeTarget(processIdentifier:112,bundleIdentifier:"com.microsoft.Excel")
    let ppt=OfficeTarget(processIdentifier:113,bundleIdentifier:"com.microsoft.Powerpoint")
    func apply(_ t:OfficeTarget?,_ trust:Bool=true,_ competing:Bool=false){reconcileKeyboard(t,trusted:trust,competing:competing)}
    apply(nil);precondition(tap==nil && last.contains("Ready"))
    apply(excel,false);precondition(tap==nil && last.contains("Accessibility"))
    apply(excel,true,true);precondition(tap==nil && last.contains("Paused"))
    fail=true;apply(excel);fail=false;precondition(tap==nil && active==0)
    noSource=true;apply(excel);noSource=false;precondition(tap==nil && active==0)
    rejectEnable=true;apply(excel);rejectEnable=false;precondition(tap==nil && active==0)
    apply(excel);precondition(tap?.pid==111 && last.contains("Active") && active==1)
    let snapshot=total
    for _ in 0..<1000 {apply(excel)}
    precondition(total==snapshot && active==1)
    tap?.enabled=false
    apply(excel)
    precondition(total==snapshot+1 && resets==1 && tap?.enabled==true)
    apply(next);precondition(tap?.pid==112 && resets==2 && active==1)
    apply(nil);precondition(tap==nil && active==0)
    apply(ppt);precondition(tap?.pid==113 && last.contains("PowerPoint"))
    for (i,host) in OfficeHost.allCases.enumerated() {
        let t=OfficeTarget(processIdentifier:pid_t(210+i),bundleIdentifier:host.rawValue)
        apply(t); precondition(tap?.pid==t.processIdentifier && last.contains(host.name) && active==1)
    }
    apply(ppt,false);precondition(tap==nil && active==0)
    apply(next);apply(next,true,true);precondition(tap==nil && active==0)
    let word=OfficeTarget(processIdentifier:211,bundleIdentifier:OfficeHost.word.rawValue)
    let outlook=OfficeTarget(processIdentifier:212,bundleIdentifier:OfficeHost.outlook.rawValue)
    let began=DispatchSemaphore(value:0),unblock=DispatchSemaphore(value:0),finished=DispatchSemaphore(value:0)
    apply(word)
    let oldWord=tap, beforeCheck=resets
    // Hold an eligibility read open across a complete round-trip.
    DispatchQueue(label:"mock.compose.verification").async {
        began.signal()
        precondition(unblock.wait(timeout:.now()+2) == .success)
        finished.signal()
    }
    precondition(began.wait(timeout:.now()+1) == .success)
    prepareForComposeCheck(outlook,windowChanged:false)
    precondition(active==0 && keyboardTarget()==nil && oldWord?.valid==false && resets==beforeCheck+1)
    apply(word)
    precondition(active==1 && tap?.pid==211 && tap !== oldWord)
    unblock.signal()
    precondition(finished.wait(timeout:.now()+1) == .success)
    apply(outlook)
    let oldCompose=tap, beforeSwitch=resets
    prepareForComposeCheck(outlook,windowChanged:false)
    precondition(tap===oldCompose && resets==beforeSwitch,"stable compose retains a pending sequence")
    prepareForComposeCheck(outlook,windowChanged:true)
    precondition(tap==nil && active==0 && resets==beforeSwitch+1 && oldCompose?.valid==false)
    print("PASS Word to pending Outlook to Word, stable Outlook polling and same-PID focus invalidation")
    for _ in 0..<100 {apply(excel);apply(nil);apply(next);apply(nil)}
    precondition(active==0 && tap==nil && keyboardTarget()==nil)
    done.signal()
}
precondition(done.wait(timeout:.now()+2) == .success,"input loop stalled while main thread was blocked")
print("PASS dedicated input loop, tap failures, permissions, competing helper, timeouts, Excel restart, 100 launch cycles and 1,000 refreshes without duplicates")
'''
assert 'import Cocoa' not in model and 'import AppKit' not in model and 'import CoreGraphics' not in model
with tempfile.TemporaryDirectory() as t:
    f=Path(t)/'loop.swift'
    f.write_text(model)
    proc=subprocess.run(['/usr/bin/swift','-warnings-as-errors',str(f)],capture_output=True,text=True,timeout=25)
    print(proc.stdout,proc.stderr[:1600])
    raise SystemExit(proc.returncode)
