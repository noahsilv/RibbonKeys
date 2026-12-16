<p align="center"><img src="docs/icon.png" width="94" alt="RibbonKeys app icon"></p>
<h1 align="center">RibbonKeys for Mac</h1>
<p align="center"><strong>Windows-style ribbon shortcuts for Mac, with an Office preview for Word and PowerPoint.</strong><br>Tap <kbd>⌥ Option</kbd>, read the letters over the ribbon, then type the command you want.</p>
<p align="center"><a href="#choose-your-mac-helper">Choose a helper</a> · <a href="docs/Shortcuts.md">Shortcut reference</a> · <a href="#troubleshooting">Troubleshooting</a> · <a href="docs/Review.md">Testing and code review</a></p>

**[Download AltKeysLite 1.1.0 for Apple silicon](https://github.com/noahsilv/RibbonKeys/releases/download/altkeyslite-v1.1.0/AltKeysLite-1.1.0.pkg)** · Developer ID signed and Apple notarized · [Install or update](AltKeysLite/README.md#install-or-update)

## Choose your Mac helper

| What you use | Download | Quick start |
| --- | --- | --- |
| Excel, with an installer or drag-and-drop disk image | [RibbonKeys 1.0](#install-ribbonkeys-10) | Option → H → O → I to AutoFit a column |
| PowerPoint, Word, Excel, OneNote or a separate Outlook compose window | [AltKeysLite 1.1.0 Office preview](AltKeysLite/README.md) · [Installer for Apple silicon](https://github.com/noahsilv/RibbonKeys/releases/download/altkeyslite-v1.1.0/AltKeysLite-1.1.0.pkg) | Option → H → G → A for PowerPoint alignment |

**Run one helper at a time.** AltKeysLite pauses while RibbonKeys is open. Each helper has its own app name and Accessibility entry. An update may require you to reapprove the updated app. Apple notarized the Developer ID–signed AltKeysLite installer. The separate RibbonKeys 1.0 installer is unsigned.

[AltKeysLite 1.1.0 release notes](https://github.com/noahsilv/RibbonKeys/releases/tag/altkeyslite-v1.1.0) · [Searchable Word and PowerPoint guide](https://github.com/noahsilv/RibbonKeys/releases/download/altkeyslite-v1.1.0-preview.1/AltKeysLite-Shortcuts.html) · [Preview source and tests](AltKeysLite/)

## RibbonKeys for Excel

![Select a cell and tap Option, H, O, I to AutoFit Column Width. The Format list displays keys and icons.](docs/autofit.svg)

## Try it in a blank workbook

Enter a long label in A1, press Return and select A1 again. Tap and release **Option**. Press **H** for Home, then **O** for Format. Pause to read the list. Press **I** or click **AutoFit Column Width**. Excel should widen column A and leave A1 selected.

Press one letter at a time. Visible hints stay open while you decide. **Esc** goes back through the helper levels and **Backspace** removes the last letter. Tap Option again or click outside the helper to cancel. To go faster, hold Option while pressing the first tab letter, release it, then finish the sequence.

## Install RibbonKeys 1.0

Use desktop Excel on macOS 13 or later. RibbonKeys matches English Office labels and US keyboard positions.

### Download for Apple silicon

Choose **one** download. Quit any running copy of RibbonKeys or AltKeysLite from its **⌥** menu first. Excel can stay open.

| Download | How to install |
| --- | --- |
| [Installer (.pkg)](https://github.com/noahsilv/RibbonKeys/releases/download/v1.0/RibbonKeys-1.0-arm64-unsigned.pkg) | Double-click the package and follow the prompts. It installs only for your account in `~/Applications`. In Finder, press **⌘⇧G** to go to that folder. |
| [Disk image (.dmg)](https://github.com/noahsilv/RibbonKeys/releases/download/v1.0/RibbonKeys-1.0-arm64-unsigned.dmg) | Open the image, drag **RibbonKeys** to **Applications**, then eject the image. |

**Signing status for v1.0**

RibbonKeys 1.0 has a local ad hoc signature. Its two downloads are unsigned and have no Apple notarization ticket. macOS may block them. If it does, [build from source](#build-from-source). Leave your Mac’s security protections enabled.

[Release notes](https://github.com/noahsilv/RibbonKeys/releases/tag/v1.0) · [SHA-256 checksums](https://github.com/noahsilv/RibbonKeys/releases/download/v1.0/SHA256SUMS.txt) · [Package verification and signing](docs/Distribution.md)

### Build from source

This works on Apple silicon and is the source option for Intel Macs. Install a current Swift toolchain with `xcode-select --install` if needed.

```sh
git clone https://github.com/noahsilv/RibbonKeys.git
cd RibbonKeys
make app
open .build
```

Quit older helpers before copying **RibbonKeys.app** into **Applications** or **~/Applications**. The build runs locally and signs for your current architecture. It leaves installation and permissions to you.

### First launch

1. Open **RibbonKeys** from the folder where you installed it. Look for **⌥** in the menu bar.
2. In **System Settings → Privacy & Security**, enable **RibbonKeys** under **Accessibility**. Some macOS versions call this **Device Control and Data Access**. Check that the **⌥** menu says **Active**. Leave Input Monitoring alone unless macOS specifically requests it.
3. If Excel’s own KeyTips use Option, choose a different trigger for them or turn off the native Excel trigger. Two controllers on the same key can make tips flash or send a letter to the wrong place.

You can inspect [the Swift source](Sources/RibbonKeys.swift), [build steps](Makefile) and [packaging script](Scripts/Package.py) before granting access. The installer includes no scripts and adds no login item.

## Useful sequences

Tap **Option** once before each row. Spaces show the order of the keys.

| Keys | What happens |
| --- | --- |
| `H O I` | AutoFit the selected column widths |
| `H O A` | AutoFit the selected row heights |
| `H O U` | Show Hide & Unhide choices |
| `H E` | Show the Clear menu. **A** clears everything in the selection, including formatting. |
| `H F I D` | Fill down |
| `H F D F` | Open Find |
| `H S F` | Toggle AutoFilter |
| `P` | Show Page Layout hints |
| `P O L` | Choose landscape orientation |
| `P V G` | Toggle gridlines on screen |
| `P P G` | Toggle printed gridlines |
| `W F T` | Freeze the top row |

[Browse all 593 bindings](docs/Shortcuts.md), including aliases, across Home, Insert, Draw, Page Layout, Formulas, Data, Review, View and Automate. Available commands depend on the workbook, Excel version, selection and subscription.

## How the helper works

- **Ribbon letters.** One transparent panel draws the hints over Excel’s controls. Ribbon reads run off the keyboard callback and request control attributes in batches.
- **Clickable lists.** Fourteen helper lists use a separate panel that leaves keyboard focus in Excel. Each row has a key, icon and title. The app looks up images in the installed Excel bundle and uses SF Symbols or its own drawings when an image is missing. No Office image library is bundled.
- **Command selection.** Menu-bar actions require a single matching item at each level. AutoFit invokes **Format → Column → AutoFit Selection**. Queued actions check the foreground process and workbook, and cancellation invalidates pending commands. An action already accepted by Excel may still finish.

### Other Office apps

In RibbonKeys 1.0, Excel is the primary target. PowerPoint support is experimental. For Word and expanded PowerPoint navigation, see the [AltKeysLite preview](AltKeysLite/README.md). **RibbonKeys 1.0 leaves Word to Microsoft’s own KeyTips.** RibbonKeys passes Word’s keyboard events through. If your Word version supports KeyTips, choose Option as the trigger in Word’s Accessibility settings.

### Privacy

The macOS Accessibility grant is powerful. RibbonKeys uses a session keyboard handler for modifier changes and key-down events and a mouse monitor for cancellation. It checks the frontmost application before routing shortcuts. It reads Office controls locally, including menu titles and window details. The app has no telemetry, network client, clipboard capture or keystroke log. Some commands, such as Copy and Paste, invoke the corresponding Office shortcuts in the target process.

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| No letters on Option | Select a cell, finish any edit, check the **⌥** menu for **Active** and make sure the ribbon is visible. |
| Enabled in settings, inactive after a rebuild | A local rebuild can change the signature. Remove only the old RibbonKeys entry and add the copy you actually launch. The helper retries automatically. **Keyboard unavailable, retrying…** means macOS has granted access but the handler is still unavailable. |
| Two sets of letters or a flashing menu | Use one Option trigger in Excel. Quit older shortcut helpers and check Excel’s native KeyTips setting. |
| A command is unavailable | Try a blank workbook with the ribbon expanded. A protected sheet, open dialog, localized label or missing Office feature can prevent a match. |
| The app says another helper is running | Quit that copy from its menu bar and reopen RibbonKeys. It does not terminate other apps. |

To remove RibbonKeys, quit it from the **⌥** menu, delete the app, and remove its Accessibility entry if desired.

## Development

```sh
make check                         # Validate Info.plist and type-check Swift
make test                          # Run the local macOS regression suite
make app                           # Build and verify .build/RibbonKeys.app
make package                       # Build and inspect the installer and disk image
python3 Scripts/Shortcuts.py       # Refresh the reference after mapping changes
```

The tests use Python 3, simulated Office controls and offscreen AppKit views. They don’t type into your documents. Physical Option handling, menu timing and Excel behavior still need [a live check in a disposable workbook](docs/Review.md#manual-smoke-test).

## Credits and license

RibbonKeys is an independent adaptation of [AltKeysLite by Complex Studio](https://github.com/lelee9/excel-alt-keys-mac/tree/bc0f8651286ae4a9fda7b9a98af850dc5086b70d). It retains the original [MIT license](LICENSE). Microsoft and Apple are not affiliated with this project.
