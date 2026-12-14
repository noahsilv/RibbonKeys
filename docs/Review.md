# Reviewing and testing RibbonKeys

RibbonKeys has two jobs that are worth testing separately. It must recognize a sequence without leaking letters into the selected cell. Then it must direct the action to the right Office control exactly once.

## What changed in the review

| Risk | How the code handles it |
| --- | --- |
| Slow typing at a visible list | The list waits for a choice or dismissal. A sequence with no visible hints expires after 20 seconds. |
| A late ribbon scan paints old letters | Each scan checks its original prefix, time and frontmost process before drawing. The ribbon uses one transparent panel. |
| A typo replaces a cell, or Return moves the selection at Clear | The keyboard handler consumes invalid printable choices. Unused Return and Escape pass through when the helper is idle. |
| Clear All runs after cancellation | Queued commands share a cancellation token. Typing, navigation, a click, Escape or leaving the app can invalidate pending work. Each new sequence tracks its own input and workbook window. |
| A dialog appears or a formula starts while a user reads | The action queue checks the foreground process, window identity and exposed sheet or formula controls before it acts. The helper never presses the formula editor’s Enter or Cancel button. |
| AutoFit activates Lock Cell or the formula bar | `H O I` resolves **Format → Column → AutoFit Selection** through the Excel menu bar. `H O L` is a separate command. AutoFit skips focus restoration. |
| A missing menu item resolves to a similar command | Menu-bar paths require a single exact match at every level. The code normalizes the ellipsis. Popup names match whole labels. A missing target in one workbook does not trigger a search of another workbook’s ribbon. |
| Repeated edits when Excel responds slowly | The helper may retry a lookup while a menu opens. Once it sends the requested press, the lookup loop stops, even if the reply is uncertain. Row and column deletion use explicit items in the Delete menu. |
| The menu says Active despite a failed registration | Both a valid port and an enabled keyboard handler are required. The helper checks again on menu open and periodically. Losing a handler clears pending input and removes the old mouse monitor. |

## Run the suite

Use macOS, Xcode Command Line Tools and the system Python 3. From the project root run `make test`, then `make app`. No live workbook or Accessibility permission is needed for these checks. Allow time for two real 20-second waits in the shortcut tests.

| Test | What it checks |
| --- | --- |
| [Handler registration](../Tests/test-handler.py) | Simulated permission changes, failed creation, invalid and disabled handlers, recovery and 100 repeated health checks without duplicate registration. |
| [Shortcut routing](../Tests/test-ribbon-shortcuts.py) | The callback traverses every binding with execution muted. Separate cases cover fast and slow AutoFit, held Option, aliases, repeated keys, visible and invisible timeouts, and Word pass-through. |
| [Action dispatch](../Tests/test-ribbon-actions.py) | In-memory Office controls receive 81 actionable menu choices across 14 lists. Checks include nested and floating menus, 17 Page Layout targets and 34 focused cases covering cancellation, edits, disabled controls, duplicate labels and related edge cases. |
| [Menu controls](../Tests/test-helper-controls.py) | All 196 ordered list transitions, 2,296 row callbacks, 9,184 hit tests and 2,354 checks of inactive rows. |
| [Ribbon drawing](../Tests/test-ribbon-drawing.py) | 459 badge positions across three simulated display layouts, including a monitor to the left and one above the main display. |
| [Symbols](../Tests/test-menu-symbols.py) | Offscreen AppKit drawings in light and dark mode for 82 rows, including a nested list. Missing Office images fall back to locally drawn symbols. Generated previews are ignored by Git. |
| [Packaging](../Tests/test-package.py) | Fake certificates and simulated Apple responses check missing credentials, mismatched teams, acceptance and rejection. Changed payloads and unexpected symlinks are rejected. |
| [Reference](../Scripts/Shortcuts.py) | `--check` rejects duplicate bindings and a shortcut reference that no longer matches the action table. |

The tests extract Swift code from [the app](../Sources/RibbonKeys.swift) and substitute data-only stand-ins for keyboard events and Office controls. The drawing checks also use offscreen rendering. None of these tests install or launch a keyboard handler. An expected diagnostic for a missing Background control checks that a second workbook is left alone.

Run `make package` to [inspect both local downloads](Distribution.md#build-both-formats) without installing them. This is a separate check from the simulated signing tests.

## Manual smoke test

Use an unsaved, disposable Excel workbook. Close other shortcut helpers first. Make sure the **⌥** menu says **Active**. Tap and release Option before each sequence.

1. Put a long label in A1 and **Keep** in A2. Select A1 once. Type **H O**, wait six seconds and check the **I** icon and title. Press **I**. Column A should widen with A1 selected. Right Arrow should move to B1.
2. Select A1. Type **H E**, pause and press **Esc** until hints close. A1 and A2 should be unchanged. Repeat **H E**. Press **A** only if the list says **Clear All**. A1 should clear and A2 should still contain **Keep**.
3. Type **P**. Look for KeyTips on Page Layout, including different labels for screen and print gridlines. Cancel with Option. Try **J I** for Draw.
4. With a test cell selected, type **H O** and click **AutoFit Column Width**. The list should close after the click. Repeat the sequence quickly from the keyboard.
5. With the Clear list open, switch away from Excel and return. The prior list should be gone. Close the test workbook without saving.

## What still needs live verification

A successful build or simulated routing check cannot verify a physical Option tap, the exact controls in a particular Office release or the result of every command. In particular, check that the Delete menu on your version exposes **Delete Sheet Rows** and **Delete Sheet Columns** before relying on these bindings. A disabled or missing item may leave the command unavailable.

Excel can change the selection within one workbook without exposing a new window. RibbonKeys cannot undo an action already accepted by Excel. Test on disposable data first. PowerPoint support remains experimental. Word’s built-in KeyTips are independent of this app.

When reporting a problem, include the macOS and Office versions, ribbon language, key sequence, which hints appeared and whether you paused or held Option. Reproduce it in a blank file to keep private workbook content out of reports.
