"""Exercise the production menu lifecycle with an in-memory status bar only."""
from pathlib import Path
import subprocess
import tempfile

s = (Path(__file__).resolve().parent.parent/'AltKeysLite.swift').read_text()


def block(first, stop):
    i = s.index(first)
    return s[i:s.index(stop,i)]


assert s.count('NSStatusBar.system.statusItem(')==1
assert 'NSWorkspace.didActivateApplicationNotification' in s
assert 'NSWorkspace.activeSpaceDidChangeNotification' in s
assert 'NSWorkspace.willSleepNotification' in s
assert 'menu.delegate = self' in s
assert s.index('syncStatusItem(frontID:target?.bundleIdentifier)') < s.index('if let front = target, front.bundleIdentifier == OfficeHost.outlook.rawValue')
model = r'''
import Foundation
final class NSMenu {}
final class Button { var title="", toolTip="" }
final class NSStatusItem {
    static let variableLength = 1
    var button:Button? = Button()
    var menu:NSMenu?
    var isVisible=true
}
final class NSStatusBar {
    static let system = NSStatusBar()
    var created = 0
    func statusItem(withLength _: Int) -> NSStatusItem {
        created += 1
        return NSStatusItem()
    }
}
struct Application {
    var bundleIdentifier:String?
    var isHidden=false
    var isTerminated=false
    let processIdentifier:pid_t=123
}
struct NSWorkspace {
    static var shared=NSWorkspace()
    var frontmostApplication:Application?
}
var statusItem:NSStatusItem!
var inputLoop:Int?=1
''' + block("let targetApps:", "let tabNames =") + block("private struct OfficeTarget","private let altKeysEventTag") + r'''
final class Delegate {
    var suspended=false
''' + block("    private let shortcutMenu =", "    @objc func refreshKeyboard()") + r'''
    func refreshKeyboard() {
        guard inputLoop != nil else {return}
        let workspace=NSWorkspace.shared
''' + block("        let front = workspace.frontmostApplication\n        var target: OfficeTarget?", "        if let id = target?.bundleIdentifier, let host = OfficeHost") + r'''
    }
}
let controller=Delegate()
func front(_ id:String?,_ expected:Bool,hidden:Bool=false,terminated:Bool=false) {
    NSWorkspace.shared.frontmostApplication = id.map { Application(bundleIdentifier:$0,isHidden:hidden,isTerminated:terminated) }
    controller.refreshKeyboard()
    precondition((statusItem?.isVisible ?? false)==expected,"Unexpected visibility for "+(id ?? "none"))
}
let finder="com.apple.finder"
let office=["com.microsoft.Excel","com.microsoft.Word","com.microsoft.Powerpoint","com.microsoft.onenote.mac","com.microsoft.Outlook"]
front(nil,false);front(finder,false);front("com.microsoft.teams2",false)
precondition(NSStatusBar.system.created==0,"should not flash on startup")
for _ in 0..<200 {
    for id in office {
        front(id,true)
        precondition(statusItem?.button?.title=="⌥" && statusItem.menu != nil)
        statusItem?.button?.title="⌥ H"
        front(id,true)
        precondition(statusItem?.button?.title=="⌥ H","refresh clobbered a live sequence")
        front(finder,false)
    }
}
front(office[1],true);front(office[1],false,hidden:true)
front(office[2],true);front(office[2],false,terminated:true)
front(office[0],true)
let menu = statusItem.menu!
controller.menuWillOpen(menu)
front(finder,true)
controller.menuDidClose(menu)
RunLoop.main.run(until:Date().addingTimeInterval(0.03))
precondition(!statusItem.isVisible)
front(office[4],true)
controller.suspended=true
front(office[4],false)
controller.suspended=false
front(office[3],true)
front(office[2],true)
precondition(statusItem.menu === menu && NSStatusBar.system.created==1,"duplicate icon")
front(nil,false)
print("PASS foreground visibility for Excel, Word, PowerPoint, OneNote and Outlook")
print("PASS no pre-Office icon, 1,000 switches with one item, open menu, sleep, hidden app, termination and wake")
'''
assert all(token not in model for token in ('import Cocoa','import AppKit','CGEvent','AXUIElement'))
with tempfile.TemporaryDirectory(prefix='AltKeysLite-status.') as tmp:
    src=Path(tmp)/'main.swift'
    src.write_text(model)
    subprocess.run(['/usr/bin/swift','-warnings-as-errors',str(src)],check=True,timeout=35)
