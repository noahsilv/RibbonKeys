"""Exercise the real registration state machine with fake permissions and ports."""
from pathlib import Path
import subprocess
import tempfile

src = (Path(__file__).resolve().parents[1] / "Sources" / "RibbonKeys.swift").read_text()
start = src.index("private func refreshKeyboardHandler()")
logic = src[start:src.index("class AppDelegate:", start)]
assert src.count("AXIsProcessTrustedWithOptions(") == 1
assert "menu.delegate = self" in src and "timer.tolerance" in src
assert "CGEvent.tapCreate" not in logic and "AXIsProcessTrustedWithOptions" not in logic

fake = r"""
final class Port {
    var valid = true
    var enabled = true
}
final class Label { var title = "" }
struct Status { let button: Label? = Label() }
let statusHeaderItem: Label? = Label()
let statusItem: Status? = Status()
var tap: Port?
var trusted = false
var attempts = 0
var discarded = 0
var cancelled = 0
var watchingMouse = false
var next: Port?
var optionDown = false, otherKeyUsed = false, armed = false
var optionOwner: Int?, consumedShortcutKey: Int?
func AXIsProcessTrusted() -> Bool { trusted }
func CFMachPortIsValid(_ p: Port) -> Bool { p.valid }
func CFMachPortInvalidate(_ p: Port) { discarded += 1; p.valid = false }
enum CGEvent { static func tapIsEnabled(tap: Port) -> Bool { tap.enabled } }
func installKeyboardHandler() -> Port? {
    precondition(tap == nil && !watchingMouse)
    attempts += 1
    return next
}
func startMouseMonitor() { precondition(!watchingMouse); watchingMouse = true }
func stopMouseMonitor() { precondition(watchingMouse); watchingMouse = false }
func disarm(dismissKeyTips: Bool) {
    precondition(!dismissKeyTips)
    armed = false
    cancelPendingCommands()
}
func cancelPendingCommands() { cancelled += 1 }
func shows(_ message: String) -> Bool {
    statusHeaderItem!.title.contains(message)
}
"""

checks = r"""
refreshKeyboardHandler()
precondition(attempts == 0 && shows("Accessibility"))
trusted = true
refreshKeyboardHandler()
precondition(attempts == 1 && tap == nil && shows("retrying"))
next = Port()
next!.enabled = false
refreshKeyboardHandler()
precondition(attempts == 2 && discarded == 1 && tap == nil && !watchingMouse && shows("retrying"))
next = Port()
refreshKeyboardHandler()
precondition(attempts == 3 && tap === next && watchingMouse && shows("Active"))
for _ in 1...100 { refreshKeyboardHandler() }
precondition(attempts == 3 && discarded == 1 && cancelled == 0)
armed = true
otherKeyUsed = true
consumedShortcutKey = 4
optionDown = true
optionOwner = 42
tap!.valid = false
next = Port()
refreshKeyboardHandler()
precondition(tap === next && attempts == 4 && discarded == 2 && watchingMouse)
precondition(!armed && !optionDown && !otherKeyUsed && optionOwner == nil && consumedShortcutKey == nil && cancelled == 1)
tap!.enabled = false
next = nil
refreshKeyboardHandler()
precondition(tap == nil && attempts == 5 && discarded == 3 && !watchingMouse && shows("retrying"))
next = Port()
refreshKeyboardHandler()
precondition(tap === next && attempts == 6 && watchingMouse && shows("Active"))
trusted = false
refreshKeyboardHandler()
precondition(tap == nil && attempts == 6 && discarded == 4 && !watchingMouse && shows("Accessibility"))
trusted = true
next = Port()
refreshKeyboardHandler()
precondition(tap === next && attempts == 7 && watchingMouse && shows("Active"))
print("PASS registration, disabled or invalid port, recovery, trust changes, cancellation and 100 duplicate checks")
"""

with tempfile.TemporaryDirectory(prefix="RibbonKeys-handler-") as work:
    model = Path(work) / "handler.swift"
    model.write_text(fake + logic + checks)
    subprocess.run(["/usr/bin/swift", "-warnings-as-errors", str(model)], check=True)
