"""Pure Swift model for input under stalled Office calls. No events leave the process."""
from pathlib import Path
import subprocess, tempfile, sys, runpy
fixture=Path(__file__).resolve().with_name("test-ribbon-shortcuts.py")
d=runpy.run_path(str(fixture))
assert d["test"].endswith(d["tests"])
model=d["test"][:-len(d["tests"])]
model+=d["tests"][:d["tests"].index("func pump()")]
anchor="func attr(_ app:AXUIElement,_ a:String)->Any? {"
assert model.count(anchor)==1
assert model.count("let actionQueue=SyncQueue()")==1
model=model.replace("let actionQueue=SyncQueue()", 'let actionQueue=DispatchQueue(label:"test.office-stall")')
model=model.replace(anchor,r'''
let blocked=DispatchSemaphore(value:0)
let gate=DispatchSemaphore(value:0)
var mustBlock=false
var axReads=0
'''+anchor+r'''
    precondition(!Thread.isMainThread,"Accessibility on the input path")
    axReads+=1
    if mustBlock {
        mustBlock=false
        blocked.signal()
        precondition(gate.wait(timeout:.now()+6) == .success, "input waited for Office")
    }''')
model=model.replace('func AXUIElementCreateApplication(_ pid:pid_t)->AXUIElement { AXUIElement(name:"mock") }',
    'func AXUIElementCreateApplication(_ pid:pid_t)->AXUIElement { precondition(!Thread.isMainThread); return AXUIElement(name:"mock") }')
model+=r'''
check(!feed(.keyDown,36) && !feed(.keyDown,76),"idle Return and keypad Enter")
check(axReads==0,"no idle AX")
func delayOffice() {
    actionQueue.sync{mustBlock=true}
    optionTap()
    check(feed(.keyDown,4), "Home")
    check(blocked.wait(timeout:.now()+3) == .success,"worker entered mock Office")
    check(feed(.keyDown,14) && feed(.keyDown,0) && !armed,"queue Clear All")
}
func releaseOffice() {
    gate.signal()
    actionQueue.sync{}
    check(calls.isEmpty,"no delayed action after cancellation or timeout")
}
delayOffice()
let before=DispatchTime.now().uptimeNanoseconds
let stream:[Int64]=[53,36,76,123,124,125,126,48,0,4]
for i in 0..<10000 {check(!feed(.keyDown,stream[i%stream.count]),"ordinary key passes")}
optionTap();check(feed(.keyDown,13) && feed(.keyDown,13) && feed(.keyDown,18),"Switch Windows prefix")
check(!feed(.keyDown,124) && !armed,"abort window change")
let elapsed=DispatchTime.now().uptimeNanoseconds-before
check(elapsed<500_000_000,"input is independent of Office")
releaseOffice()
print("PASS 10,000 ordinary key events passed in",Double(elapsed)/1e6,"ms with an Office call still blocked. No stale Clear or Switch Windows.")
delayOffice()
check(!feed(.tapDisabledByTimeout,0) && reenabled && !armed, "tap disabled during pending action")
releaseOffice()
delayOffice()
resetKeyboardState()
releaseOffice()
delayOffice()
Thread.sleep(forTimeInterval:2.20)
releaseOffice()
print("PASS tap disable, mouse reset, stale Office request expiry")
optionTap()
check(feed(.keyDown,4) && feed(.keyDown,31) && feed(.keyDown,34),"fresh AutoFit")
actionQueue.sync{}
check(calls==["tab Home","press AutoFit Selection"],"single successful AutoFit after recovery")
print("PASS fresh HOI after recovery")
resetKeyboardState()
calls=[]
FakeOffice.enabled=true
for host in OfficeHost.allCases {
    NSWorkspace.shared.frontmostApplication=FakeFront(bundleIdentifier:host.rawValue)
    actionQueue.sync{mustBlock=true}
    optionTap()
    check(blocked.wait(timeout:.now()+3) == .success,"worker entered "+host.name)
    check(feed(.keyDown,4) && feed(.keyDown,5) && feed(.keyDown,0),"fast keys while worker is blocked")
    check(feed(.keyDown,53) && !armed,"Escape while waiting for "+host.name)
    for i in 0..<2500 {check(!feed(.keyDown,stream[i%stream.count]),"normal key after Escape")}
    releaseOffice()
    RunLoop.main.run(until:Date().addingTimeInterval(0.025))
    check(!armed && FakeOffice.visits.isEmpty && testPages.isEmpty,"no stale menu or action for "+host.name)
}
print("PASS Office worker blocked in four hosts, early Escape, 10,000 further normal events and no late menu")
'''
with tempfile.TemporaryDirectory() as t:
    f=Path(t)/'input.swift'
    f.write_text(model)
    p=subprocess.run(['/usr/bin/swift','-warnings-as-errors',str(f)],capture_output=True,text=True,timeout=45)
    print(p.stdout, p.stderr[:1600])
    sys.exit(p.returncode)
