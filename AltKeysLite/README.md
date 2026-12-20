# AltKeysLite for Mac

**Office preview 1.1.1** · Apple silicon · macOS 13 or later · English Office ribbons

[Download PKG](https://github.com/noahsilv/RibbonKeys/releases/download/altkeyslite-v1.1.1/AltKeysLite-1.1.1-user.pkg) · [Download DMG](https://github.com/noahsilv/RibbonKeys/releases/download/altkeyslite-v1.1.1/AltKeysLite-1.1.1-user.dmg) · [Release notes](https://github.com/noahsilv/RibbonKeys/releases/tag/altkeyslite-v1.1.1)

In 1.1.1, pressing a new Option combination while Excel hints are open cancels the shortcut and passes the combination to Excel. You can still hold Option as you start a tab shortcut. Holding Backspace, Esc, Return or keypad Enter after closing a hint no longer passes repeats through to the workbook.

Tap and release <kbd>⌥ Option</kbd> in Office, then press the letters one at a time. Pause to read the icons. For example, select three PowerPoint shapes and type **H G A L** to line up their left edges. In Word, **H K 5** selects 1.5 line spacing.

The **⌥** menu appears while PowerPoint, Word, Excel, OneNote or Outlook is in front. Switching away hides it and releases the keyboard handler. In Outlook, shortcuts require a recognized separate compose window. The app stays running so it can reconnect when Office returns.

**Choose one helper.** This preview installs as AltKeysLite and updates an existing copy of that app. Quit [RibbonKeys](../README.md) before starting AltKeysLite. Run only one shortcut helper at a time.

**What was checked.** Tests traversed 593 Excel bindings and exercised 478 Word and PowerPoint ribbon positions with simulated input, including 111 variable gallery entries represented by placeholders. These checks did not send a physical Option press. Outlook compose was tested in simulation only. See [test coverage](tests/README.md).

## Find a shortcut

Download [the offline guide](https://github.com/noahsilv/RibbonKeys/releases/download/altkeyslite-v1.1.1/AltKeysLite-Shortcuts.html) and open the HTML file in a browser. Choose PowerPoint or Word, then search by name or letters such as `H G A`. The guide includes 193 labeled PowerPoint positions and 174 in Word, plus favorite menu choices. When the letters depend on the visible ribbon, it tells you to follow the hint. [View the guide source](docs/AltKeysLite-Shortcuts.html).

## Align PowerPoint objects

Select two or more shapes on a test slide. Select their borders so you are moving entire objects. **Tap and release Option**, press **H** for Home, **G** for Arrange and **A** for Align. Pause to read the icon list. Pick a letter, or use ↑ and ↓ followed by Return.

| After `H G A` | What it does |
| --- | --- |
| `L` · `C` · `R` | Align the left edges, horizontal centers or right edges |
| `T` · `M` · `B` | Align the top edges, vertical centers or bottom edges |
| `H` · `V` | Distribute horizontally or vertically. Use at least three objects. |
| `O` · `A` | Choose **Align Selected Objects** or **Align to Slide**. Run the alignment sequence again to move the objects. |

The helper resolves **Arrange → Align or Distribute** in PowerPoint’s menu bar. This avoids the similarly named text alignment buttons. The menu shows the current mode when PowerPoint supplies a checkmark. You can also enter **J D A A** for Shape Format or **J P A A** for Picture Format when that tab is visible. Try **H L** for the slide layout gallery.

| After `H G` | Object command |
| --- | --- |
| `F` · `B` | Bring forward or send backward one layer |
| `R` · `K` | Bring to front or send to back |
| `O` then `L` · `R` · `H` · `V` | Rotate left or right, or flip horizontally or vertically |
| `G` · `U` · `E` | Group, ungroup or regroup |
| `P` | Open the Selection Pane |
| `W` · `D` | Reorder Objects or Reorder Overlapping Objects when available on Mac |

## Finding a button without a badge

On Word and PowerPoint ribbons, look for a companion list below the letters. It includes named controls that would overlap another hint or fall outside the visible ribbon. Type the first letter of a multi-letter code to narrow the choices. Both the ribbon and list show only the remaining letters. Press ↓ to browse the matching commands in one list. If a group is collapsed, follow its group code first. For example, a Home tab with Font collapsed can show **Z F**.

The helper reserves **H X** for Cut. In Word and PowerPoint, **H A P** opens Add-ins when available. PowerPoint uses **H T** for Section and **H H T** for Text Highlight Color. **N C** opens Chart and **N A M** selects Cameo in the PowerPoint Insert tab. Some of these letters are local choices to prevent two commands competing for the same code. Follow the visible hints for repeated names and context-sensitive controls.

A field shortcut requests focus. It does not type a number or move the stepper. Mac Office can refuse focus for a particular control. These examples assume the corresponding controls are present and enabled.

| App | Keys after Option | Field |
| --- | --- | --- |
| PowerPoint | `K E` · `A D U` | Transition duration or animation duration |
| PowerPoint | `J D H` · `J D W` | Height or width on Shape Format |
| Word | `P I L` · `P I R` | Left or right paragraph indent |
| Word | `P S B` · `P S A` | Spacing before or after the paragraph |
| Word and PowerPoint | `H F F` · `H F S` | Font or font size |

## Other shortcuts

Start every row with a fresh tap and release of **Option**. Use the displayed letters if a ribbon has been customized.

| App | Keys | Result |
| --- | --- | --- |
| Excel | `H O I` | AutoFit selected columns through Format → Column → AutoFit Selection |
| Excel | `H O A` · `H O U` | AutoFit row height or choose Hide and Unhide |
| Excel | `H E` | Open Clear. **A** clears contents and formatting. Check the selection first. |
| Excel | `P` · `P V G` · `P P G` | Show Page Layout, toggle screen gridlines or toggle printed gridlines |
| Excel | `W F T` | Freeze the top row |
| Word | `H K` then `5` | Read Line and Paragraph Spacing, then set 1.5 spacing |
| Word | `H A C` · `P M` · `P O` | Center the paragraph, open Margins or open Orientation |
| OneNote | `H P` | Open Paragraph Alignment when the control is present |
| Outlook compose | `H 1` · `H 2` | Toggle bold or italic in a recognized message editor |

In the new Office menus **Esc** goes up one level, **Backspace** removes a partial letter, and a second Option tap cancels. The **0** row opens another page of a long gallery. Dimmed controls are unavailable. A longer preset description is available in the row’s tooltip. Visible choices stay up while you read. Clicking outside, switching apps, or a failed Office request can end a sequence. Normal keystrokes pass through when navigation is idle.

### Compatibility

- Office determines which controls are visible and enabled. The helper reads the current ribbon, attached lists and gallery buttons. Extra letters are assigned locally when a label lacks a unique shortcut. Contextual tabs depend on what is selected. English titles and a US-style key layout give the most predictable results.
- PowerPoint, Word and OneNote have distinct navigation paths. The helper can decline a menu if Office exposes only a default split-button action, an inaccessible gallery, a detached popup or an ambiguous control. Unnamed controls may have no safe target. Some sequences differ from Windows.
- Outlook is limited to a small set of formatting and editing controls in positively identified compose windows. It excludes mail delivery, replies, attachments, signing and account settings. The icon can report waiting for a compose window while another Outlook window is active. The helper checks whether a recipient or subject header can be edited without reading the value. It watches for focused-window changes while Outlook is in front. Inline replies, localized layouts and editors without recognized controls may be unavailable.
- The helper reads local Office artwork when available and uses system symbols as fallbacks. The installer contains no Microsoft artwork. It keeps no keystroke log and has no service or account dependency.

## Privacy and permissions

Accessibility lets AltKeysLite inspect Office window titles, controls and menu labels, and invoke actions. Its keyboard handler listens for key presses and modifier changes in the eligible foreground Office process. Mouse clicks cancel an active sequence. A separate Outlook compose check looks for editable headers without reading their contents. The app stores no keystroke history and sends no telemetry.

## Install or update

AltKeysLite 1.1.1 supports **Apple silicon and macOS 13 or later**. Apple notarized the Developer ID–signed app and installer.

1. Quit RibbonKeys if it is running. Keep a copy of any working `~/Applications/AltKeysLite.app`. With an Office app in front, use the ⌥ menu to quit your existing helper. Leave Office running.
2. Choose one download above. For the PKG, open it and follow Installer. For the DMG, open the image, press **Shift-Command-H** in Finder, then drag **AltKeysLite.app** into the Applications folder in your home folder. Create that folder if needed, then eject the image. Both methods install for your account.
3. Open `~/Applications/AltKeysLite.app` in Finder, then bring an Office app to the front. Look for **⌥** near the clock. If the menu bar is hidden, move to the top edge of the display.
4. Check the status. **Active ✓ (PowerPoint)** means the process-specific keyboard handler is enabled. It does not guarantee that every Office control is usable. Test on disposable content before using a shortcut on work files.

**Accessibility.** Switching from an ad hoc preview to a Developer ID release may require approval once under **System Settings → Privacy & Security → Accessibility**. Update in place and leave the existing entry intact. Later signed releases use the same [code identity](https://developer.apple.com/documentation/technotes/tn3127-inside-code-signing-requirements/), so macOS should normally recognize them. Managed device policy can still require IT approval. Leave Input Monitoring alone unless macOS asks.

**Startup.** Leave the helper running when quitting Office. It reconnects when a supported app comes back to the foreground. To start it at sign-in, optionally add the installed app under **System Settings → General → Login Items & Extensions → Open at Login**. The installer makes no login-item changes. To quit the helper, bring an Office app forward first.

**Recovery.** If two sets of letters appear, use a single Option trigger in the affected Office app. AltKeysLite automatically pauses when the separately distributed RibbonKeys is running. If a preview update is unsuitable, quit the helper, restore your saved app to the same path and reopen it. Check the ⌥ status again. Keep any required permission approval with the Mac owner or administrator.

## Build and verify

Use the Xcode command line tools on an Apple silicon Mac. From the repository root, enter the preview directory first. The root Makefile builds the separate Excel app.

```sh
cd AltKeysLite
make build
make test
```

Outputs go to `.build/`. The tests use local controls and in-memory input. They do not drive a live Office session. Use `make package` and `make verify-package` only to test unsigned development packaging. Installing that preview over a Developer ID release can invalidate Accessibility approval.

### Signed updates

From the full repository, set `DEVELOPER_ID_APPLICATION`, `DEVELOPER_ID_INSTALLER` and `NOTARY_PROFILE` using the [signing setup](../docs/Distribution.md#sign-and-notarize-a-future-release). In the `AltKeysLite` directory run `make release`, then `make verify-release`. Only the release build uploads the app and package to Apple for notarization. Verification uses the finished package and its SHA-256 sidecar. Neither command installs the app.

The release build checks the [designated requirement extracted from signed 1.1.0](package/DeveloperID.requirement) before submission and again on the packaged app. It stops if the identity changes. Verification also checks both notarization tickets, Gatekeeper, the sole current-user domain, the app payload and the absence of installer scripts.

The [input loop](AltKeysLite.swift) queues Office operations on a worker. [Key assignment](OfficeKeys.swift), [Office navigation](OfficeRibbon.swift) and [artwork](OfficeResources.swift) are separate. A window change, modal editor, stalled request or superseded command prevents further dispatch where detectable. Office can still finish an action it already accepted. If a native menu appears after you cancel and stays open, use Esc to close it. The helper leaves an unrecognized popup alone.

Microsoft also documents [built-in KeyTips on Mac](https://support.microsoft.com/en-gb/accessibility/windows/use-the-keyboard-to-work-with-the-ribbon) for Excel, Word, PowerPoint and OneNote from version 16.89. With the helper closed, this can be a fallback on managed Macs that cannot authorize a separate app. Native menus can use the arrow keys and Space after a command opens. Avoid assigning two helpers to the same activation key.

For managed devices, see the [PowerPoint add-in experiment](experiments/powerpoint/README.md). This adaptation builds on [AltKeysLite by Complex Studio](https://github.com/lelee9/excel-alt-keys-mac/tree/bc0f8651286ae4a9fda7b9a98af850dc5086b70d) under the [MIT license](LICENSE).
