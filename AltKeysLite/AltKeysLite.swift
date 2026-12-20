// AltKeysLite.swift
// Windows-style keyboard navigation for Microsoft Office on Mac.
//
// Build:  swiftc -O -parse-as-library AltKeysLite.swift OfficeKeys.swift OfficeRibbon.swift OfficeResources.swift -o AltKeysLite
// Run:    ./AltKeysLite

import Cocoa
import ApplicationServices


// MARK: - Actions

enum Action {
    case menu([String])
    case keys([(CGKeyCode, CGEventFlags)])
    case pressAX(String)
    case focusRibbon(String)
    case custom((pid_t) -> Void)
}

let cmdCtrl: CGEventFlags = [.maskCommand, .maskControl]
let autoFitColumnPath = ["Format", "Column", "AutoFit Selection"]

// Windows shortcuts in Mac Excel
let sequences: [String: Action] = [
    // --- FORMAT (HO) ---
    "HOH": .pressAX("Row Height..."),
    "HOA": .pressAX("AutoFit Row Height"),
    "HOW": .pressAX("Column Width..."),
    "HOI": .menu(autoFitColumnPath),
    "HOD": .pressAX("Default Width..."),
    "HOR": .pressAX("Rename Sheet"),
    "HOM": .pressAX("Move or Copy Sheet..."),
    "HOT": .pressAX("Tab Color"),
    "HOP": .pressAX("Protect Sheet..."),
    "HOL": .pressAX("Lock Cell"),
    "HOE": .pressAX("Format Cells..."),

    // --- HIDE & UNHIDE (HOU) ---
    "HOUR": .pressAX("Hide Rows"),
    "HOUC": .pressAX("Hide Columns"),
    "HOUS": .pressAX("Hide Sheet"),
    "HOUO": .pressAX("Unhide Rows"),
    "HOUL": .pressAX("Unhide Columns"),
    "HOUH": .pressAX("Unhide Sheet..."),

    // --- INSERT (HI) ---
    "HII": .menu(["Insert", "Cells..."]),
    "HIR": .menu(["Insert", "Rows"]),
    "HIC": .menu(["Insert", "Columns"]),
    "HIS": .menu(["Insert", "Sheet", "Insert Sheet"]),

    // --- DELETE (HD) ---
    "HDD": .menu(["Edit", "Delete..."]),
    "HDR": .custom({ pid in
        send(49, [.maskShift]) // Shift + Space
        usleep(90_000)
        pressMenu(pid: pid, path: ["Edit", "Delete..."])
    }),
    "HDC": .custom({ pid in
        send(49, [.maskControl]) // Control + Space
        usleep(90_000)
        pressMenu(pid: pid, path: ["Edit", "Delete..."])
    }),
    "HDS": .menu(["Edit", "Sheet", "Delete Sheet"]),

    // --- CONDITIONAL FORMATTING (HL) ---
    "HLR": .pressAX("Manage Rules..."),
    "HLN": .pressAX("New Rule..."),
    "HLD": .pressAX("Data Bars"),
    "HLS": .pressAX("Color Scales"),
    "HLI": .pressAX("Icon Sets"),

    // Clear Rules (HLC)
    "HLCS": .pressAX("Clear Rules from Selected Cells"),
    "HLCE": .pressAX("Clear Rules from Entire Sheet"),
    "HLCT": .pressAX("Clear Rules from This Table"),
    "HLCP": .pressAX("Clear Rules from This PivotTable"),

    // Highlight Cells Rules (HLH)
    "HLHG": .pressAX("Greater Than..."),
    "HLHL": .pressAX("Less Than..."),
    "HLHB": .pressAX("Between..."),
    "HLHE": .pressAX("Equal To..."),
    "HLHT": .pressAX("Text that Contains..."),
    "HLHA": .pressAX("A Date Occurring..."),
    "HLHD": .pressAX("Duplicate Values..."),
    "HLHM": .pressAX("More Rules..."),

    // Top/Bottom Rules (HLT)
    "HLTT": .pressAX("Top 10 Items..."),
    "HLTP": .pressAX("Top 10 %..."),
    "HLTB": .pressAX("Bottom 10 Items..."),
    "HLTO": .pressAX("Bottom 10 %..."),
    "HLTA": .pressAX("Above Average..."),
    "HLTU": .pressAX("Below Average..."),
    "HLTM": .pressAX("More Rules..."),

    // --- BORDERS (HB) ---
    "HBO": .pressAX("Bottom Border"),
    "HBP": .pressAX("Top Border"),
    "HBL": .pressAX("Left Border"),
    "HBR": .pressAX("Right Border"),
    "HBN": .pressAX("No Border"),
    "HBA": .pressAX("All Borders"),
    "HBS": .pressAX("Outside Borders"),
    "HBT": .pressAX("Thick Box Border"),
    "HBB": .pressAX("Bottom Double Border"),
    "HBH": .pressAX("Thick Bottom Border"),
    "HBD": .pressAX("Top and Bottom Border"),
    "HBC": .pressAX("Top and Thick Bottom Border"),
    "HBU": .pressAX("Top and Double Bottom Border"),
    "HBW": .pressAX("Draw Border"),
    "HBG": .pressAX("Draw Border Grid"),
    "HBE": .pressAX("Erase Border"),
    "HBI": .pressAX("Line Color"),
    "HBY": .pressAX("Line Style"),
    "HBM": .pressAX("More Borders..."),

    // --- FILL COLOR / SHADING (HH) ---
    "HHN": .pressAX("No Fill"),
    "HHM": .pressAX("More Colors..."),

    // --- MERGE & CENTER (HM) ---
    "HMC": .pressAX("Merge & Center"),
    "HMA": .pressAX("Merge Across"),
    "HMM": .pressAX("Merge Cells"),
    "HMU": .pressAX("Unmerge Cells"),
    "HMS": .pressAX("Center Across Selection"),

    // --- AUTOSUM (HU) ---
    "HUS": .pressAX("Sum"),
    "HUU": .pressAX("Sum"),
    "HUA": .pressAX("Average"),
    "HUC": .pressAX("Count Numbers"),
    "HUM": .pressAX("Max"),
    "HUI": .pressAX("Min"),
    "HUF": .pressAX("More Functions..."),

    // --- SORT & FILTER (HS) ---
    "HSS": .pressAX("Sort A to Z"),
    "HSO": .pressAX("Sort Z to A"),
    "HSU": .menu(["Data", "Sort..."]),
    "HST": .menu(["Data", "AutoFilter"]),
    "HSF": .menu(["Data", "AutoFilter"]),
    "HSC": .menu(["Data", "Clear Filters"]),
    "HSA": .pressAX("Reapply"),
    "HSY": .pressAX("Reapply"),

    // --- CLEAR (HE) ---
    "HEA": .menu(["Edit", "Clear", "All"]),
    "HEF": .menu(["Edit", "Clear", "Formats"]),
    "HEC": .menu(["Edit", "Clear", "Contents"]),
    "HEM": .menu(["Edit", "Clear", "Clear Comments and Notes"]),
    "HEL": .menu(["Edit", "Clear", "Hyperlinks"]),
    "HEO": .menu(["Edit", "Clear", "Hyperlinks"]),
    "HER": .pressAX("Remove Hyperlinks"),
    "HEU": .pressAX("Remove Hyperlinks"),

    // Clear (HEE variants)
    "HEEA": .menu(["Edit", "Clear", "All"]),
    "HEEF": .menu(["Edit", "Clear", "Formats"]),
    "HEEC": .menu(["Edit", "Clear", "Contents"]),
    "HEEM": .menu(["Edit", "Clear", "Clear Comments and Notes"]),
    "HEEL": .menu(["Edit", "Clear", "Hyperlinks"]),
    "HEEO": .menu(["Edit", "Clear", "Hyperlinks"]),
    "HEER": .pressAX("Remove Hyperlinks"),
    "HEEU": .pressAX("Remove Hyperlinks"),

    // --- FIND & SELECT (HFD) ---
    "HFDF": .menu(["Edit", "Find", "Find..."]),
    "HFDR": .menu(["Edit", "Find", "Replace..."]),
    "HFDG": .menu(["Edit", "Find", "Go To..."]),
    "HFDS": .pressAX("Go To Special..."),
    "HFDU": .pressAX("Formulas"),
    "HFDM": .pressAX("Notes"),
    "HFDN": .pressAX("Notes"),
    "HFDC": .pressAX("Conditional Formatting"),
    "HFDO": .pressAX("Constants"),
    "HFDV": .pressAX("Data Validation"),
    "HFDD": .pressAX("Data Validation"),
    "HFDB": .pressAX("Select Objects"),
    "HFDP": .pressAX("Selection Pane..."),

    // --- ORIENTATION (HFQ) ---
    "HFQO": .pressAX("Angle Counterclockwise"),
    "HFQL": .pressAX("Angle Clockwise"),
    "HFQV": .pressAX("Vertical Text"),
    "HFQU": .pressAX("Rotate Text Up"),
    "HFQD": .pressAX("Rotate Text Down"),
    "HFQM": .pressAX("Format Cell Alignment"),

    // --- FORMAT AS TABLE (HT) --- (gallery: use arrow keys + Enter for styles)
    "HTN": .pressAX("New Table Style..."),
    "HTP": .pressAX("New PivotTable Style..."),

    // --- CELL STYLES (HJ) --- (gallery: use arrow keys + Enter for styles)
    "HJN": .pressAX("New Cell Style..."),
    "HJM": .pressAX("Merge Styles..."),

    // --- WRAP TEXT (HW) ---
    "HWW": .pressAX("Wrap Text"),
    "HWS": .pressAX("Shrink Text to Fit"),
    "HWF": .pressAX("Shrink Text to Fit"),

    // --- NUMBER FORMAT (HN / HAN / HP / HK / H0 / H9) ---
    "HN":  .focusRibbon("Number Format"),
    "HAN": .pressAX("Accounting Number Format"),
    "HP":  .pressAX("Percent Style"),
    "HK":  .pressAX("Comma Style"),
    "H0":  .pressAX("Increase Decimal"),
    "H9":  .pressAX("Decrease Decimal"),

    // --- ALIGNMENT (HA) ---
    "HAT": .pressAX("Top Align"),
    "HAM": .pressAX("Middle Align"),
    "HAB": .pressAX("Bottom Align"),
    "HAL": .pressAX("Align Left"),
    "HAC": .pressAX("Center"),
    "HAR": .pressAX("Align Right"),
    "H5":  .pressAX("Decrease Indent"),
    "H6":  .pressAX("Increase Indent"),
    "HAO": .pressAX("Decrease Indent"),
    "HAI": .pressAX("Increase Indent"),

    // --- ADD-INS (HAS) ---
    "HAS": .pressAX("Add-ins"),

    // --- FILL (HFI) ---
    "HFID": .menu(["Edit", "Fill", "Down"]),
    "HFIR": .menu(["Edit", "Fill", "Right"]),
    "HFIU": .menu(["Edit", "Fill", "Up"]),
    "HFIL": .menu(["Edit", "Fill", "Left"]),
    "HFIS": .menu(["Edit", "Fill", "Series..."]),
    "HFIJ": .menu(["Edit", "Fill", "Justify"]),
    "HFIE": .menu(["Edit", "Fill", "Flash Fill"]),
    "HFIF": .menu(["Edit", "Fill", "Flash Fill"]),
    "HFIA": .menu(["Edit", "Fill", "Across Worksheets..."]),

    // --- FONT & CLIPBOARD (HFF, HFS, HFG, HFK, HFC, HFP) ---
    "HFF":  .focusRibbon("Font:"),
    "HFS":  .focusRibbon("Font Size:"),
    "HFG":  .pressAX("Increase Font Size"),
    "HFK":  .pressAX("Decrease Font Size"),
    "HFCA": .pressAX("Automatic"),
    "HFCM": .pressAX("More Colors..."),
    "HFP":  .custom({ pid in pressFormatPainter(pid: pid) }),

    // --- FONT / ALIGNMENT / CLIPBOARD ---
    "H1":  .keys([(11, [.maskCommand])]), // Cmd + B (Bold)
    "H2":  .keys([(34, [.maskCommand])]), // Cmd + I (Italic)
    "H3U": .pressAX("Underline"),
    "H3D": .pressAX("Double Underline"),
    "HV":  .keys([(9, [.maskCommand])]),  // Cmd + V (Paste)
    "HC":  .keys([(8, [.maskCommand])]),  // Cmd + C (Copy)
    "HX":  .keys([(7, [.maskCommand])]),  // Cmd + X (Cut)

    // =========================================================================
    // INSERT TAB (Alt + N)
    // =========================================================================

    // --- 1. FORMS (Alt + N + FR) ---
    "NFRN": .pressAX("Forms > New Form"),
    "NFRP": .pressAX("Forms > Preview Form"),
    "NFRE": .pressAX("Forms > Edit Form"),
    "NFRS": .pressAX("Forms > Send Form"),

    // --- 2. FROM PICTURE (Alt + N + F1) ---
    "NF1F": .pressAX("From Picture > Picture From File..."),
    "NF1C": .pressAX("From Picture > Picture From Clipboard"),

    // --- 3. PICTURES (Alt + N + P1) ---
    // Place in Cell (C or I)
    "NP1CB": .pressAX("Place in Cell > Photo Browser…"),
    "NP1CF": .pressAX("Place in Cell > Picture from File..."),
    "NP1CD": .pressAX("Place in Cell > Picture from File..."),
    "NP1CS": .pressAX("Place in Cell > Stock Images..."),
    "NP1CO": .pressAX("Place in Cell > Online Pictures..."),
    "NP1IB": .pressAX("Place in Cell > Photo Browser…"),
    "NP1IF": .pressAX("Place in Cell > Picture from File..."),
    "NP1ID": .pressAX("Place in Cell > Picture from File..."),
    "NP1IS": .pressAX("Place in Cell > Stock Images..."),
    "NP1IO": .pressAX("Place in Cell > Online Pictures..."),
    // Place over Cells (O or V)
    "NP1OB": .pressAX("Place over Cells > Photo Browser…"),
    "NP1OF": .pressAX("Place over Cells > Picture from File..."),
    "NP1OD": .pressAX("Place over Cells > Picture from File..."),
    "NP1OS": .pressAX("Place over Cells > Stock Images..."),
    "NP1OO": .pressAX("Place over Cells > Online Pictures..."),
    "NP1VB": .pressAX("Place over Cells > Photo Browser…"),
    "NP1VF": .pressAX("Place over Cells > Picture from File..."),
    "NP1VD": .pressAX("Place over Cells > Picture from File..."),
    "NP1VS": .pressAX("Place over Cells > Stock Images..."),
    "NP1VO": .pressAX("Place over Cells > Online Pictures..."),

    // --- 4. 3D MODELS (Alt + N + S3) ---
    "NS3D": .pressAX("3D Models > This Device..."),
    "NS3F": .pressAX("3D Models > This Device..."),
    "NS3S": .pressAX("3D Models > Stock 3D Models..."),
    "NS3O": .pressAX("3D Models > Stock 3D Models..."),

    // --- 5. SMARTART (Alt + N + M) ---
    "NML": .pressAX("SmartArt > List"),
    "NMP": .pressAX("SmartArt > Process"),
    "NMC": .pressAX("SmartArt > Cycle"),
    "NMH": .pressAX("SmartArt > Hierarchy"),
    "NMR": .pressAX("SmartArt > Relationship"),
    "NMM": .pressAX("SmartArt > Matrix"),
    "NMY": .pressAX("SmartArt > Pyramid"),
    "NMI": .pressAX("SmartArt > Picture"),
    "NMT": .pressAX("SmartArt > Timeline"),
    "NME": .pressAX("SmartArt > Meet The Team"),
    "NMX": .pressAX("SmartArt > Text Card"),

    // --- 6. SPARKLINES (Alt + N + Y5) ---
    "NY5L": .pressAX("Sparklines > Line"),
    "NY5C": .pressAX("Sparklines > Column"),
    "NY5W": .pressAX("Sparklines > Win/Loss"),

    // --- OTHER INSERT TAB CONTROLS (Native KeyTip Passthrough Equivalents) ---
    "NV":  .pressAX("InsertRibbon > PivotTable"),
    "NY1": .pressAX("InsertRibbon > Recommended PivotTables"),
    "NT":  .pressAX("InsertRibbon > Table"),
    "NSH": .custom({ pid in openRibbonMenu(pid: pid, name: "Shapes", tab: "Insert") }),
    "NY2": .pressAX("InsertRibbon > Icons"),
    "NSC": .custom({ pid in openRibbonMenu(pid: pid, name: "Screenshot", tab: "Insert") }),
    "NC1": .pressAX("InsertRibbon > Checkbox"),
    "NR":  .custom({ pid in openRibbonMenu(pid: pid, name: "Recommended Charts", tab: "Insert") }),
    "NC2": .custom({ pid in openRibbonMenu(pid: pid, name: "Column", tab: "Insert") }),
    "NN":  .custom({ pid in openRibbonMenu(pid: pid, name: "Line", tab: "Insert") }),
    "NQ":  .custom({ pid in openRibbonMenu(pid: pid, name: "Pie", tab: "Insert") }),
    "NHI": .custom({ pid in openRibbonMenu(pid: pid, name: "Hierarchy", tab: "Insert") }),
    "NSA": .custom({ pid in openRibbonMenu(pid: pid, name: "Statistical", tab: "Insert") }),
    "ND":  .custom({ pid in openRibbonMenu(pid: pid, name: "X Y (Scatter)", tab: "Insert") }),
    "NY3": .custom({ pid in openRibbonMenu(pid: pid, name: "Waterfall", tab: "Insert") }),
    "NSD": .custom({ pid in openRibbonMenu(pid: pid, name: "Combo", tab: "Insert") }),
    "NY4": .custom({ pid in openRibbonMenu(pid: pid, name: "Maps", tab: "Insert") }),
    "NPC": .pressAX("InsertRibbon > PivotChart"),
    "NSF": .pressAX("InsertRibbon > Slicer"),
    "NST": .pressAX("InsertRibbon > Timeline"),
    "NI":  .pressAX("InsertRibbon > Link"),
    "NC3": .pressAX("InsertRibbon > New Comment"),
    "NX":  .pressAX("InsertRibbon > Text Box"),
    "NH1": .pressAX("InsertRibbon > Header & Footer"),
    "NW":  .custom({ pid in openRibbonMenu(pid: pid, name: "WordArt", tab: "Insert") }),
    "NJ":  .pressAX("InsertRibbon > Object"),
    "NE":  .custom({ pid in openRibbonMenu(pid: pid, name: "Equation", tab: "Insert") }),
    "NY6": .pressAX("InsertRibbon > Symbol"),

    // =========================================================================
    // DRAW TAB (Alt + JI)
    // =========================================================================

    // --- 1. ERASER (Alt + JI + E) ---
    "JIES": .pressAX("Eraser > Stroke Eraser"),
    "JIEK": .pressAX("Eraser > Stroke Eraser"),
    "JIE1": .pressAX("Eraser > Stroke Eraser"),
    "JIEL": .pressAX("Eraser > Small Eraser"),
    "JIEA": .pressAX("Eraser > Small Eraser"),
    "JIE2": .pressAX("Eraser > Small Eraser"),
    "JIEM": .pressAX("Eraser > Medium Eraser"),
    "JIE3": .pressAX("Eraser > Medium Eraser"),
    "JIEG": .pressAX("Eraser > Segment Eraser"),
    "JIET": .pressAX("Eraser > Segment Eraser"),
    "JIE4": .pressAX("Eraser > Segment Eraser"),

    // --- 2. ADD PEN / HIGHLIGHTER / PENCIL (Alt + JI + A) ---
    "JIAP": .pressAX("Add > Pen"),
    "JIA1": .pressAX("Add > Pen"),
    "JIAH": .pressAX("Add > Highlighter"),
    "JIA2": .pressAX("Add > Highlighter"),
    "JIAC": .pressAX("Add > Pencil"),
    "JIAL": .pressAX("Add > Pencil"),
    "JIA3": .pressAX("Add > Pencil"),

    // --- OTHER DRAW TAB CONTROLS (Native KeyTip Passthrough Equivalents) ---
    "JID":  .pressAX("DrawRibbon > Draw"),
    "JIL":  .pressAX("DrawRibbon > Lasso Select"),
    "JIY":  .pressAX("DrawRibbon > Draw with\nTrackpad"),

    // =========================================================================
    // PAGE LAYOUT TAB (Alt + P)
    // =========================================================================

    // --- 1. THEMES (Alt + P + TH) --- (gallery: use arrow keys + Enter for themes, or B / S)
    "PTHB": .pressAX("Themes > Browse for Themes..."),
    "PTHS": .pressAX("Themes > Save Current Theme..."),
    "PTHO": .pressAX("Themes > Office"),

    // --- 2. MARGINS (Alt + P + M) ---
    "PMN": .pressAX("Margins > Normal"),
    "PM1": .pressAX("Margins > Normal"),
    "PMW": .pressAX("Margins > Wide"),
    "PM2": .pressAX("Margins > Wide"),
    "PMR": .pressAX("Margins > Narrow"),
    "PMA": .pressAX("Margins > Narrow"),
    "PM3": .pressAX("Margins > Narrow"),
    "PML": .pressAX("Margins > Last Custom Setting"),
    "PMC": .pressAX("Margins > Custom Margins..."),
    "PMM": .pressAX("Margins > Custom Margins..."),
    "PM4": .pressAX("Margins > Custom Margins..."),

    // --- 3. ORIENTATION (Alt + P + O) ---
    "POP": .pressAX("PageOrientation > Portrait"),
    "PO1": .pressAX("PageOrientation > Portrait"),
    "POL": .pressAX("PageOrientation > Landscape"),
    "PO2": .pressAX("PageOrientation > Landscape"),

    // --- 4. PRINT AREA (Alt + P + R) ---
    "PRS": .pressAX("Print Area > Set Print Area"),
    "PR1": .pressAX("Print Area > Set Print Area"),
    "PRC": .pressAX("Print Area > Clear Print Area"),
    "PR2": .pressAX("Print Area > Clear Print Area"),
    "PRA": .pressAX("Print Area > Add to Print Area"),
    "PR3": .pressAX("Print Area > Add to Print Area"),

    // --- 5. BREAKS (Alt + P + B) ---
    "PBI": .pressAX("Breaks > Insert Page Break"),
    "PB1": .pressAX("Breaks > Insert Page Break"),
    "PBR": .pressAX("Breaks > Remove Page Break"),
    "PB2": .pressAX("Breaks > Remove Page Break"),
    "PBA": .pressAX("Breaks > Reset All Page Breaks"),
    "PBS": .pressAX("Breaks > Reset All Page Breaks"),
    "PB3": .pressAX("Breaks > Reset All Page Breaks"),

    // --- OTHER PAGE LAYOUT TAB CONTROLS (Native KeyTip Passthrough Equivalents) ---
    "PTC": .custom({ pid in openRibbonMenu(pid: pid, name: "Colors", tab: "Page Layout") }),
    "PTF": .custom({ pid in openRibbonMenu(pid: pid, name: "Fonts", tab: "Page Layout") }),
    "PSZ": .custom({ pid in openRibbonMenu(pid: pid, name: "Size", tab: "Page Layout") }),
    "PG":  .pressAX("PageLayoutRibbon > Background"),
    "PI":  .pressAX("PageLayoutRibbon > Print Titles"),
    "PSP": .pressAX("PageLayoutRibbon > Page Setup"),
    "PW":  .focusRibbon("Width:"),
    "PH":  .focusRibbon("Height:"),
    "PSO": .pressAX("PageLayoutRibbon > Page Setup"),
    "PVG": .custom({ pid in pressPageLayoutCheck(pid: pid, help: "View Gridlines") }),
    "PPG": .custom({ pid in pressPageLayoutCheck(pid: pid, help: "Print Gridlines") }),
    "PVH": .custom({ pid in pressPageLayoutCheck(pid: pid, help: "View Headings") }),
    "PPH": .custom({ pid in pressPageLayoutCheck(pid: pid, help: "Print Headings") }),

    // =========================================================================
    // FORMULAS TAB (Alt + M)
    // =========================================================================

    // --- 1. AUTOSUM (Alt + M + U) ---
    "MUS": .pressAX("FormulasAutoSum > Sum"),
    "MUU": .pressAX("FormulasAutoSum > Sum"),
    "MUA": .pressAX("FormulasAutoSum > Average"),
    "MUC": .pressAX("FormulasAutoSum > Count Numbers"),
    "MUM": .pressAX("FormulasAutoSum > Max"),
    "MUI": .pressAX("FormulasAutoSum > Min"),
    "MUF": .pressAX("FormulasAutoSum > More Functions..."),

    // --- 2. RECENTLY USED (Alt + M + R) (Insert Function only) ---
    "MRF": .pressAX("Recently Used > Insert Function..."),
    "MRI": .pressAX("Recently Used > Insert Function..."),

    // --- 3. FINANCIAL (Alt + M + I) (Insert Function only) ---
    "MIF": .pressAX("Financial > Insert Function..."),
    "MII": .pressAX("Financial > Insert Function..."),

    // --- 4. LOGICAL (Alt + M + L) (Insert Function only) ---
    "MLF": .pressAX("Logical > Insert Function..."),
    "MLI": .pressAX("Logical > Insert Function..."),

    // --- 5. TEXT (Alt + M + T) (Insert Function only) ---
    "MTF": .pressAX("Text > Insert Function..."),
    "MTI": .pressAX("Text > Insert Function..."),

    // --- 6. DATE & TIME (Alt + M + E) (Insert Function only) ---
    "MEF": .pressAX("Date & Time > Insert Function..."),
    "MEI": .pressAX("Date & Time > Insert Function..."),

    // --- 7. LOOKUP & REFERENCE (Alt + M + O) (Insert Function only) ---
    "MOF": .pressAX("Lookup & Reference > Insert Function..."),
    "MOI": .pressAX("Lookup & Reference > Insert Function..."),

    // --- 8. MATH & TRIG (Alt + M + G) (Insert Function only) ---
    "MGF": .pressAX("Math & Trig > Insert Function..."),
    "MGI": .pressAX("Math & Trig > Insert Function..."),

    // --- 9. MORE FUNCTIONS (Alt + M + Q) (6 Subsections + Insert Function in each) ---
    "MQSF": .pressAX("MoreFnStatistical > Insert Function..."),
    "MQSI": .pressAX("MoreFnStatistical > Insert Function..."),
    "MQEF": .pressAX("MoreFnEngineering > Insert Function..."),
    "MQEI": .pressAX("MoreFnEngineering > Insert Function..."),
    "MQCF": .pressAX("MoreFnCube > Insert Function..."),
    "MQCI": .pressAX("MoreFnCube > Insert Function..."),
    "MQIF": .pressAX("MoreFnInformation > Insert Function..."),
    "MQII": .pressAX("MoreFnInformation > Insert Function..."),
    "MQMF": .pressAX("MoreFnCompatibility > Insert Function..."),
    "MQMI": .pressAX("MoreFnCompatibility > Insert Function..."),
    "MQOF": .pressAX("MoreFnCompatibility > Insert Function..."),
    "MQOI": .pressAX("MoreFnCompatibility > Insert Function..."),
    "MQWF": .pressAX("MoreFnWeb > Insert Function..."),
    "MQWI": .pressAX("MoreFnWeb > Insert Function..."),

    // --- 10. DEFINE NAME (Alt + M + M) ---
    "MMD": .pressAX("Define Name > Define Name..."),
    "MMM": .pressAX("Define Name > Define Name..."),
    "MM1": .pressAX("Define Name > Define Name..."),
    "MMA": .pressAX("Define Name > Apply Names..."),
    "MM2": .pressAX("Define Name > Apply Names..."),

    // --- 11. REMOVE ARROWS (Alt + M + A) ---
    "MAA": .pressAX("Remove Arrows > Remove Arrows"),
    "MAR": .pressAX("Remove Arrows > Remove Arrows"),
    "MA1": .pressAX("Remove Arrows > Remove Arrows"),
    "MAP": .pressAX("Remove Arrows > Remove Precedent Arrows"),
    "MA2": .pressAX("Remove Arrows > Remove Precedent Arrows"),
    "MAD": .pressAX("Remove Arrows > Remove Dependent Arrows"),
    "MA3": .pressAX("Remove Arrows > Remove Dependent Arrows"),

    // --- 12. ERROR CHECKING (Alt + M + K) ---
    "MKE": .pressAX("Error Checking > Error Checking..."),
    "MKK": .pressAX("Error Checking > Error Checking..."),
    "MK1": .pressAX("Error Checking > Error Checking..."),
    "MKT": .pressAX("Error Checking > Trace Error"),
    "MK2": .pressAX("Error Checking > Trace Error"),
    "MKC": .pressAX("Error Checking > Circular References"),
    "MK3": .pressAX("Error Checking > Circular References"),

    // --- 13. CALCULATION OPTIONS (Alt + M + X) ---
    "MXA": .pressAX("Calculation Options > Automatic"),
    "MX1": .pressAX("Calculation Options > Automatic"),
    "MXP": .pressAX("Calculation Options > Partial"),
    "MXE": .pressAX("Calculation Options > Partial"),
    "MX2": .pressAX("Calculation Options > Partial"),
    "MXM": .pressAX("Calculation Options > Manual"),
    "MX3": .pressAX("Calculation Options > Manual"),
    "MXF": .pressAX("Calculation Options > Format Stale Values"),
    "MXS": .pressAX("Calculation Options > Format Stale Values"),
    "MX4": .pressAX("Calculation Options > Format Stale Values"),
    "MXC1": .pressAX("Compatibility Version > Version 1"),
    "MXV1": .pressAX("Compatibility Version > Version 1"),
    "MXC2": .pressAX("Compatibility Version > Version 2 (Recommended)"),
    "MXV2": .pressAX("Compatibility Version > Version 2 (Recommended)"),
    "MXCL": .pressAX("Compatibility Version > Learn More"),
    "MXCM": .pressAX("Compatibility Version > Learn More"),
    "MXVL": .pressAX("Compatibility Version > Learn More"),

    // --- OTHER FORMULAS TAB CONTROLS (Native KeyTip Passthrough Equivalents) ---
    "MF":  .pressAX("FormulasRibbon > Insert Function"),
    "MN":  .pressAX("FormulasRibbon > Name Manager"),
    "MS":  .custom({ pid in openRibbonMenu(pid: pid, name: "Use in Formula", tab: "Formulas") }),
    "MC":  .pressAX("FormulasRibbon > Create from Selection"),
    "MP":  .pressAX("FormulasRibbon > Trace Precedents"),
    "MD":  .pressAX("FormulasRibbon > Trace Dependents"),
    "MH":  .pressAX("FormulasRibbon > Show Formulas"),
    "MW":  .pressAX("FormulasRibbon > Watch Window"),
    "MB":  .pressAX("FormulasRibbon > Calculate Now"),
    "MJ":  .pressAX("FormulasRibbon > Calculate Sheet"),

    // =========================================================================
    // DATA TAB (Alt + A)
    // =========================================================================

    // --- 1. GET DATA (POWER QUERY) (Alt + A + PN) ---
    "APNG": .pressAX("Get Data (Power Query) > Get Data (Power Query)..."),
    "APNP": .pressAX("Get Data (Power Query) > Get Data (Power Query)..."),
    "APN1": .pressAX("Get Data (Power Query) > Get Data (Power Query)..."),
    "APNL": .pressAX("Get Data (Power Query) > Launch Power Query Editor..."),
    "APNE": .pressAX("Get Data (Power Query) > Launch Power Query Editor..."),
    "APN2": .pressAX("Get Data (Power Query) > Launch Power Query Editor..."),
    "APND": .pressAX("Get Data (Power Query) > Data Source Settings..."),
    "APN3": .pressAX("Get Data (Power Query) > Data Source Settings..."),
    "APNB": .pressAX("Get Data (Power Query) > From Database (Microsoft Query)"),
    "APNM": .pressAX("Get Data (Power Query) > From Database (Microsoft Query)"),
    "APNQ": .pressAX("Get Data (Power Query) > From Database (Microsoft Query)"),
    "APN4": .pressAX("Get Data (Power Query) > From Database (Microsoft Query)"),
    "APNH": .pressAX("Get Data (Power Query) > From HTML"),
    "APN5": .pressAX("Get Data (Power Query) > From HTML"),
    "APNT": .pressAX("Get Data (Power Query) > From Text (Legacy)"),
    "APN6": .pressAX("Get Data (Power Query) > From Text (Legacy)"),
    "APNS": .pressAX("Get Data (Power Query) > From SQL Server ODBC"),
    "APNO": .pressAX("Get Data (Power Query) > From SQL Server ODBC"),
    "APN7": .pressAX("Get Data (Power Query) > From SQL Server ODBC"),

    // --- 2. FROM PICTURE (Alt + A + F1) ---
    "AF1F": .pressAX("DataFromPicture > Picture From File..."),
    "AF11": .pressAX("DataFromPicture > Picture From File..."),
    "AF1C": .pressAX("DataFromPicture > Picture From Clipboard"),
    "AF12": .pressAX("DataFromPicture > Picture From Clipboard"),

    // --- 3. REFRESH ALL (Alt + A + R) ---
    "ARA": .pressAX("Refresh All > Refresh All"),
    "AR1": .pressAX("Refresh All > Refresh All"),
    "ARR": .pressAX("Refresh All > Refresh"),
    "AR2": .pressAX("Refresh All > Refresh"),
    "ARS": .pressAX("Refresh All > Refresh Status"),
    "AR3": .pressAX("Refresh All > Refresh Status"),
    "ARC": .pressAX("Refresh All > Cancel Refresh"),
    "AR4": .pressAX("Refresh All > Cancel Refresh"),
    "ARP": .pressAX("Refresh All > Properties"),
    "ARO": .pressAX("Refresh All > Properties"),
    "AR5": .pressAX("Refresh All > Properties"),

    // --- 4. DATA VALIDATION (Alt + A + V1) ---
    "AV1V": .pressAX("Data Validation > Data Validation..."),
    "AV1D": .pressAX("Data Validation > Data Validation..."),
    "AV11": .pressAX("Data Validation > Data Validation..."),
    "AV1I": .pressAX("Data Validation > Circle Invalid Data"),
    "AV1C": .pressAX("Data Validation > Circle Invalid Data"),
    "AV12": .pressAX("Data Validation > Circle Invalid Data"),
    "AV1R": .pressAX("Data Validation > Clear Validation Circles"),
    "AV1L": .pressAX("Data Validation > Clear Validation Circles"),
    "AV1E": .pressAX("Data Validation > Clear Validation Circles"),
    "AV13": .pressAX("Data Validation > Clear Validation Circles"),

    // --- 5. WHAT-IF ANALYSIS (Alt + A + W) ---
    "AWS": .pressAX("What-If Analysis > Scenario Manager..."),
    "AW1": .pressAX("What-If Analysis > Scenario Manager..."),
    "AWG": .pressAX("What-If Analysis > Goal Seek..."),
    "AW2": .pressAX("What-If Analysis > Goal Seek..."),
    "AWT": .pressAX("What-If Analysis > Data Table..."),
    "AWD": .pressAX("What-If Analysis > Data Table..."),
    "AW3": .pressAX("What-If Analysis > Data Table..."),

    // --- 6. GROUP (Alt + A + G) ---
    "AGG": .pressAX("Group > Group..."),
    "AG1": .pressAX("Group > Group..."),
    "AGA": .pressAX("Group > Auto Outline"),
    "AGO": .pressAX("Group > Auto Outline"),
    "AG2": .pressAX("Group > Auto Outline"),

    // --- 7. UNGROUP (Alt + A + U) ---
    "AUU": .pressAX("Ungroup > Ungroup..."),
    "AU1": .pressAX("Ungroup > Ungroup..."),
    "AUC": .pressAX("Ungroup > Clear Outline"),
    "AUO": .pressAX("Ungroup > Clear Outline"),
    "AU2": .pressAX("Ungroup > Clear Outline"),

    // --- OTHER DATA TAB CONTROLS (Native KeyTip Passthrough Equivalents) ---
    "AO":  .pressAX("DataRibbon > Queries & Connections"),
    "AP1": .pressAX("DataRibbon > Properties"),
    "AK":  .pressAX("DataRibbon > Workbook Links"),
    "ASA": .pressAX("DataRibbon > Sort A to Z"),
    "ASD": .pressAX("DataRibbon > Sort Z to A"),
    "ASS": .pressAX("DataRibbon > Sort"),
    "AT":  .pressAX("DataRibbon > Filter"),
    "AC":  .pressAX("DataRibbon > Clear"),
    "AY1": .pressAX("DataRibbon > Reapply"),
    "AQ":  .pressAX("DataRibbon > Advanced"),
    "AE":  .pressAX("DataRibbon > Text to Columns"),
    "AFE": .pressAX("DataRibbon > Analyze Data"),
    "AFF": .pressAX("DataRibbon > Flash Fill"),
    "AM":  .pressAX("DataRibbon > Remove Duplicates"),
    "AN":  .pressAX("DataRibbon > Consolidate"),
    "AB":  .pressAX("DataRibbon > Subtotal"),
    "AJ":  .pressAX("DataRibbon > Show Detail"),
    "AH1": .pressAX("DataRibbon > Hide Detail"),
    "AH2": .pressAX("DataRibbon > Analysis Tools"),
    "AY2": .pressAX("DataRibbon > Data Analysis"),
    "AV2": .pressAX("DataRibbon > Solver"),

    // =========================================================================
    // REVIEW TAB (Alt + R)
    // =========================================================================

    // --- 1. CHECK ACCESSIBILITY (Alt + R + A) ---
    "RAA": .pressAX("Check Accessibility > Check Accessibility"),
    "RAC": .pressAX("Check Accessibility > Check Accessibility"),
    "RA1": .pressAX("Check Accessibility > Check Accessibility"),
    "RAT": .pressAX("Check Accessibility > Alt Text"),
    "RAX": .pressAX("Check Accessibility > Alt Text"),
    "RA2": .pressAX("Check Accessibility > Alt Text"),
    "RAF": .pressAX("Check Accessibility > Format as Table"),
    "RA3": .pressAX("Check Accessibility > Format as Table"),
    "RAU": .pressAX("Check Accessibility > Unmerge Cells"),
    "RAM": .pressAX("Check Accessibility > Unmerge Cells"),
    "RA4": .pressAX("Check Accessibility > Unmerge Cells"),
    "RAH": .pressAX("Check Accessibility > Accessibility Help"),
    "RA5": .pressAX("Check Accessibility > Accessibility Help"),

    // --- 2. NOTES (Alt + R + T) ---
    "RTN": .pressAX("ReviewNotes > New Note"),
    "RTE": .pressAX("ReviewNotes > New Note"),
    "RT1": .pressAX("ReviewNotes > New Note"),
    "RTP": .pressAX("ReviewNotes > Previous Note"),
    "RTV": .pressAX("ReviewNotes > Previous Note"),
    "RT2": .pressAX("ReviewNotes > Previous Note"),
    "RTX": .pressAX("ReviewNotes > Next Note"),
    "RT3": .pressAX("ReviewNotes > Next Note"),
    "RTH": .pressAX("ReviewNotes > Show/Hide Note"),
    "RT4": .pressAX("ReviewNotes > Show/Hide Note"),
    "RTA": .pressAX("ReviewNotes > Show All Notes"),
    "RTS": .pressAX("ReviewNotes > Show All Notes"),
    "RT5": .pressAX("ReviewNotes > Show All Notes"),
    "RTC": .pressAX("ReviewNotes > Convert to Comments"),
    "RT6": .pressAX("ReviewNotes > Convert to Comments"),

    // --- 3. RESTRICT PERMISSION (Alt + R + R) ---
    "RRN": .pressAX("Restrict Permission > No Restrictions"),
    "RRU": .pressAX("Restrict Permission > No Restrictions"),
    "RR1": .pressAX("Restrict Permission > No Restrictions"),
    "RRR": .pressAX("Restrict Permission > Restricted Access..."),
    "RRA": .pressAX("Restrict Permission > Restricted Access..."),
    "RR2": .pressAX("Restrict Permission > Restricted Access..."),

    // --- 4. HIDE INK (Alt + R + H2) ---
    "RH2H": .pressAX("Hide Ink > Hide Ink"),
    "RH2I": .pressAX("Hide Ink > Hide Ink"),
    "RH21": .pressAX("Hide Ink > Hide Ink"),
    "RH2S": .pressAX("Hide Ink > Delete All Ink on Sheet"),
    "RH2D": .pressAX("Hide Ink > Delete All Ink on Sheet"),
    "RH22": .pressAX("Hide Ink > Delete All Ink on Sheet"),
    "RH2W": .pressAX("Hide Ink > Delete All Ink in Workbook"),
    "RH2B": .pressAX("Hide Ink > Delete All Ink in Workbook"),
    "RH23": .pressAX("Hide Ink > Delete All Ink in Workbook"),

    // --- OTHER REVIEW TAB CONTROLS (Native KeyTip Passthrough Equivalents) ---
    "RS":  .pressAX("ReviewRibbon > Spelling"),
    "RE":  .pressAX("ReviewRibbon > Thesaurus"),
    "RB":  .pressAX("ReviewRibbon > Workbook Statistics"),
    "RL":  .pressAX("ReviewRibbon > Translate"),
    "RG":  .pressAX("ReviewRibbon > Show Changes"),
    "RC":  .pressAX("ReviewRibbon > New Comment"),
    "RD":  .pressAX("ReviewRibbon > Delete"),
    "RV":  .pressAX("ReviewRibbon > Previous Comment"),
    "RN":  .pressAX("ReviewRibbon > Next Comment"),
    "RH1": .pressAX("ReviewRibbon > Show Comments"),
    "RPS": .pressAX("ReviewRibbon > Protect Sheet"),
    "RPW": .pressAX("ReviewRibbon > Protect Workbook"),
    "RO":  .pressAX("ReviewRibbon > Always Open Read-Only"),

    // =========================================================================
    // VIEW TAB (Alt + W)
    // =========================================================================

    // --- 1. SHOW -> FOCUS CELL (Alt + W + ZS -> E1) ---
    "WZSE1F": .pressAX("Focus Cell > Focus Cell"),
    "WZSE11": .pressAX("Focus Cell > Focus Cell"),
    "WZSE1C": .pressAX("Focus Cell > Focus Cell Color"),
    "WZSE12": .pressAX("Focus Cell > Focus Cell Color"),
    "WZSE1A": .pressAX("Focus Cell > Show Auto-Highlight"),
    "WZSE1H": .pressAX("Focus Cell > Show Auto-Highlight"),
    "WZSE1S": .pressAX("Focus Cell > Show Auto-Highlight"),
    "WZSE13": .pressAX("Focus Cell > Show Auto-Highlight"),

    // Other controls inside Show popover (Alt + W + ZS -> K, R1, VG, VF, VH, VI)
    "WZSK":  .pressAX("ShowPopover > Navigation"),
    "WZSR1": .pressAX("ShowPopover > Ruler"),
    "WZSVG": .pressAX("ShowPopover > Gridlines"),
    "WZSVF": .pressAX("ShowPopover > Formula Bar"),
    "WZSVH": .pressAX("ShowPopover > Headings"),
    "WZSVI": .pressAX("ShowPopover > Data Type Icons"),

    // --- 2. FREEZE PANES (Alt + W + F) ---
    "WFF": .pressAX("Freeze Panes > Freeze Panes"),
    "WFU": .pressAX("Freeze Panes > Freeze Panes"),
    "WF1": .pressAX("Freeze Panes > Freeze Panes"),
    "WFR": .pressAX("Freeze Panes > Freeze Top Row"),
    "WFT": .pressAX("Freeze Panes > Freeze Top Row"),
    "WF2": .pressAX("Freeze Panes > Freeze Top Row"),
    "WFC": .pressAX("Freeze Panes > Freeze First Column"),
    "WF3": .pressAX("Freeze Panes > Freeze First Column"),

    // --- 3. SWITCH WINDOWS (Alt + W + W -> Dynamic 1..N handled dynamically in callback) ---

    // --- OTHER VIEW TAB CONTROLS (Native KeyTip Passthrough Equivalents) ---
    "WVC": .custom({ pid in
        selectRibbonTab(pid: pid, name: "View")
        focusRibbonControl(pid: pid, descPrefix: "Switch Sheet View")
    }),
    "WVK": .pressAX("ViewRibbon > Keep"),
    "WVE": .pressAX("ViewRibbon > Exit"),
    "WVN": .pressAX("ViewRibbon > New"),
    "WVO": .pressAX("ViewRibbon > Options"),
    "WL":  .pressAX("ViewRibbon > Normal"),
    "WI":  .pressAX("ViewRibbon > Page Break Preview"),
    "WP1": .pressAX("ViewRibbon > Page Layout"),
    "WC":  .pressAX("ViewRibbon > Custom Views"),
    "WQ":  .custom({ pid in
        selectRibbonTab(pid: pid, name: "View")
        focusRibbonControl(pid: pid, descPrefix: "Zoom")
    }),
    "WJ":  .pressAX("ViewRibbon > Zoom to 100%"),
    "WG":  .pressAX("ViewRibbon > Zoom to Selection"),
    "WN":  .menu(["Window", "New Window"]),
    "WA":  .pressAX("ViewRibbon > Arrange All"),
    "WS":  .pressAX("ViewRibbon > Split"),
    "WH":  .pressAX("ViewRibbon > Hide"),
    "WU1": .pressAX("ViewRibbon > Unhide"),
    "WB":  .pressAX("ViewRibbon > View Side by Side"),
    "WVS": .pressAX("ViewRibbon > Synchronous Scrolling"),
    "WT":  .pressAX("ViewRibbon > Reset Window Position"),

    // Macros popover (Alt + W + ZM -> PM, R2, U2)
    "WZMPM": .pressAX("MacrosPopover > View Macros"),
    "WZMV":  .pressAX("MacrosPopover > View Macros"),
    "WZMR2": .pressAX("MacrosPopover > Record Macro"),
    "WZMR":  .pressAX("MacrosPopover > Record Macro"),
    "WZMU2": .pressAX("MacrosPopover > Use Relative References"),
    "WZMU":  .pressAX("MacrosPopover > Use Relative References"),

    // =========================================================================
    // AUTOMATE TAB (Alt + U)
    // =========================================================================

    // --- 1. NEW SCRIPT (Alt + U + N) ---
    "UNC": .pressAX("New Script > Create in Code Editor"),
    "UNE": .pressAX("New Script > Create in Code Editor"),
    "UN1": .pressAX("New Script > Create in Code Editor"),
    "UNR": .pressAX("New Script > Create from Recording"),
    "UNF": .pressAX("New Script > Create from Recording"),
    "UN2": .pressAX("New Script > Create from Recording"),

    // --- 2. VIEW SCRIPTS (Alt + U + V) ---
    "UVR": .pressAX("View Scripts > Recent Scripts"),
    "UV1": .pressAX("View Scripts > Recent Scripts"),
    "UVW": .pressAX("View Scripts > Scripts from this Workbook"),
    "UVT": .pressAX("View Scripts > Scripts from this Workbook"),
    "UVB": .pressAX("View Scripts > Scripts from this Workbook"),
    "UV2": .pressAX("View Scripts > Scripts from this Workbook"),
    "UVS": .pressAX("View Scripts > Samples"),
    "UVA": .pressAX("View Scripts > Samples"),
    "UVM": .pressAX("View Scripts > Samples"),
    "UV3": .pressAX("View Scripts > Samples"),

    // --- OTHER AUTOMATE TAB CONTROLS ---
    "UT":  .pressAX("AutomateRibbon > Flow Templates"),
]

let targetApps: Set<String> = ["com.microsoft.Excel", "com.microsoft.Powerpoint", "com.microsoft.Word",
                               "com.microsoft.onenote.mac", "com.microsoft.Outlook"]
let tabNames = ["H":"Home", "N":"Insert", "M":"Formulas", "P":"Page Layout",
                "A":"Data", "R":"Review", "W":"View", "U":"Automate"]
let shortcutPrefixes = Set(sequences.keys.flatMap { key in
    (1...key.count).map { String(key.prefix($0)) }
})
let longerPrefixes = Set(sequences.keys.flatMap { key in
    (1..<key.count).map { String(key.prefix($0)) }
})

// MARK: - Accessibility Helpers

// Keep input, Office IPC and AppKit on three separate execution paths.
// All locks protect only this object's plain values, never AX, AppKit or a queue.
private final class Cancellation {
    private let lock = NSLock()
    private var stopped = false
    func cancel() {
        lock.lock()
        stopped = true
        lock.unlock()
    }
    var valid: Bool {
        lock.lock()
        defer { lock.unlock() }
        return !stopped
    }
}

private final class OfficeTurn {
    let cancellation: Cancellation
    private let lock = NSLock()
    private var typed = ""
    // Only the serial action queue touches the AX window.
    var window: AXUIElement?
    var openedPopovers = Set<String>()
    // Configured before dispatch. Only the worker can reject a window.
    var onRejection: (() -> Void)?
    private var blocked = false
    func reject() {
        lock.lock()
        let notify = !blocked
        blocked = true
        lock.unlock()
        if notify { onRejection?() }
    }
    init(_ cancellation: Cancellation) { self.cancellation = cancellation }
    func update(_ level: String) {
        lock.lock()
        typed = level
        lock.unlock()
    }
    func includes(_ prefix: String?) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        guard !blocked else { return false }
        return prefix.map { typed.hasPrefix($0) } ?? true
    }
}

// A read inside a stalled process can fail with cannotComplete. End this
// request on that first failure. Subsequent reads must not multiply the wait.
private final class OfficeRequest {
    @TaskLocal static var current: OfficeRequest?
    let pid: pid_t
    let turn: OfficeTurn
    let required: String?
    let expiry: TimeInterval
    var failed = false
    init(_ pid: pid_t, _ turn: OfficeTurn, _ prefix: String?, seconds: TimeInterval = 2.0) {
        self.pid = pid
        self.turn = turn
        self.required = prefix
        expiry = ProcessInfo.processInfo.systemUptime + seconds
    }
    var valid: Bool {
        !failed && ProcessInfo.processInfo.systemUptime < expiry &&
        turn.cancellation.valid && turn.includes(required)
    }
    func check(_ result: AXError) {
        if result == .cannotComplete || result == .invalidUIElement {
            failed = true
        }
    }
}

// Input-thread ownership. New completed commands may follow one another,
// but any ordinary typing, navigation, mouse click or app switch cancels
// unfinished work, including work that is already waiting on Excel.
private var commandBatch = Cancellation()
private var currentTurn = OfficeTurn(commandBatch)
private func cancelCommands() {
    commandBatch.cancel()
    commandBatch = Cancellation()
    currentTurn = OfficeTurn(commandBatch)
}

private func enqueueOffice(_ pid: pid_t, prefix: String? = nil, _ body: @escaping () -> Void) {
    let job = OfficeRequest(pid, currentTurn, prefix)
    actionQueue.async {
        guard job.turn.cancellation.valid, job.turn.includes(job.required) else { return }
        OfficeRequest.$current.withValue(job) {
            guard job.valid, acceptsOfficeWindow(job) else {
                if job.turn.includes(job.required) { job.turn.reject() }
                return
            }
            body()
        }
    }
}

// This mirror holds no UI objects. The input loop never asks AppKit whether
// a panel is visible and never waits for a window or a ribbon scan.
private final class HintSnapshot {
    private let lock = NSLock()
    private var stamp: Date?
    private var prefix = ""
    private var visible = false
    func update(_ next: Date?, _ level: String = "") {
        lock.lock()
        stamp = next
        prefix = level
        visible = false
        lock.unlock()
    }
    func matches(_ date: Date, _ level: String) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return stamp == date && prefix == level
    }
    func markVisible(_ date: Date) {
        lock.lock()
        if stamp == date { visible = true }
        lock.unlock()
    }
    func isVisible(_ date: Date) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return stamp == date && visible
    }
    var active: Bool {
        lock.lock()
        defer { lock.unlock() }
        return stamp != nil
    }
}

private let hints = HintSnapshot()

private func acceptsOfficeWindow(_ request: OfficeRequest) -> Bool {
    let pid = request.pid
    guard request.valid, NSWorkspace.shared.frontmostApplication?.processIdentifier == pid else { return false }
    let app = AXUIElementCreateApplication(pid)
    let wins = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
    guard !wins.contains(where: { ["AXDialog", "AXSystemDialog"].contains(subrole($0)) }),
          let main = activeStandardWindow(app, wins),
          request.turn.window.map({ CFEqual($0, main) }) ?? true,
          !hasBlockingEditor(main) else {
        request.failed = true
        return false
    }
    if request.turn.window == nil { request.turn.window = main }
    return request.valid && NSWorkspace.shared.frontmostApplication?.processIdentifier == pid
}

private func canAct(_ pid: pid_t) -> Bool {
    guard let job = OfficeRequest.current, job.pid == pid else { return false }
    return acceptsOfficeWindow(job)
}

@discardableResult
func performOfficeAction(_ item: AXUIElement, _ name: CFString) -> AXError {
    guard let job = OfficeRequest.current, canAct(job.pid) else { return .cannotComplete }
    let result = AXUIElementPerformAction(item, name)
    job.check(result)
    return result
}

@discardableResult
func setOfficeAttribute(_ item: AXUIElement, _ name: CFString, _ value: CFTypeRef) -> AXError {
    guard let job = OfficeRequest.current, canAct(job.pid) else { return .cannotComplete }
    let result = AXUIElementSetAttributeValue(item, name, value)
    job.check(result)
    return result
}

func attr(_ e: AXUIElement, _ name: String) -> CFTypeRef? {
    var v: CFTypeRef?
    let request = OfficeRequest.current
    guard request?.valid != false else { return nil }
    let result = AXUIElementCopyAttributeValue(e, name as CFString, &v)
    request?.check(result)
    guard request?.valid != false else { return nil }
    return v
}

func children(_ e: AXUIElement) -> [AXUIElement] { (attr(e, kAXChildrenAttribute) as? [AXUIElement]) ?? [] }
func title(_ e: AXUIElement) -> String { (attr(e, kAXTitleAttribute) as? String) ?? "" }
func role(_ e: AXUIElement) -> String { (attr(e, kAXRoleAttribute) as? String) ?? "" }
func subrole(_ e: AXUIElement) -> String { (attr(e, kAXSubroleAttribute) as? String) ?? "" }

func frameOf(_ e: AXUIElement) -> CGRect? {
    guard let pv = attr(e, kAXPositionAttribute), let sv = attr(e, kAXSizeAttribute) else { return nil }
    var p = CGPoint.zero, sz = CGSize.zero
    guard CFGetTypeID(pv) == AXValueGetTypeID(), CFGetTypeID(sv) == AXValueGetTypeID(),
          AXValueGetValue(pv as! AXValue, .cgPoint, &p), AXValueGetValue(sv as! AXValue, .cgSize, &sz) else { return nil }
    return CGRect(origin: p, size: sz)
}

func entries(_ e: AXUIElement) -> [AXUIElement] {
    children(e).flatMap { role($0) == "AXMenu" ? children($0) : [$0] }
}

func pressMenu(pid: pid_t, path: [String]) {
    let app = AXUIElementCreateApplication(pid)
    guard let raw = attr(app, kAXMenuBarAttribute), CFGetTypeID(raw) == AXUIElementGetTypeID() else { return }
    var cur = raw as! AXUIElement
    // Resolve an exact path before invoking any menu-bar item.
    func sameTitle(_ name: String, _ element: AXUIElement) -> Bool {
        title(element).replacingOccurrences(of: "…", with: "...") == name
    }
    for (i, name) in path.enumerated() {
        let items = entries(cur)
        let exact = items.filter { sameTitle(name, $0) }
        guard exact.count == 1, let next = exact.first,
              (attr(next, kAXEnabledAttribute) as? Bool) != false else { return }
        if i == path.count - 1 {
            _ = performOfficeAction(next, kAXPressAction as CFString)
        }
        cur = next
    }
}

func activeStandardWindow(_ app: AXUIElement, _ wins: [AXUIElement]) -> AXUIElement? {
    for key in [kAXFocusedWindowAttribute, kAXMainWindowAttribute] {
        if let w = attr(app, key), CFGetTypeID(w) == AXUIElementGetTypeID() {
            let win = w as! AXUIElement
            if subrole(win) == "AXStandardWindow" { return win }
        }
    }
    if let mainStd = wins.first(where: { subrole($0) == "AXStandardWindow" && ((attr($0, kAXMainAttribute) as? NSNumber)?.boolValue == true) }) {
        return mainStd
    }
    let candidates = wins.filter { subrole($0) == "AXStandardWindow" }
    return candidates.count == 1 ? candidates.first : nil
}

func isPopupMenuWindow(_ w: AXUIElement) -> Bool {
    return role(w) == "AXWindow" && subrole(w) == "AXUnknown" && !title(w).isEmpty
}

func popupWindowMatches(_ winTitle: String, _ targetTitle: String) -> Bool {
    if winTitle.caseInsensitiveCompare(targetTitle) == .orderedSame { return true }
    // Prevent "Ungroup" from matching "Group", "Compatibility Version" from matching "Compatibility",
    // or "Focus Cell Color" from matching "Focus Cell"
    if targetTitle.caseInsensitiveCompare("Group") == .orderedSame && winTitle.localizedCaseInsensitiveContains("Ungroup") {
        return false
    }
    if targetTitle.caseInsensitiveCompare("Compatibility") == .orderedSame && winTitle.localizedCaseInsensitiveContains("Compatibility Version") {
        return false
    }
    if targetTitle.caseInsensitiveCompare("Focus Cell") == .orderedSame && winTitle.localizedCaseInsensitiveContains("Focus Cell Color") {
        return false
    }
    return winTitle.localizedCaseInsensitiveContains(targetTitle)
}

func hasShowPopover(_ e: AXUIElement, depth: Int = 0) -> Bool {
    if depth > 10 { return false }
    let r = role(e)
    if r == "AXSplitGroup" || r == "AXTable" || r == "AXLayoutArea" { return false }
    if r == "AXPopover" { return true }
    for c in children(e) {
        if hasShowPopover(c, depth: depth + 1) { return true }
    }
    return false
}

func closeShowPopovers(pid: pid_t) {
    let app = AXUIElementCreateApplication(pid)
    let wins = (attr(app,kAXWindowsAttribute) as? [AXUIElement]) ?? []
    guard let main = activeStandardWindow(app,wins), let turn = OfficeRequest.current?.turn else { return }
    for button in ["Show","Macros"] where turn.openedPopovers.contains(button) {
        guard let owned = findRibbonDropdown(main,buttonTitle:button), role(owned) == "AXPopover" else { continue }
        _ = performOfficeAction(owned,kAXCancelAction as CFString)
        turn.openedPopovers.remove(button)
    }
}

// Some Excel versions attach Format's AXMenu directly to the ribbon button.
// Its AXValue can remain 1 after it closes, so check for the actual child.
func ribbonDropdownChild(_ button: AXUIElement, named name: String) -> AXUIElement? {
    children(button).first {
        let kind = role($0)
        return kind == "AXPopover" || kind == "AXMenu"
    }
}

func findRibbonDropdown(_ e: AXUIElement, buttonTitle: String, depth: Int = 0) -> AXUIElement? {
    if depth > 10 { return nil }
    let r = role(e)
    if r == "AXSplitGroup" || r == "AXTable" || r == "AXToolbar" || r == "AXLayoutArea" { return nil }
    if (r == "AXMenuButton" || r == "AXPopUpButton") &&
       (title(e) == buttonTitle || (attr(e, kAXDescriptionAttribute) as? String) == buttonTitle) {
        return ribbonDropdownChild(e, named: buttonTitle)
    }
    for c in children(e) {
        if let found = findRibbonDropdown(c, buttonTitle: buttonTitle, depth: depth + 1) { return found }
    }
    return nil
}

func attachedFormatMenu(_ app: AXUIElement, _ wins: [AXUIElement]) -> AXUIElement? {
    guard let main = activeStandardWindow(app, wins) else { return nil }
    return findRibbonDropdown(main, buttonTitle: "Format")
}

@discardableResult
func openRibbonPopover(pid: pid_t, buttonTitle: String, tab: String = "View") -> Bool {
    let app = AXUIElementCreateApplication(pid)
    let wins = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
    guard let main = activeStandardWindow(app, wins) else { return false }
    guard !hasBlockingEditor(main) else { return false }
    selectRibbonTab(pid: pid, name: tab)
    if findRibbonDropdown(main, buttonTitle: buttonTitle) != nil { return true }
    var targetBtn: AXUIElement? = nil
    func findBtn(_ e: AXUIElement, depth: Int = 0) {
        if targetBtn != nil || depth > 10 { return }
        let r = role(e)
        if r == "AXSplitGroup" || r == "AXTable" || r == "AXToolbar" || r == "AXLayoutArea" { return }
        if (r == "AXMenuButton" || r == "AXPopUpButton") && title(e) == buttonTitle {
            targetBtn = e
            return
        }
        for c in children(e) { findBtn(c, depth: depth + 1) }
    }
    findBtn(main)
    guard let btn = targetBtn else { return false }
    if children(btn).contains(where: { role($0) == "AXPopover" }) { return true }
    let result = performOfficeAction(btn, "AXShowMenu" as CFString)
    if result == .actionUnsupported || result == .notImplemented {
        _ = performOfficeAction(btn, kAXPressAction as CFString)
    }
    OfficeRequest.current?.turn.openedPopovers.insert(buttonTitle)
    for _ in 0..<8 {
        usleep(25_000)
        if findRibbonDropdown(main, buttonTitle: buttonTitle) != nil { return true }
    }
    return findRibbonDropdown(main, buttonTitle: buttonTitle) != nil
}

@discardableResult
func openShowPopover(pid: pid_t) -> Bool {
    return openRibbonPopover(pid: pid, buttonTitle: "Show", tab: "View")
}

@discardableResult
func openMacrosPopover(pid: pid_t) -> Bool {
    return openRibbonPopover(pid: pid, buttonTitle: "Macros", tab: "View")
}

@discardableResult
func openFocusCellMenu(pid: pid_t) -> Bool {
    let app = AXUIElementCreateApplication(pid)
    let initialWins = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
    if initialWins.contains(where: { isPopupMenuWindow($0) && popupWindowMatches(title($0), "Focus Cell") }) {
        return true
    }
    _ = openShowPopover(pid: pid)
    let wins = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
    guard let main = activeStandardWindow(app, wins) else { return false }
    var fcBtn: AXUIElement? = nil
    func findFC(_ e: AXUIElement, depth: Int = 0) {
        if fcBtn != nil || depth > 12 { return }
        let r = role(e)
        if r == "AXSplitGroup" || r == "AXTable" || r == "AXToolbar" || r == "AXLayoutArea" { return }
        if (r == "AXMenuButton" || r == "AXPopUpButton") && title(e) == "Focus Cell" {
            fcBtn = e
            return
        }
        for c in children(e) { findFC(c, depth: depth + 1) }
    }
    findFC(main)
    guard let btn = fcBtn else { return false }
    let result = performOfficeAction(btn, "AXShowMenu" as CFString)
    if result == .actionUnsupported || result == .notImplemented {
        _ = performOfficeAction(btn, kAXPressAction as CFString)
    }
    for _ in 0..<8 {
        usleep(25_000)
        let wNow = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
        if wNow.contains(where: { isPopupMenuWindow($0) && popupWindowMatches(title($0), "Focus Cell") }) {
            return true
        }
    }
    return false
}

func switchWindowBadgeKey(forIndex idx: Int, title t: String) -> String {
    if t.localizedCaseInsensitiveContains("More") && !t.first!.isNumber {
        return "M"
    }
    if idx >= 1 && idx <= 9 {
        return "\(idx)"
    } else if idx == 10 {
        return "0"
    } else {
        let extraKeys = ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "N", "O", "P", "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z"]
        let offset = idx - 11
        if offset >= 0 && offset < extraKeys.count {
            return extraKeys[offset]
        }
        return "\(idx)"
    }
}

func getSwitchWindowsPopupItems(pid: pid_t) -> [(key: String, element: AXUIElement, frame: CGRect?)] {
    let app = AXUIElementCreateApplication(pid)
    let wins = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
    var result: [(key: String, element: AXUIElement, frame: CGRect?)] = []
    for w in wins {
        if subrole(w) == "AXStandardWindow" { continue }
        if popupWindowMatches(title(w), "Switch Windows") {
            var idx = 0
            func walk(_ e: AXUIElement, depth: Int = 0) {
                if depth > 8 { return }
                if role(e) == "AXMenuButton" {
                    let t = title(e).trimmingCharacters(in: .whitespacesAndNewlines)
                    if !t.isEmpty {
                        idx += 1
                        let digits = String(t.prefix(while: { $0.isNumber }))
                        let itemNum = Int(digits) ?? idx
                        let key = switchWindowBadgeKey(forIndex: itemNum, title: t)
                        result.append((key: key, element: e, frame: frameOf(e)))
                    }
                }
                for c in children(e) { walk(c, depth: depth + 1) }
            }
            walk(w)
            break
        }
    }
    return result
}

func validSwitchWindowsKeys(pid: pid_t) -> [String] {
    let popupItems = getSwitchWindowsPopupItems(pid: pid)
    if !popupItems.isEmpty {
        return popupItems.map { $0.key }
    }
    // Fallback if user typed the window number before Switch Windows finished opening on actionQueue:
    // match the exact count of currently open Excel workbook windows (AXStandardWindow)
    let app = AXUIElementCreateApplication(pid)
    let wins = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
    let stdCount = wins.filter { role($0) == "AXWindow" && subrole($0) == "AXStandardWindow" }.count
    guard stdCount >= 1 else { return [] }
    return (1...stdCount).map { switchWindowBadgeKey(forIndex: $0, title: "\($0)") }
}

func collectSwitchWindowsBadges(pid: pid_t) -> [(String, CGRect)] {
    let items = getSwitchWindowsPopupItems(pid: pid)
    var hits: [(String, CGRect)] = []
    for item in items {
        if let f = item.frame, f.width > 0 && f.height > 0 {
            let w: CGFloat = item.key.count > 1 ? 22 : 16
            let badgeFrame = CGRect(x: f.minX + 8, y: f.midY - 8, width: w, height: 16)
            hits.append((item.key, badgeFrame))
        }
    }
    return hits
}

func switchExcelWindowByKey(pid: pid_t, key: String) {
    enqueueOffice(pid) {
        var items = getSwitchWindowsPopupItems(pid: pid)
        if items.isEmpty {
            _ = openRibbonMenu(pid: pid, name: "Switch Windows", tab: "View")
            for _ in 0..<8 {
                guard OfficeRequest.current?.valid == true else { return }
                usleep(25_000)
                items = getSwitchWindowsPopupItems(pid: pid)
                if !items.isEmpty { break }
            }
        }
        let matches = items.filter { $0.key.caseInsensitiveCompare(key) == .orderedSame }
        if matches.count == 1, let match = matches.first,
           (attr(match.element, kAXEnabledAttribute) as? Bool) != false {
            _ = performOfficeAction(match.element, kAXPressAction as CFString)
        }
    }
}

func hasExcelKeyTips(_ wins: [AXUIElement]) -> Bool {
    return wins.contains { role($0) == "AXStaticText" }
}

// Leave uncommitted formulas and modal sheets to Excel and its add-ins.
func hasBlockingEditor(_ window: AXUIElement) -> Bool {
    children(window).contains { item in
        let r = role(item)
        return r == "AXSheet" || (r == "AXButton" &&
            (attr(item, kAXDescriptionAttribute) as? String)?.lowercased() == "enter formula" &&
            attr(item, kAXEnabledAttribute) as? Bool == true)
    }
}

func selectRibbonTab(pid: pid_t, name: String) {
    let app = AXUIElementCreateApplication(pid)
    let wins = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
    guard let main = activeStandardWindow(app, wins) else { return }
    guard !hasBlockingEditor(main) else { return }
    var tabElem: AXUIElement? = nil
    func findTab(_ e: AXUIElement, depth: Int = 0) {
        if tabElem != nil || depth > 8 { return }
        let r = role(e)
        if r == "AXSplitGroup" || r == "AXTable" { return }
        if (r == "AXRadioButton" || r == "AXTabButton") && title(e) == name {
            tabElem = e
            return
        }
        for c in children(e) { findTab(c, depth: depth + 1) }
    }
    // Look at the tab buttons before traversing the potentially large current tab.
    if let ribbon = children(main).first(where: { role($0) == "AXTabGroup" }) {
        tabElem = children(ribbon).first { candidate in
            let r = role(candidate)
            return (r == "AXRadioButton" || r == "AXTabButton") && title(candidate) == name
        }
    }
    if tabElem == nil { findTab(main) }
    if let t = tabElem {
        let v = (attr(t, kAXValueAttribute) as? Int) ?? ((attr(t, kAXValueAttribute) as? String) == "1" ? 1 : 0)
        if v != 1 {
            performOfficeAction(t, kAXPressAction as CFString)
        }
    }
}

func pressAXNamedItem(pid: pid_t, name: String) -> Bool {
    var requiredWindowTitle: String? = nil
    var actualName = name
    if name.contains(" > ") {
        let parts = name.components(separatedBy: " > ")
        if parts.count == 2 {
            requiredWindowTitle = parts[0]
            actualName = parts[1]
        }
    }
    if requiredWindowTitle == "InsertRibbon" {
        selectRibbonTab(pid: pid, name: "Insert")
    } else if requiredWindowTitle == "DrawRibbon" {
        selectRibbonTab(pid: pid, name: "Draw")
    } else if requiredWindowTitle == "PageLayoutRibbon" {
        selectRibbonTab(pid: pid, name: "Page Layout")
    } else if requiredWindowTitle == "FormulasRibbon" {
        selectRibbonTab(pid: pid, name: "Formulas")
    } else if requiredWindowTitle == "DataRibbon" {
        selectRibbonTab(pid: pid, name: "Data")
    } else if requiredWindowTitle == "ReviewRibbon" {
        selectRibbonTab(pid: pid, name: "Review")
    } else if requiredWindowTitle == "ViewRibbon" {
        selectRibbonTab(pid: pid, name: "View")
    } else if requiredWindowTitle == "AutomateRibbon" {
        selectRibbonTab(pid: pid, name: "Automate")
    } else if requiredWindowTitle == "ShowPopover" {
        _ = openShowPopover(pid: pid)
    } else if requiredWindowTitle == "MacrosPopover" {
        _ = openMacrosPopover(pid: pid)
    }

    let app = AXUIElementCreateApplication(pid)
    // ONLY search AXWindows (never AXMenuBar to avoid triggering menu items like Format -> Conditional Formatting... which opens Manage Rules)
    let wins = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
    var target: AXUIElement? = nil
    var disabledTarget: AXUIElement? = nil

    func searchWindow(_ e: AXUIElement, depth: Int = 0, skipTabs: Bool = false, allowFuzzy: Bool = false) {
        if target != nil || depth > 8 { return }
        let r = role(e)
        if r == "AXSplitGroup" || r == "AXTable" || r == "AXToolbar" { return } // Skip spreadsheet grid & QAT
        if skipTabs && (r == "AXRadioButton" || r == "AXTabButton") { return }
        if r != "AXWindow" && r != "AXGroup" {
            let t = title(e)
            let d = (attr(e, kAXDescriptionAttribute) as? String) ?? ""
            let tNorm = t.replacingOccurrences(of: "\u{2011}", with: "-").replacingOccurrences(of: "\u{2026}", with: "...")
            let dNorm = d.replacingOccurrences(of: "\u{2011}", with: "-").replacingOccurrences(of: "\u{2026}", with: "...")
            let dFirstLine = dNorm.components(separatedBy: "\n").first ?? dNorm
            let nameNorm = actualName.replacingOccurrences(of: "\u{2011}", with: "-").replacingOccurrences(of: "\u{2026}", with: "...")
            var matches = (t == actualName || d == actualName || tNorm == nameNorm || dNorm == nameNorm || dFirstLine == nameNorm ||
               (nameNorm.hasSuffix("...") && (t == actualName || d == actualName || tNorm == nameNorm || dNorm == nameNorm)) ||
               (t == actualName.replacingOccurrences(of: "...", with: "")) ||
               (d == actualName.replacingOccurrences(of: "...", with: "")) ||
               (tNorm == nameNorm.replacingOccurrences(of: "...", with: "")) ||
               (dNorm == nameNorm.replacingOccurrences(of: "...", with: "")))
            if !matches && allowFuzzy {
                if actualName == "Sort A to Z" {
                    matches = (t == "Sort Smallest to Largest" || t == "Sort Oldest to Newest" ||
                               d == "Sort Smallest to Largest" || d == "Sort Oldest to Newest")
                } else if actualName == "Sort Z to A" {
                    matches = (t == "Sort Largest to Smallest" || t == "Sort Newest to Oldest" ||
                               d == "Sort Largest to Smallest" || d == "Sort Newest to Oldest")
                } else if (actualName == "Clear Comments and Notes" && (t == "Clear Comments" || d == "Clear Comments" || t.contains("Comments") || d.contains("Comments"))) ||
                          (actualName == "Clear Comments" && (t == "Clear Comments and Notes" || d == "Clear Comments and Notes" || t.contains("Comments") || d.contains("Comments"))) {
                    matches = true
                } else if (actualName == "Clear Hyperlinks" || actualName == "Clear Formats" || actualName == "Clear Contents" || actualName == "Clear All") && !t.hasPrefix("Set ") && (t.contains(actualName.replacingOccurrences(of: "Clear ", with: "")) || d.contains(actualName.replacingOccurrences(of: "Clear ", with: ""))) {
                    matches = true
                } else if actualName == "Remove Hyperlinks" && (t.contains("Hyperlink") || d.contains("Hyperlink")) {
                    matches = true
                } else if actualName == "Lock Cell" && (t.contains("Lock") || d.contains("Lock")) {
                    matches = true
                } else if actualName == "Merge & Center" && ((t.contains("Merge") && t.contains("Center")) || (d.contains("Merge") && d.contains("Center"))) {
                    matches = true
                } else if actualName == "Merge Across" && (t.contains("Across") || d.contains("Across")) {
                    matches = true
                } else if actualName == "Merge Cells" && ((t.contains("Merge") && !t.contains("Across") && !t.contains("Center") && !t.contains("Unmerge")) || (d.contains("Merge") && !d.contains("Across") && !d.contains("Center") && !d.contains("Unmerge"))) {
                    matches = true
                } else if actualName == "Unmerge Cells" && (t.contains("Unmerge") || d.contains("Unmerge")) {
                    matches = true
                } else if actualName == "Center Across Selection" && (t.contains("Center Across") || d.contains("Center Across")) {
                    matches = true
                } else if actualName == "New Note" && (t == "Edit Note" || d == "Edit Note") {
                    matches = true
                } else if actualName == "Protect Sheet" && (t == "Unprotect Sheet" || d == "Unprotect Sheet") {
                    matches = true
                } else if actualName == "Freeze Panes" && (t == "Unfreeze Panes" || d == "Unfreeze Panes") {
                    matches = true
                } else if actualName == "Record Macro" && (t == "Stop Recording" || d == "Stop Recording") {
                    matches = true
                }
            }
            if matches {
                let enabled = (attr(e, kAXEnabledAttribute) as? Bool) ?? true
                if enabled {
                    target = e
                    return
                } else if disabledTarget == nil {
                    disabledTarget = e
                }
            }
        }
        for c in children(e) { searchWindow(c, depth: depth + 1, skipTabs: skipTabs, allowFuzzy: allowFuzzy) }
    }

    func searchTargetWindow(_ w: AXUIElement, skipTabs: Bool = false) {
        searchWindow(w, skipTabs: skipTabs, allowFuzzy: false)
        if target == nil && parentMenuForPopupItem(name) != "Clear" {
            searchWindow(w, skipTabs: skipTabs, allowFuzzy: true)
        }
    }

    if requiredWindowTitle == "ShowPopover" || requiredWindowTitle == "MacrosPopover" {
        let btnTitle = (requiredWindowTitle == "MacrosPopover") ? "Macros" : "Show"
        if let active = activeStandardWindow(app, wins), let pop = findRibbonDropdown(active, buttonTitle: btnTitle) {
            searchTargetWindow(pop)
        }
    } else if let reqWin = requiredWindowTitle, reqWin != "InsertRibbon" && reqWin != "DrawRibbon" && reqWin != "PageLayoutRibbon" && reqWin != "FormulasRibbon" && reqWin != "DataRibbon" && reqWin != "ReviewRibbon" && reqWin != "ViewRibbon" && reqWin != "AutomateRibbon" {
        let lookupWin: String
        switch reqWin {
        case "PageOrientation": lookupWin = "Orientation"
        case "FormulasAutoSum": lookupWin = "AutoSum"
        case "DataFromPicture": lookupWin = "From Picture"
        case "ReviewNotes": lookupWin = "Notes"
        case "MoreFnStatistical": lookupWin = "Statistical"
        case "MoreFnEngineering": lookupWin = "Engineering"
        case "MoreFnCube": lookupWin = "Cube"
        case "MoreFnInformation": lookupWin = "Information"
        case "MoreFnCompatibility": lookupWin = "Compatibility"
        case "MoreFnWeb": lookupWin = "Web"
        default: lookupWin = reqWin
        }
        // An unowned floating window is ambiguous when other workbooks are open.
        if wins.filter({ subrole($0) == "AXStandardWindow" }).count == 1 {
            let popups = wins.filter { isPopupMenuWindow($0) && popupWindowMatches(title($0),lookupWin) }
            if popups.count == 1, let popup = popups.first { searchTargetWindow(popup) }
        }
        if target == nil, let main = activeStandardWindow(app, wins),
           let menu = findRibbonDropdown(main, buttonTitle: lookupWin) {
            searchTargetWindow(menu)
        }
    } else if requiredWindowTitle == "InsertRibbon" || requiredWindowTitle == "DrawRibbon" || requiredWindowTitle == "PageLayoutRibbon" || requiredWindowTitle == "FormulasRibbon" || requiredWindowTitle == "DataRibbon" || requiredWindowTitle == "ReviewRibbon" || requiredWindowTitle == "ViewRibbon" || requiredWindowTitle == "AutomateRibbon" {
        if let active = activeStandardWindow(app, wins) {
            searchTargetWindow(active, skipTabs: true)
        }
    } else {
        // Unrelated workbooks and similarly named floating controls are never candidates.
        if let parent = parentMenuForPopupItem(name), wins.filter({ subrole($0) == "AXStandardWindow" }).count == 1 {
            let popups = wins.filter { isPopupMenuWindow($0) && popupWindowMatches(title($0),parent) }
            if popups.count == 1, let popup = popups.first { searchTargetWindow(popup) }
        }
        // Office also exposes menus directly under the ribbon button, even
        // inside the collapsed Editing group. Stay within that parent.
        if target == nil, let parent = parentMenuForPopupItem(name),
           let main = activeStandardWindow(app, wins),
           let menu = findRibbonDropdown(main, buttonTitle: parent) {
            searchTargetWindow(menu)
        }

        // 2. Search main window ribbon ONLY for direct ribbon controls (never for popup menu items)
        if target == nil && parentMenuForPopupItem(name) == nil {
            if let active = activeStandardWindow(app, wins) {
                searchTargetWindow(active, skipTabs: true)
            }
        }
    }

    if let item = target {
        // The search may be retried. Never issue a second press just
        // because the first reply was slow or ambiguous.
        _ = performOfficeAction(item, kAXPressAction as CFString)
        return true
    }
    if disabledTarget != nil {
        // Stop retries when Office explicitly marks an item unavailable.
        return true
    }
    return false
}

let insertTabMenus: Set<String> = [
    "Forms", "From Picture", "Pictures", "3D Models", "SmartArt", "Sparklines",
    "Shapes", "Screenshot", "Recommended Charts", "Column", "Line", "Pie",
    "Hierarchy", "Statistical", "X Y (Scatter)", "Waterfall", "Combo", "Maps",
    "WordArt", "Equation"
]

let drawTabMenus: Set<String> = [
    "Eraser", "Add"
]

let pageLayoutTabMenus: Set<String> = [
    "Themes", "Colors", "Fonts", "Margins", "PageOrientation", "Size", "Print Area", "Breaks"
]

let formulasTabMenus: Set<String> = [
    "FormulasAutoSum", "Recently Used", "Financial", "Logical", "Text",
    "Date & Time", "Lookup & Reference", "Math & Trig", "More Functions",
    "Define Name", "Use in Formula", "Remove Arrows", "Error Checking", "Calculation Options"
]

let dataTabMenus: Set<String> = [
    "Get Data (Power Query)", "DataFromPicture", "Refresh All",
    "Data Validation", "What-If Analysis", "Group", "Ungroup"
]

let reviewTabMenus: Set<String> = [
    "Check Accessibility", "ReviewNotes", "Restrict Permission", "Hide Ink"
]

let viewTabMenus: Set<String> = [
    "Show", "Freeze Panes", "Switch Windows", "Macros"
]

let automateTabMenus: Set<String> = [
    "New Script", "View Scripts"
]

func focusFirstGalleryItemIfNeeded(_ popupWin: AXUIElement, menuName: String) {
    guard menuName == "Themes" || menuName == "Format as Table" || menuName == "Cell Styles" || menuName == "Focus Cell Color" else { return }
    var firstRadio: AXUIElement? = nil
    func findRadio(_ e: AXUIElement, depth: Int = 0) {
        if firstRadio != nil || depth > 8 { return }
        if role(e) == "AXRadioButton" {
            firstRadio = e
            return
        }
        for c in children(e) { findRadio(c, depth: depth + 1) }
    }
    findRadio(popupWin)
    if let r = firstRadio {
        setOfficeAttribute(r, kAXFocusedAttribute as CFString, kCFBooleanTrue)
    }
}

@discardableResult
func openRibbonMenu(pid: pid_t, name: String, tab: String? = nil) -> Bool {
    let requiredTab = tab ?? (insertTabMenus.contains(name) ? "Insert" : (drawTabMenus.contains(name) ? "Draw" : (pageLayoutTabMenus.contains(name) ? "Page Layout" : (formulasTabMenus.contains(name) ? "Formulas" : (dataTabMenus.contains(name) ? "Data" : (reviewTabMenus.contains(name) ? "Review" : (viewTabMenus.contains(name) ? "View" : (automateTabMenus.contains(name) ? "Automate" : "Home"))))))))
    let actualMenuName = (name == "PageOrientation") ? "Orientation" : ((name == "FormulasAutoSum") ? "AutoSum" : ((name == "DataFromPicture") ? "From Picture" : ((name == "ReviewNotes") ? "Notes" : name)))
    let app = AXUIElementCreateApplication(pid)
    let initialWins = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
    if let main = activeStandardWindow(app, initialWins), hasBlockingEditor(main) { return false }
    if let existingPopup = initialWins.first(where: { isPopupMenuWindow($0) && popupWindowMatches(title($0), actualMenuName) }) {
        focusFirstGalleryItemIfNeeded(existingPopup, menuName: actualMenuName)
        return true
    }
    // Dismiss Excel native KeyTips before opening Insert/Draw/Page Layout/Formulas/Data/Review/View/Automate tab dropdowns so native KeyTips don't block popup interaction
    if (requiredTab == "Insert" || requiredTab == "Draw" || requiredTab == "Page Layout" || requiredTab == "Formulas" || requiredTab == "Data" || requiredTab == "Review" || requiredTab == "View" || requiredTab == "Automate") && hasExcelKeyTips(initialWins) {
        postKeyToPid(53, pid: pid)
        usleep(30_000)
    }

    var requestedEditing = false
    for attempt in 0..<6 {
        guard OfficeRequest.current?.valid != false, NSWorkspace.shared.frontmostApplication?.processIdentifier == pid else { return false }
        let wins = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
        if let existingPopup = wins.first(where: { isPopupMenuWindow($0) && popupWindowMatches(title($0), actualMenuName) }) {
            focusFirstGalleryItemIfNeeded(existingPopup, menuName: actualMenuName)
            return true
        }
        guard let main = activeStandardWindow(app, wins) else {
            usleep(30_000)
            continue
        }
        guard !hasBlockingEditor(main) else { return false }
        selectRibbonTab(pid: pid, name: requiredTab)
        var target: AXUIElement? = nil
        let nameNorm = actualMenuName.replacingOccurrences(of: "\u{2011}", with: "-")
        var editingGroup: AXUIElement?
        func findMenuBtn(_ e: AXUIElement, depth: Int = 0) {
            if target != nil || depth > 10 { return }
            let r = role(e)
            if r == "AXSplitGroup" || r == "AXTable" || r == "AXToolbar" { return }
            if r == "AXMenuButton" || r == "AXPopUpButton" {
                let t = title(e)
                let d = (attr(e, kAXDescriptionAttribute) as? String) ?? ""
                let tNorm = t.replacingOccurrences(of: "\u{2011}", with: "-")
                if t == "Editing" || d == "Editing" { editingGroup = e }
                if t == actualMenuName || d == actualMenuName || tNorm == nameNorm {
                    target = e
                    return
                }
            }
            for c in children(e) { findMenuBtn(c, depth: depth + 1) }
        }
        findMenuBtn(main)
        if target == nil && !requestedEditing && requiredTab == "Home",
           ["Clear", "AutoSum", "Sort & Filter", "Fill", "Find & Select"].contains(actualMenuName),
           let group = editingGroup, (attr(group, kAXEnabledAttribute) as? Bool) != false {
            requestedEditing = true
            if ribbonDropdownChild(group, named: "Editing") == nil {
                _ = performOfficeAction(group, kAXPressAction as CFString)
            }
            for _ in 0..<6 {
                if let popover = ribbonDropdownChild(group, named: "Editing") {
                    findMenuBtn(popover)
                    if target != nil { break }
                }
                usleep(25_000)
            }
        }
        if target == nil {
            selectRibbonTab(pid: pid, name: requiredTab)
            usleep(40_000)
            findMenuBtn(main)
        }
        if let btn = target {
            if ribbonDropdownChild(btn, named: actualMenuName) != nil { return true }
            if (attr(btn, kAXEnabledAttribute) as? Bool) != false {
                if actualMenuName == "Format" {
                    // Excel exposes Press on this button. A timeout can mean the
                    // menu is already tracking input, so don't press it again.
                    let result = performOfficeAction(btn, kAXPressAction as CFString)
                    if result == .actionUnsupported || result == .notImplemented {
                        _ = performOfficeAction(btn, "AXShowMenu" as CFString)
                    }
                } else {
                    let result = performOfficeAction(btn, "AXShowMenu" as CFString)
                    if result != .success && result != .cannotComplete &&
                        ribbonDropdownChild(btn, named: actualMenuName) == nil {
                        _ = performOfficeAction(btn, kAXPressAction as CFString)
                    }
                }
                for _ in 0..<6 {
                    usleep(25_000)
                    if ribbonDropdownChild(btn, named: actualMenuName) != nil { return true }
                    let wNow = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
                    if let openedPopup = wNow.first(where: { isPopupMenuWindow($0) }) {
                        focusFirstGalleryItemIfNeeded(openedPopup, menuName: actualMenuName)
                        return true
                    }
                }
                // Do not toggle a slow menu closed by pressing its button again.
                return false
            }
            return false
        }
        if attempt < 5 { usleep(30_000) }
    }
    return false
}

func focusRibbonControl(pid: pid_t, descPrefix: String) {
    let app = AXUIElementCreateApplication(pid)
    let wins = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
    guard let mainWin = activeStandardWindow(app, wins) else { return }
    var target: AXUIElement? = nil
    func findTarget(_ e: AXUIElement, depth: Int = 0) {
        if target != nil || depth > 8 { return }
        let d = (attr(e, kAXDescriptionAttribute) as? String) ?? ""
        let r = role(e)
        if r == "AXComboBox" && d.hasPrefix(descPrefix) {
            target = e
            return
        }
        for c in children(e) { findTarget(c, depth: depth + 1) }
    }
    for _ in 0..<8 {
        findTarget(mainWin)
        if target != nil { break }
        usleep(25_000)
    }
    if let t = target {
        print("[AltKeys] Focused ribbon control: \(descPrefix)")
        setOfficeAttribute(t, kAXFocusedAttribute as CFString, kCFBooleanTrue)
        let val = (attr(t, kAXValueAttribute) as? String) ?? ""
        var range = CFRange(location: 0, length: val.utf16.count)
        if let valRange = AXValueCreate(.cfRange, &range) {
            setOfficeAttribute(t, kAXSelectedTextRangeAttribute as CFString, valRange)
        }
    } else {
        print("[AltKeys] Failed to find ribbon control: \(descPrefix)")
    }
}

// The Page Layout tab has two controls called View and two called Print.
// Their accessibility help distinguishes gridlines from row/column headings.
func pressPageLayoutCheck(pid: pid_t, help: String) {
    let app = AXUIElementCreateApplication(pid)
    let wins = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
    guard let main = activeStandardWindow(app, wins),
          let ribbon = children(main).first(where: { role($0) == "AXTabGroup" }) else { return }
    var targets: [AXUIElement] = []
    func visit(_ e: AXUIElement, _ depth: Int) {
        if depth > 7 { return }
        if role(e) == "AXCheckBox" && attr(e, kAXHelpAttribute) as? String == help {
            targets.append(e)
            return
        }
        for c in children(e) { visit(c, depth + 1) }
    }
    visit(ribbon, 0)
    guard targets.count == 1, let item = targets.first,
          NSWorkspace.shared.frontmostApplication?.processIdentifier == pid,
          (attr(item, kAXEnabledAttribute) as? Bool) != false else { return }
    _ = performOfficeAction(item, kAXPressAction as CFString)
}

func pressFormatPainter(pid: pid_t) {
    let app = AXUIElementCreateApplication(pid)
    let wins = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
    guard let mainWin = activeStandardWindow(app, wins) else { return }
    var target: AXUIElement? = nil
    func findPainter(_ e: AXUIElement, depth: Int = 0) {
        if target != nil || depth > 8 { return }
        if role(e) == "AXCheckBox" && title(e) == "Format" {
            target = e
            return
        }
        for c in children(e) { findPainter(c, depth: depth + 1) }
    }
    findPainter(mainWin)
    if let t = target {
        performOfficeAction(t, kAXPressAction as CFString)
    }
}

func postKeyToPid(_ vk: CGKeyCode, pid: pid_t, flags: CGEventFlags = []) {
    guard canAct(pid) else { return }
    let down = CGEvent(keyboardEventSource: nil, virtualKey: vk, keyDown: true)
    down?.flags = flags
    let up = CGEvent(keyboardEventSource: nil, virtualKey: vk, keyDown: false)
    up?.flags = flags
    down?.setIntegerValueField(.eventSourceUserData, value: altKeysEventTag)
    up?.setIntegerValueField(.eventSourceUserData, value: altKeysEventTag)
    down?.postToPid(pid)
    usleep(15_000)
    up?.postToPid(pid)
}

func send(_ code: CGKeyCode, _ flags: CGEventFlags) {
    guard let job = OfficeRequest.current else { return }
    postKeyToPid(code, pid: job.pid, flags: flags)
}

func parentMenuForPopupItem(_ name: String) -> String? {
    if name.hasPrefix("Forms > ") { return "Forms" }
    if name.hasPrefix("From Picture > ") { return "From Picture" }
    if name.hasPrefix("Pictures > ") || name.hasPrefix("Place in Cell > ") || name.hasPrefix("Place over Cells > ") { return "Pictures" }
    if name.hasPrefix("3D Models > ") { return "3D Models" }
    if name.hasPrefix("SmartArt > ") { return "SmartArt" }
    if name.hasPrefix("Sparklines > ") { return "Sparklines" }
    if name.hasPrefix("Eraser > ") { return "Eraser" }
    if name.hasPrefix("Add > ") { return "Add" }
    if name.hasPrefix("Themes > ") { return "Themes" }
    if name.hasPrefix("Margins > ") { return "Margins" }
    if name.hasPrefix("PageOrientation > ") { return "PageOrientation" }
    if name.hasPrefix("Print Area > ") { return "Print Area" }
    if name.hasPrefix("Breaks > ") { return "Breaks" }
    if name.hasPrefix("FormulasAutoSum > ") { return "FormulasAutoSum" }
    if name.hasPrefix("Recently Used > ") { return "Recently Used" }
    if name.hasPrefix("Financial > ") { return "Financial" }
    if name.hasPrefix("Logical > ") { return "Logical" }
    if name.hasPrefix("Text > ") { return "Text" }
    if name.hasPrefix("Date & Time > ") { return "Date & Time" }
    if name.hasPrefix("Lookup & Reference > ") { return "Lookup & Reference" }
    if name.hasPrefix("Math & Trig > ") { return "Math & Trig" }
    if name.hasPrefix("More Functions > ") ||
       name.hasPrefix("MoreFnStatistical > ") ||
       name.hasPrefix("MoreFnEngineering > ") ||
       name.hasPrefix("MoreFnCube > ") ||
       name.hasPrefix("MoreFnInformation > ") ||
       name.hasPrefix("MoreFnCompatibility > ") ||
       name.hasPrefix("MoreFnWeb > ") {
        return "More Functions"
    }
    if name.hasPrefix("Define Name > ") { return "Define Name" }
    if name.hasPrefix("Remove Arrows > ") { return "Remove Arrows" }
    if name.hasPrefix("Error Checking > ") { return "Error Checking" }
    if name.hasPrefix("Calculation Options > ") || name.hasPrefix("Compatibility Version > ") { return "Calculation Options" }
    if name.hasPrefix("Get Data (Power Query) > ") { return "Get Data (Power Query)" }
    if name.hasPrefix("DataFromPicture > ") { return "DataFromPicture" }
    if name.hasPrefix("Refresh All > ") { return "Refresh All" }
    if name.hasPrefix("Data Validation > ") { return "Data Validation" }
    if name.hasPrefix("What-If Analysis > ") { return "What-If Analysis" }
    if name.hasPrefix("Group > ") { return "Group" }
    if name.hasPrefix("Ungroup > ") { return "Ungroup" }
    if name.hasPrefix("Check Accessibility > ") { return "Check Accessibility" }
    if name.hasPrefix("ReviewNotes > ") { return "ReviewNotes" }
    if name.hasPrefix("Restrict Permission > ") { return "Restrict Permission" }
    if name.hasPrefix("Hide Ink > ") { return "Hide Ink" }
    if name.hasPrefix("Focus Cell > ") { return "Focus Cell" }
    if name.hasPrefix("Freeze Panes > ") { return "Freeze Panes" }
    if name.hasPrefix("New Script > ") { return "New Script" }
    if name.hasPrefix("View Scripts > ") { return "View Scripts" }
    switch name {
    case "Highlight Cells Rules", "Top/Bottom Rules", "Data Bars", "Color Scales", "Icon Sets",
         "New Rule...", "Clear Rules", "Manage Rules...",
         "Greater Than...", "Less Than...", "Between...", "Equal To...",
         "Text that Contains...", "A Date Occurring...", "Duplicate Values...",
         "Top 10 Items...", "Top 10 %...", "Top 10%...", "Bottom 10 Items...", "Bottom 10 %...", "Bottom 10%...",
         "Above Average...", "Below Average...", "More Rules...",
         "Clear Rules from Selected Cells", "Clear Rules from Entire Sheet", "Clear Rules from This Table",
         "Clear Rules from This PivotTable":
        return "Conditional Formatting"
    case "Bottom Border", "Top Border", "Left Border", "Right Border", "No Border",
         "All Borders", "Outside Borders", "Thick Box Border", "Bottom Double Border",
         "Thick Bottom Border", "Top and Bottom Border", "Top and Thick Bottom Border",
         "Top and Double Bottom Border", "Draw Border", "Draw Border Grid", "Erase Border",
         "Line Color", "Line Style", "More Borders...":
        return "Borders"
    case "Merge & Center", "Merge Across", "Merge Cells", "Unmerge Cells", "Center Across Selection":
        return "Merge & Center"
    case "Find...", "Replace...", "Go To...", "Go To Special...", "Formulas", "Notes",
         "Conditional Formatting", "Constants", "Data Validation", "Select Objects", "Selection Pane...":
        return "Find & Select"
    case "Sum", "Average", "Count Numbers", "Max", "Min", "More Functions...":
        return "AutoSum"
    case "Wrap Text", "Shrink Text to Fit":
        return "Wrap Text"
    case "Sort A to Z", "Sort Z to A", "Sort Smallest to Largest", "Sort Largest to Smallest",
         "Sort Oldest to Newest", "Sort Newest to Oldest", "Custom Sort...", "Filter", "Clear", "Reapply":
        return "Sort & Filter"
    case "Row Height...", "AutoFit Row Height", "Column Width...", "AutoFit Column Width", "Default Width...",
         "Hide & Unhide", "Rename Sheet", "Move or Copy Sheet...", "Tab Color", "Protect Sheet...", "Lock Cell", "Format Cells...",
         "Hide Rows", "Hide Columns", "Hide Sheet", "Unhide Rows", "Unhide Columns", "Unhide Sheet...":
        return "Format"
    case "Clear All", "Clear Formats", "Clear Contents", "Clear Comments and Notes", "Clear Comments", "Clear Hyperlinks", "Remove Hyperlinks":
        return "Clear"
    case "Angle Counterclockwise", "Angle Clockwise", "Vertical Text", "Rotate Text Up", "Rotate Text Down", "Format Cell Alignment":
        return "Orientation"
    default:
        return nil
    }
}

let actionQueue = DispatchQueue(label: "com.altkeys.actionQueue", qos: .userInitiated)

func run(_ action: Action, pid: pid_t) {
    enqueueOffice(pid) {
        guard NSWorkspace.shared.frontmostApplication?.processIdentifier == pid else { return }
        var shouldRestoreGrid = true
        switch action {
        case .pressAX(let name):
            let noRestoreItems = [
                "Sum", "Average", "Count Numbers", "Max", "Min", "More Functions...",
                "Draw Border", "Draw Border Grid", "Erase Border",
                "Line Color", "Line Style", "More Borders...",
                "Manage Rules...", "New Rule...",
                "Greater Than...", "Less Than...", "Between...", "Equal To...",
                "Text that Contains...", "A Date Occurring...", "Duplicate Values...",
                "Top 10 Items...", "Top 10 %...", "Top 10%...", "Bottom 10 Items...", "Bottom 10 %...", "Bottom 10%...",
                "Above Average...", "Below Average...", "More Rules...",
                "Data Bars", "Color Scales", "Icon Sets",
                "Custom Sort...", "Rename Sheet", "Tab Color", "Move or Copy Sheet...",
                "Row Height...", "Column Width...", "Default Width...", "Protect Sheet...",
                "Format Cells...", "Hide & Unhide", "Unhide Sheet...",
                "Lock Cell",
                "Clear All", "Clear Formats", "Clear Contents", "Clear Comments and Notes", "Clear Comments", "Clear Hyperlinks", "Remove Hyperlinks",
                "Merge & Center", "Merge Across", "Merge Cells", "Unmerge Cells", "Center Across Selection"
            ]
            if noRestoreItems.contains(name) ||
               name.hasPrefix("Forms > ") ||
               name.hasPrefix("From Picture > ") ||
               name.hasPrefix("Pictures > ") ||
               name.hasPrefix("Place in Cell > ") ||
               name.hasPrefix("Place over Cells > ") ||
               name.hasPrefix("3D Models > ") ||
               name.hasPrefix("SmartArt > ") ||
               name.hasPrefix("Sparklines > ") ||
               name.hasPrefix("InsertRibbon > ") ||
               name.hasPrefix("Eraser > ") ||
               name.hasPrefix("Add > ") ||
               name.hasPrefix("DrawRibbon > ") ||
               name.hasPrefix("Themes > ") ||
               name == "Margins > Custom Margins..." ||
               name.hasPrefix("PageLayoutRibbon > ") ||
               name.hasPrefix("FormulasAutoSum > ") ||
               name.contains("Insert Function") ||
               name.hasPrefix("Define Name > ") ||
               name.hasPrefix("Error Checking > ") ||
               name == "Compatibility Version > Learn More" ||
               name.hasPrefix("FormulasRibbon > ") ||
               name.hasPrefix("Get Data (Power Query) > ") ||
               name.hasPrefix("DataFromPicture > ") ||
               name == "Refresh All > Properties" ||
               name == "Refresh All > Refresh Status" ||
               name == "Data Validation > Data Validation..." ||
               name.hasPrefix("What-If Analysis > ") ||
               name == "Group > Group..." ||
               name == "Ungroup > Ungroup..." ||
               name.hasPrefix("DataRibbon > ") ||
               name.hasPrefix("Check Accessibility > ") ||
               name == "ReviewNotes > New Note" ||
               name == "ReviewNotes > Convert to Comments" ||
               name == "Restrict Permission > Restricted Access..." ||
               name.hasPrefix("ReviewRibbon > ") ||
               name == "Focus Cell > Focus Cell Color" ||
               name == "ShowPopover > Navigation" ||
               name == "MacrosPopover > View Macros" ||
               name == "MacrosPopover > Record Macro" ||
               name.hasPrefix("ViewRibbon > ") ||
               name.hasPrefix("New Script > ") ||
               name.hasPrefix("View Scripts > ") ||
               name.hasPrefix("AutomateRibbon > ") {
                shouldRestoreGrid = false
            }
            let app = AXUIElementCreateApplication(pid)
            if let parent = parentMenuForPopupItem(name) {
                // For items inside popup menus, NEVER send Escape (53).
                // Ensure parent dropdown is open before searching (ignore AXStaticText KeyTip elements!).
                let expectedWinTitle = (parent == "PageOrientation") ? "Orientation" : ((parent == "FormulasAutoSum") ? "AutoSum" : ((parent == "DataFromPicture") ? "From Picture" : ((parent == "ReviewNotes") ? "Notes" : parent)))
                let wins = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
                let hasPopup = wins.contains { isPopupMenuWindow($0) && popupWindowMatches(title($0), expectedWinTitle) } ||
                    (activeStandardWindow(app, wins).flatMap {
                        findRibbonDropdown($0, buttonTitle: expectedWinTitle)
                    } != nil)
                if !hasPopup {
                    if parent == "Focus Cell" {
                        openFocusCellMenu(pid: pid)
                    } else {
                        openRibbonMenu(pid: pid, name: parent)
                    }
                    usleep(120_000)
                }
                let winsAfter = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
                if ["Greater Than...", "Less Than...", "Between...", "Equal To...", "Text that Contains...", "A Date Occurring...", "Duplicate Values..."].contains(name) {
                    if !winsAfter.contains(where: { title($0) == "Highlight Cells Rules" }) {
                        _ = pressAXNamedItem(pid: pid, name: "Highlight Cells Rules")
                        usleep(120_000)
                    }
                } else if ["Top 10 Items...", "Top 10 %...", "Top 10%...", "Bottom 10 Items...", "Bottom 10 %...", "Bottom 10%...", "Above Average...", "Below Average..."].contains(name) {
                    if !winsAfter.contains(where: { title($0) == "Top/Bottom Rules" }) {
                        _ = pressAXNamedItem(pid: pid, name: "Top/Bottom Rules")
                        usleep(120_000)
                    }
                } else if ["Clear Rules from Selected Cells", "Clear Rules from Entire Sheet", "Clear Rules from This Table", "Clear Rules from This PivotTable"].contains(name) {
                    if !winsAfter.contains(where: { title($0) == "Clear Rules" }) {
                        _ = pressAXNamedItem(pid: pid, name: "Clear Rules")
                        usleep(120_000)
                    }
                } else if ["Hide Rows", "Hide Columns", "Hide Sheet", "Unhide Rows", "Unhide Columns", "Unhide Sheet..."].contains(name) {
                    if !winsAfter.contains(where: { title($0) == "Hide & Unhide" }) {
                        _ = pressAXNamedItem(pid: pid, name: "Hide & Unhide")
                        usleep(120_000)
                    }
                } else if name.hasPrefix("Place in Cell > ") {
                    if !winsAfter.contains(where: { title($0) == "Place in Cell" }) {
                        _ = pressAXNamedItem(pid: pid, name: "Pictures > Place in Cell")
                        usleep(120_000)
                    }
                } else if name.hasPrefix("Place over Cells > ") {
                    if !winsAfter.contains(where: { title($0) == "Place over Cells" }) {
                        _ = pressAXNamedItem(pid: pid, name: "Pictures > Place over Cells")
                        usleep(120_000)
                    }
                } else if name.hasPrefix("MoreFnStatistical > ") {
                    if !winsAfter.contains(where: { title($0) == "Statistical" }) {
                        _ = pressAXNamedItem(pid: pid, name: "More Functions > Statistical")
                        usleep(120_000)
                    }
                } else if name.hasPrefix("MoreFnEngineering > ") {
                    if !winsAfter.contains(where: { title($0) == "Engineering" }) {
                        _ = pressAXNamedItem(pid: pid, name: "More Functions > Engineering")
                        usleep(120_000)
                    }
                } else if name.hasPrefix("MoreFnCube > ") {
                    if !winsAfter.contains(where: { title($0) == "Cube" }) {
                        _ = pressAXNamedItem(pid: pid, name: "More Functions > Cube")
                        usleep(120_000)
                    }
                } else if name.hasPrefix("MoreFnInformation > ") {
                    if !winsAfter.contains(where: { title($0) == "Information" }) {
                        _ = pressAXNamedItem(pid: pid, name: "More Functions > Information")
                        usleep(120_000)
                    }
                } else if name.hasPrefix("MoreFnCompatibility > ") {
                    if !winsAfter.contains(where: { title($0) == "Compatibility" }) {
                        _ = pressAXNamedItem(pid: pid, name: "More Functions > Compatibility")
                        usleep(120_000)
                    }
                } else if name.hasPrefix("MoreFnWeb > ") {
                    if !winsAfter.contains(where: { title($0) == "Web" }) {
                        _ = pressAXNamedItem(pid: pid, name: "More Functions > Web")
                        usleep(120_000)
                    }
                } else if name.hasPrefix("Compatibility Version > ") {
                    if !winsAfter.contains(where: { title($0) == "Compatibility Version" }) {
                        _ = pressAXNamedItem(pid: pid, name: "Calculation Options > Compatibility Version")
                        usleep(120_000)
                    }
                }
            } else if !name.hasPrefix("ShowPopover > ") && !name.hasPrefix("MacrosPopover > ") {
                let wins = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
                let hasPopupMenu = wins.contains { isPopupMenuWindow($0) }
                if !hasPopupMenu && hasExcelKeyTips(wins) {
                    // Dismiss Excel KeyTips before clicking direct ribbon buttons (e.g. Increase/Decrease Font Size, Wrap Text)
                    postKeyToPid(53, pid: pid); usleep(30_000)
                }
            }
            var success = false
            for _ in 0..<10 {
                guard OfficeRequest.current?.valid != false,
                      NSWorkspace.shared.frontmostApplication?.processIdentifier == pid else { return }
                if pressAXNamedItem(pid: pid, name: name) {
                    success = true
                    break
                }
                usleep(30_000)
            }
            if !success {
                print("[AltKeys] Failed to press AX item: \(name)")
            }
            if name == "Focus Cell > Focus Cell Color" {
                usleep(80_000)
                let wColor = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
                if let colorWin = wColor.first(where: { isPopupMenuWindow($0) && title($0) == "Focus Cell Color" }) {
                    focusFirstGalleryItemIfNeeded(colorWin, menuName: "Focus Cell Color")
                }
            } else if name.hasPrefix("Focus Cell > ") || name.hasPrefix("ShowPopover > ") || name.hasPrefix("MacrosPopover > ") {
                usleep(40_000)
                if name != "MacrosPopover > View Macros" && name != "MacrosPopover > Record Macro" {
                    let wNow = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
                    if hasExcelKeyTips(wNow) {
                        postKeyToPid(53, pid: pid)
                        usleep(30_000)
                    }
                }
                closeShowPopovers(pid: pid)
            }
            let popupItemsToDismiss = [
                "Bottom Border", "Top Border", "Left Border", "Right Border", "No Border",
                "All Borders", "Outside Borders", "Thick Box Border", "Bottom Double Border",
                "Thick Bottom Border", "Top and Bottom Border", "Top and Thick Bottom Border",
                "Top and Double Bottom Border",
                "Lock Cell",
                "Clear All", "Clear Formats", "Clear Contents",
                "Clear Comments and Notes", "Clear Comments", "Clear Hyperlinks", "Remove Hyperlinks",
                "Merge & Center", "Merge Across", "Merge Cells", "Unmerge Cells", "Center Across Selection"
            ]
            if popupItemsToDismiss.contains(name) {
                usleep(40_000)
                let winsAfter = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
                let popupStillOpen = winsAfter.contains { isPopupMenuWindow($0) }
                if popupStillOpen {
                    postKeyToPid(53, pid: pid)
                    usleep(30_000)
                }
            }
        case .menu(let path):
            let app = AXUIElementCreateApplication(pid)
            let wins = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
            // HO never opens a native menu. If the user already opened Format,
            // close it before invoking the same menu-bar command once.
            let isAutoFit = path == autoFitColumnPath
            if path.starts(with: ["Edit", "Clear"]) || path.starts(with: ["Edit", "Fill"]) ||
                path.starts(with: ["Edit", "Find"]) || path.first == "Data" {
                guard NSWorkspace.shared.frontmostApplication?.bundleIdentifier == "com.microsoft.Excel" else { return }
                shouldRestoreGrid = false
            }
            if isAutoFit {
                // Excel's native AutoFit preserves the selected cell and focus.
                // Do not move the insertion point after the command completes.
                shouldRestoreGrid = false
                guard NSWorkspace.shared.frontmostApplication?.processIdentifier == pid else { return }
            }
            let closesFormatPopup = isAutoFit &&
                wins.contains { isPopupMenuWindow($0) && title($0).caseInsensitiveCompare("Format") == .orderedSame }
            if isAutoFit, let menu = attachedFormatMenu(app, wins) {
                let result = performOfficeAction(menu, kAXCancelAction as CFString)
                if result == .actionUnsupported || result == .notImplemented {
                    postKeyToPid(53, pid: pid)
                }
                usleep(30_000)
            } else if hasExcelKeyTips(wins) || closesFormatPopup {
                postKeyToPid(53, pid: pid); usleep(30_000)
            }
            // A cold menu-bar action needs no artificial delay. Only wait for
            // an actual menu dismissal, as handled above.
            pressMenu(pid: pid, path: path)
        case .keys(let list):
            let app = AXUIElementCreateApplication(pid)
            let wins = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
            if hasExcelKeyTips(wins) {
                postKeyToPid(53, pid: pid); usleep(30_000)
            }
            usleep(30_000)
            for (code, flags) in list { send(code, flags); usleep(120_000) }
        case .focusRibbon(let descPrefix):
            let app = AXUIElementCreateApplication(pid)
            let wins = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
            if hasExcelKeyTips(wins) {
                postKeyToPid(53, pid: pid); usleep(30_000)
            }
            usleep(30_000)
            focusRibbonControl(pid: pid, descPrefix: descPrefix)
            return
        case .custom(let fn):
            let app = AXUIElementCreateApplication(pid)
            let wins = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
            if hasExcelKeyTips(wins) {
                postKeyToPid(53, pid: pid); usleep(30_000)
            }
            usleep(30_000)
            fn(pid)
        }
        if shouldRestoreGrid {
            usleep(60_000)
            restoreGridFocus(pid: pid)
        }
    }
}

// MARK: - Grid Focus Restoration

let ribbonRoles: Set<String> = ["AXButton", "AXMenuButton", "AXPopUpButton", "AXRadioButton",
                                "AXCheckBox", "AXToolbar", "AXTabGroup", "AXComboBox", "AXMenuItem"]

func focusedRole(_ app: AXUIElement) -> String {
    guard let f = attr(app, kAXFocusedUIElementAttribute) else { return "none" }
    return role(f as! AXUIElement)
}

func findContentArea(_ e: AXUIElement, depth: Int = 0) -> AXUIElement? {
    if depth > 6 { return nil }
    let r = role(e)
    if r == "AXLayoutArea" { return e }
    for c in children(e) {
        if let found = findContentArea(c, depth: depth + 1) { return found }
    }
    return nil
}

// With accessibility enabled, Excel can expose the focused cell as a
// descendant of the grid instead of focusing AXLayoutArea itself.
func isGridItem(_ element: AXUIElement) -> Bool {
    var current = element
    for _ in 0..<6 {
        switch role(current) {
        case "AXLayoutArea", "AXCell", "AXRow", "AXTable": return true
        case "AXGroup", "AXUnknown", "AXStaticText":
            guard let parent = attr(current, kAXParentAttribute), CFGetTypeID(parent) == AXUIElementGetTypeID() else { return false }
            current = parent as! AXUIElement
        default: return false
        }
    }
    return false
}

func restoreGridFocus(pid: pid_t, force: Bool = false) {
    let app = AXUIElementCreateApplication(pid)
    let wins = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []

    // If a floating dropdown/gallery popup is open and this isn't a forced Escape restore, do not steal focus!
    if !force && wins.contains(where: { isPopupMenuWindow($0) }) {
        return
    }

    // NEVER steal focus if any modal dialog or sheet is open (e.g. Format Cells, Conditional Formatting Rules, Find, Sparklines, etc.)
    for w in wins {
        let sr = subrole(w)
        if sr == "AXUnknown" || role(w) != "AXWindow" { continue } // Ignore floating dropdown menus & KeyTip labels
        let t = title(w)
        if sr == "AXDialog" || sr == "AXSystemDialog" || children(w).contains(where: { role($0) == "AXSheet" }) || t.contains("Rule") || t.contains("Values") || t.contains("Formatting") || t.contains("Manage") || t.contains("Format Cells") || t.contains("Paste Special") || t.contains("Find") || t.contains("Replace") || t.contains("Go To") || t.contains("Border") || t.contains("Formula") || t.contains("Function") || t.contains("Sort") || t.contains("Height") || t.contains("Width") || t.contains("Move or Copy") || t.contains("Protect") || t.contains("Sparklines") || t.contains("Table") || t.contains("Pivot") || t.contains("Link") || t.contains("Object") || t.contains("Picture") || t.contains("Validation") || t.contains("Scenario") || t.contains("Goal Seek") || t.contains("Group") || t.contains("Ungroup") || t.contains("Query") || t.contains("Source") || t.contains("Columns") || t.contains("Duplicates") || t.contains("Consolidate") || t.contains("Subtotal") || t.contains("Solver") || t.contains("Spelling") || t.contains("Statistics") || t.contains("Permission") || t.contains("Access") || t.contains("Password") || t.contains("Custom Views") || t.contains("Arrange") || t.contains("Unhide") || t.contains("Macro") {
            return
        }
    }

    // Check current focused role
    if let curFocus = attr(app, kAXFocusedUIElementAttribute) {
        let fe = curFocus as! AXUIElement
        let r = role(fe)
        if isGridItem(fe) { return }
        let d = ((attr(fe, kAXDescriptionAttribute) as? String) ?? "") + title(fe)
        if !force && r == "AXTextArea" && (d.localizedCaseInsensitiveContains("formula") || d.localizedCaseInsensitiveContains("edit") || d.isEmpty) {
            return
        }
    }

    guard let mainWin = activeStandardWindow(app, wins) else { return }

    // Entering the formula editor even briefly can start an edit and leave
    // the caret there. Only target the grid, with no synthetic Escape.
    if let ca = findContentArea(mainWin) {
        setOfficeAttribute(ca, kAXFocusedAttribute as CFString, kCFBooleanTrue)
    }
}

// MARK: - State Machine

var optionDown = false
var heldExcelTab = false
var optionOwner: pid_t?
var consumedShortcutKey: Int64?
var otherKeyUsed = false
var armed = false
var buffer = ""
var armedAt = Date()
var statusItem: NSStatusItem!
var tap: CFMachPort!
// MARK: - Windows-style Badges on Excel Ribbon & Menus

var badgeWindows: [NSPanel] = []
var currentDrawnBuffer: String = ""
var currentMenuRect: CGRect = .zero

let tabKeyTips: [String: String] = [
    "Home": "H",
    "Insert": "N",
    "Draw": "JI",
    "Page Layout": "P",
    "Formulas": "M",
    "Data": "A",
    "Review": "R",
    "View": "W",
    "Automate": "U",
]

let homeRibbonKeyTips: [String: String] = [
    "Conditional Formatting": "L",
    "Format as Table": "T",
    "Cell Styles": "J",
    "Insert": "I",
    "Delete": "D",
    "Format": "O",
    "Paste": "V",
    "Copy": "C",
    "Cut": "X",
    "Bold": "1",
    "Italic": "2",
    "Underline": "3",
    "Borders": "B",
    "Shading": "H",
    "Font Color": "FC",
    "Increase Font Size": "FG",
    "Decrease Font Size": "FK",
    "Orientation": "FQ",
    "Wrap Text": "W",
    "Merge & Center": "M",
    "AutoSum": "U",
    "Sort & Filter": "S",
    "Clear": "E",
    "Find & Select": "FD",
    "Fill": "FI",
    "Accounting Number Format": "AN",
    "Percent Style": "P",
    "Comma Style": "K",
    "Increase Decimal": "0",
    "Decrease Decimal": "9",
    "Top Align": "AT",
    "Middle Align": "AM",
    "Bottom Align": "AB",
    "Align Left": "AL",
    "Center": "AC",
    "Align Right": "AR",
    "Decrease Indent": "5",
    "Increase Indent": "6",
    "Add-ins": "AS",
    "Add\u{2011}ins": "AS",
]

let insertRibbonKeyTips: [String: String] = [
    "PivotTable": "V",
    "Recommended PivotTables": "Y1",
    "Table": "T",
    "Forms": "FR",
    "From Picture": "F1",
    "Pictures": "P1",
    "Shapes": "SH",
    "Icons": "Y2",
    "3D Models": "S3",
    "SmartArt": "M",
    "Screenshot": "SC",
    "Checkbox": "C1",
    "Recommended Charts": "R",
    "Column": "C2",
    "Line": "N",
    "Pie": "Q",
    "Hierarchy": "HI",
    "Statistical": "SA",
    "X Y (Scatter)": "D",
    "Waterfall": "Y3",
    "Combo": "SD",
    "Maps": "Y4",
    "PivotChart": "PC",
    "Sparklines": "Y5",
    "Slicer": "SF",
    "Timeline": "ST",
    "Link": "I",
    "New Comment": "C3",
    "Text Box": "X",
    "Header & Footer": "H1",
    "WordArt": "W",
    "Object": "J",
    "Equation": "E",
    "Symbol": "Y6",
]

let drawRibbonKeyTips: [String: String] = [
    "Draw": "D",
    "Eraser": "E",
    "Lasso Select": "L",
    "Add": "A",
    "Draw with\nTrackpad": "Y",
    "Draw with Trackpad": "Y",
]

// Accessibility title-to-badge mappings for Home, Insert & Draw Tab Popup Menus
let axTitleBadges: [String: String] = [
    // Main Conditional Formatting Menu
    "Highlight Cells Rules": "H",
    "Top/Bottom Rules": "T",
    "Data Bars": "D",
    "Color Scales": "S",
    "Icon Sets": "I",
    "New Rule...": "N",
    "Clear Rules": "C",
    "Manage Rules...": "R",

    // Highlight Cells Rules Submenu
    "Greater Than...": "G",
    "Less Than...": "L",
    "Between...": "B",
    "Equal To...": "E",
    "Text that Contains...": "T",
    "A Date Occurring...": "A",
    "Duplicate Values...": "D",
    "More Rules...": "M",

    // Top/Bottom Rules Submenu
    "Top 10 Items...": "T",
    "Top 10 %...": "P",
    "Top 10%...": "P",
    "Bottom 10 Items...": "B",
    "Bottom 10 %...": "O",
    "Bottom 10%...": "O",
    "Above Average...": "A",
    "Below Average...": "U",

    // Clear Rules Submenu
    "Clear Rules from Selected Cells": "S",
    "Clear Rules from Entire Sheet": "E",
    "Clear Rules from This Table": "T",

    // Borders Menu (HB)
    "Bottom Border": "O",
    "Top Border": "P",
    "Left Border": "L",
    "Right Border": "R",
    "No Border": "N",
    "All Borders": "A",
    "Outside Borders": "S",
    "Thick Box Border": "T",
    "Bottom Double Border": "B",
    "Thick Bottom Border": "H",
    "Top and Bottom Border": "D",
    "Top and Thick Bottom Border": "C",
    "Top and Double Bottom Border": "U",
    "Draw Border": "W",
    "Draw Border Grid": "G",
    "Erase Border": "E",
    "Line Color": "I",
    "Line Style": "Y",
    "More Borders...": "M",

    // Shading / Fill Color Menu (HH)
    "No Fill": "N",
    "More Colors...": "M",

    // Font Color Menu (HFC)
    "Automatic": "A",

    // Merge & Center Menu (HM)
    "Merge & Center": "C",
    "Merge Across": "A",
    "Merge Cells": "M",
    "Unmerge Cells": "U",
    "Center Across Selection": "S",

    // AutoSum Menu (HU)
    "Sum": "S",
    "Average": "A",
    "Count Numbers": "C",
    "Max": "M",
    "Min": "I",
    "More Functions...": "F",

    // Format Menu (HO)
    "Row Height...": "H",
    "AutoFit Row Height": "A",
    "Column Width...": "W",
    "AutoFit Column Width": "I",
    "Default Width...": "D",
    "Hide & Unhide": "U",
    "Rename Sheet": "R",
    "Move or Copy Sheet...": "M",
    "Tab Color": "T",
    "Protect Sheet...": "P",
    "Lock Cell": "L",
    "Format Cells...": "E",

    // Hide & Unhide Submenu (HOU)
    "Hide Rows": "R",
    "Hide Columns": "C",
    "Hide Sheet": "S",
    "Unhide Rows": "O",
    "Unhide Columns": "L",
    "Unhide Sheet...": "H",

    // Sort & Filter Menu (HS)
    "Sort A to Z": "S",
    "Sort Smallest to Largest": "S",
    "Sort Oldest to Newest": "S",
    "Sort Z to A": "O",
    "Sort Largest to Smallest": "O",
    "Sort Newest to Oldest": "O",
    "Custom Sort...": "U",
    "Filter": "T",
    "Clear": "C",
    "Reapply": "A",

    // Clear Menu (HE)
    "Clear All": "A",
    "Clear Formats": "F",
    "Clear Contents": "C",
    "Clear Comments and Notes": "M",
    "Clear Comments": "M",
    "Clear Hyperlinks": "L",
    "Remove Hyperlinks": "R",

    // Find & Select Menu (HFD)
    "Find...": "F",
    "Replace...": "R",
    "Go To...": "G",
    "Go To Special...": "S",
    "Formulas": "U",
    "Notes": "N",
    "Conditional Formatting": "C",
    "Constants": "O",
    "Data Validation": "V",
    "Select Objects": "B",
    "Selection Pane...": "P",

    // Orientation Menu (HFQ)
    "Angle Counterclockwise": "O",
    "Angle Clockwise": "L",
    "Vertical Text": "V",
    "Rotate Text Up": "U",
    "Rotate Text Down": "D",
    "Format Cell Alignment": "M",

    // Format as Table Menu (HT)
    "New Table Style...": "N",
    "New PivotTable Style...": "P",

    // Cell Styles Menu (HJ)
    "New Cell Style...": "N",
    "Merge Styles...": "M",

    // Wrap Text Menu (HW)
    "Wrap Text": "W",
    "Shrink Text to Fit": "S",

    // Underline Menu (H3)
    "Underline": "U",
    "Double Underline": "D",

    // Fill Menu (HFI)
    "Down": "D",
    "Right": "R",
    "Up": "U",
    "Left": "L",
    "Across Worksheets...": "A",
    "Series...": "S",
    "Justify": "J",
    "Flash Fill": "E",

    // =========================================================================
    // INSERT TAB POPUP MENUS (Alt + N)
    // =========================================================================

    // 1. Forms Menu (NFR)
    "New Form": "N",
    "Preview Form": "P",
    "Edit Form": "E",
    "Send Form": "S",

    // 2. From Picture Menu (NF1)
    "Picture From File...": "F",
    "Picture From Clipboard": "C",

    // 3. Pictures Menu (NP1) & Submenus (Place in Cell / Place over Cells)
    "Place in Cell": "C",
    "Place over Cells": "O",
    "Photo Browser…": "B",
    "Photo Browser...": "B",
    "Picture from File...": "F",
    "Stock Images...": "S",
    "Online Pictures...": "O",

    // 4. 3D Models Menu (NS3)
    "This Device...": "D",
    "Stock 3D Models...": "S",

    // 5. SmartArt Menu (NM)
    "List": "L",
    "Process": "P",
    "Cycle": "C",
    "Hierarchy": "H",
    "Relationship": "R",
    "Matrix": "M",
    "Pyramid": "Y",
    "Picture": "I",
    "Timeline": "T",
    "Meet The Team": "E",
    "Text Card": "X",

    // 6. Sparklines Menu (NY5)
    "Line": "L",
    "Column": "C",
    "Win/Loss": "W",

    // =========================================================================
    // DRAW TAB POPUP MENUS (Alt + JI)
    // =========================================================================

    // 1. Eraser Menu (JIE)
    "Stroke Eraser": "S",
    "Small Eraser": "L",
    "Medium Eraser": "M",
    "Segment Eraser": "G",

    // 2. Add Pen/Highlighter/Pencil Menu (JIA)
    "Pen": "P",
    "Highlighter": "H",
    "Pencil": "C",

    // =========================================================================
    // PAGE LAYOUT TAB POPUP MENUS (Alt + P)
    // =========================================================================

    // 1. Themes Menu (PTH)
    "Browse for Themes...": "B",
    "Save Current Theme...": "S",

    // 2. Margins Menu (PM)
    "Normal": "N",
    "Wide": "W",
    "Narrow": "R",
    "Last Custom Setting": "L",
    "Custom Margins...": "C",

    // 3. Orientation Menu (PO)
    "Portrait": "P",
    "Landscape": "L",

    // 4. Print Area Menu (PR)
    "Set Print Area": "S",
    "Clear Print Area": "C",
    "Add to Print Area": "A",

    // 5. Breaks Menu (PB)
    "Insert Page Break": "I",
    "Remove Page Break": "R",
    "Reset All Page Breaks": "A",

    // =========================================================================
    // FORMULAS TAB POPUP MENUS (Alt + M)
    // =========================================================================

    // 1. Insert Function item across Function Library Dropdowns & Submenus
    "Insert Function...": "F",

    // 2. More Functions Menu (MQ)
    "Statistical": "S",
    "Engineering": "E",
    "Cube": "C",
    "Information": "I",
    "Compatibility": "M",
    "Web": "W",

    // 3. Define Name Menu (MM)
    "Define Name...": "D",
    "Apply Names...": "A",

    // 4. Remove Arrows Menu (MA)
    "Remove Arrows": "A",
    "Remove Precedent Arrows": "P",
    "Remove Dependent Arrows": "D",

    // 5. Error Checking Menu (MK)
    "Error Checking...": "E",
    "Trace Error": "T",
    "Circular References": "C",

    // 6. Calculation Options Menu (MX) & Compatibility Version Submenu (MXC)
    "Partial": "P",
    "Manual": "M",
    "Format Stale Values": "F",
    "Compatibility Version": "C",
    "Version 1": "1",
    "Version 2 (Recommended)": "2",
    "Learn More": "L",

    // =========================================================================
    // DATA TAB POPUP MENUS (Alt + A)
    // =========================================================================

    // 1. Get Data (Power Query) Menu (APN)
    "Get Data (Power Query)...": "G",
    "Launch Power Query Editor...": "L",
    "Data Source Settings...": "D",
    "From Database (Microsoft Query)": "B",
    "From HTML": "H",
    "From Text (Legacy)": "T",
    "From SQL Server ODBC": "S",

    // 2. From Picture Menu (AF1) -> uses existing "Picture From File...": "F", "Picture From Clipboard": "C"

    // 3. Refresh All Menu (AR)
    "Refresh All": "A",
    "Refresh": "R",
    "Refresh Status": "S",
    "Cancel Refresh": "C",
    "Properties": "P",

    // 4. Data Validation Menu (AV1)
    "Data Validation...": "V",
    "Circle Invalid Data": "I",
    "Clear Validation Circles": "R",

    // 5. What-If Analysis Menu (AW)
    "Scenario Manager...": "S",
    "Goal Seek...": "G",
    "Data Table...": "T",

    // 6. Group Menu (AG)
    "Group...": "G",
    "Auto Outline": "A",

    // 7. Ungroup Menu (AU)
    "Ungroup...": "U",
    "Clear Outline": "C",

    // =========================================================================
    // REVIEW TAB POPUP MENUS (Alt + R)
    // =========================================================================

    // 1. Check Accessibility Menu (RA) — reuses "Unmerge Cells": "U"
    "Check Accessibility": "A",
    "Alt Text": "T",
    "Format as Table": "F",
    "Accessibility Help": "H",

    // 2. Notes Menu (RT)
    "New Note": "N",
    "Edit Note": "E",
    "Previous Note": "P",
    "Next Note": "X",
    "Show/Hide Note": "H",
    "Show All Notes": "A",
    "Convert to Comments": "C",

    // 3. Restrict Permission Menu (RR)
    "No Restrictions": "N",
    "Restricted Access...": "R",

    // 4. Hide Ink Menu (RH2)
    "Hide Ink": "H",
    "Delete All Ink on Sheet": "S",
    "Delete All Ink in Workbook": "W",

    // =========================================================================
    // VIEW TAB POPUP MENUS (Alt + W)
    // =========================================================================

    // 1. Show -> Focus Cell Menu (WZSE1)
    "Focus Cell": "F",
    "Focus Cell Color": "C",
    "Show Auto-Highlight": "A",

    // 2. Freeze Panes Menu (WF)
    "Freeze Panes": "F",
    "Unfreeze Panes": "F",
    "Freeze Top Row": "R",
    "Freeze First Column": "C",

    // 3. Switch Windows Menu (WW) -> Badges 1..N generated dynamically by collectSwitchWindowsBadges()

    // =========================================================================
    // AUTOMATE TAB POPUP MENUS (Alt + U)
    // =========================================================================

    // 1. New Script Menu (UN)
    "Create in Code Editor": "C",
    "Create from Recording": "R",

    // 2. View Scripts Menu (UV)
    "Recent Scripts": "R",
    "Scripts from this Workbook": "W",
    "Samples": "S",
]

// Commands shown on each tab. Read direct button keys from the actual
// bindings so the UI cannot silently disagree with those sequences.
let ribbonTipsByTab: [String: [String: String]] = {
    var maps: [String: [String: String]] = [
        "H": homeRibbonKeyTips, "N": insertRibbonKeyTips, "JI": drawRibbonKeyTips,
        "P": ["Themes":"TH", "Colors":"TC", "Fonts":"TF", "Margins":"M",
              "Orientation":"O", "Size":"SZ", "Print Area":"R", "Breaks":"B",
              "Page Setup":"SP", "Width:":"W", "Height:":"H", "View Gridlines":"VG",
              "Print Gridlines":"PG", "View Headings":"VH", "Print Headings":"PH"],
        "M": ["AutoSum":"U", "Recently Used":"R", "Financial":"I", "Logical":"L",
              "Text":"T", "Date & Time":"E", "Lookup & Reference":"O", "Math & Trig":"G",
              "More Functions":"Q", "Define Name":"M", "Use in Formula":"S",
              "Remove Arrows":"A", "Error Checking":"K", "Calculation Options":"X"],
        "A": ["Get Data (Power Query)":"PN", "From Picture":"F1", "Refresh All":"R",
              "Data Validation":"V1", "What-If Analysis":"W", "Group":"G", "Ungroup":"U"],
        "R": ["Check Accessibility":"A", "Notes":"T", "Restrict Permission":"R", "Hide Ink":"H2"],
        "W": ["Switch Sheet View":"VC", "Zoom":"Q", "New Window":"N", "Show":"ZS",
              "Freeze Panes":"F", "Switch Windows":"W", "Macros":"ZM"],
        "U": ["New Script":"N", "View Scripts":"V"]
    ]
    let roots = ["PageLayoutRibbon":"P", "FormulasRibbon":"M", "DataRibbon":"A",
                 "ReviewRibbon":"R", "ViewRibbon":"W", "AutomateRibbon":"U"]
    for key in sequences.keys.sorted() {
        guard case .pressAX(let path) = sequences[key] else { continue }
        let parts = path.components(separatedBy: " > ")
        guard parts.count == 2, let tab = roots[parts[0]], key.hasPrefix(tab),
              maps[tab]?[parts[1]] == nil else { continue }
        maps[tab]?[parts[1]] = String(key.dropFirst(tab.count))
    }
    return maps
}()

// An incomplete multi-letter KeyTip keeps the matching controls visible.
// For instance, P T narrows the Page Layout badges to Themes, Colors and Fonts.
func ribbonLevel(_ prefix: String) -> (tab: String, typed: String)? {
    let tab = prefix.hasPrefix("JI") ? "JI" : String(prefix.prefix(1))
    guard let map = ribbonTipsByTab[tab] else { return nil }
    let typed = String(prefix.dropFirst(tab.count))
    guard typed.isEmpty || map.values.contains(where: { $0.hasPrefix(typed) && $0.count > typed.count })
        else { return nil }
    return (tab, typed)
}

typealias ShortcutHint = (key: String, title: String)
let menuHints: [String: [ShortcutHint]] = {
    let clear: [ShortcutHint] = [
        ("A", "Clear All"), ("F", "Clear Formats"), ("C", "Clear Contents"),
        ("M", "Clear Comments and Notes"), ("L", "Clear Hyperlinks"), ("R", "Remove Hyperlinks")
    ]
    return [
        "HO": [("H", "Row Height…"), ("A", "AutoFit Row Height"),
               ("W", "Column Width…"), ("I", "AutoFit Column Width"), ("D", "Default Width…"),
               ("U", "Hide & Unhide  ›"), ("R", "Rename Sheet"), ("M", "Move or Copy Sheet…"),
               ("T", "Tab Color"), ("P", "Protect Sheet…"), ("L", "Lock Cell"), ("E", "Format Cells…")],
        "HOU": [("R", "Hide Rows"), ("C", "Hide Columns"), ("S", "Hide Sheet"),
                ("O", "Unhide Rows"), ("L", "Unhide Columns"), ("H", "Unhide Sheet…")],
        "HE": clear, "HEE": clear,
        "HI": [("I", "Insert Cells…"), ("R", "Insert Sheet Rows"), ("C", "Insert Sheet Columns"), ("S", "Insert Sheet")],
        "HD": [("D", "Delete Cells…"), ("R", "Delete Sheet Rows"), ("C", "Delete Sheet Columns"), ("S", "Delete Sheet")],
        "HU": [("S", "Sum"), ("A", "Average"), ("C", "Count Numbers"),
               ("M", "Max"), ("I", "Min"), ("F", "More Functions…")],
        "HS": [("S", "Sort A to Z"), ("O", "Sort Z to A"), ("U", "Custom Sort…"),
               ("F", "Filter"), ("C", "Clear Filters"), ("Y", "Reapply")],
        "HFI": [("D", "Fill Down"), ("R", "Fill Right"), ("U", "Fill Up"), ("L", "Fill Left"),
                ("A", "Across Worksheets…"), ("S", "Series…"), ("J", "Justify"), ("F", "Flash Fill")],
        "HFD": [("F", "Find…"), ("R", "Replace…"), ("G", "Go To…"), ("S", "Go To Special…"),
                ("U", "Formulas"), ("M", "Notes"), ("C", "Conditional Formatting"), ("O", "Constants"),
                ("V", "Data Validation"), ("B", "Select Objects"), ("P", "Selection Pane…")],
        "PM": [("N", "Normal"), ("W", "Wide"), ("R", "Narrow"), ("L", "Last Custom Setting"),
               ("C", "Custom Margins…")],
        "PO": [("P", "Portrait"), ("L", "Landscape")],
        "PR": [("S", "Set Print Area"), ("C", "Clear Print Area"), ("A", "Add to Print Area")],
        "PB": [("I", "Insert Page Break"), ("R", "Remove Page Break"), ("A", "Reset All Page Breaks")]
    ]
}()

final class ShortcutHintButton: NSButton {
    var selectItem: (() -> Void)?
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { super.hitTest(point) == nil ? nil : self }
    @objc func choose() { selectItem?() }
}

// Prefer the installed Excel command images, with local alternatives for
// commands that lack an icon in the current version or appearance.
private enum ShortcutSymbols {
    private static var images: [String: NSImage] = [:]
    // Read images from the installed Excel bundle without loading its code.
    // These resource names are optional and can change between releases.
    static let officeNames: [String: String] = [
        "HOH":"RowHeight", "HOW":"ColumnWidth", "HOR":"ic_fluent_edit",
        "HOM":"Copy", "HOT":"ic_fluent_color", "HOP":"ProtectSheet",
        "HOL":"ToolLock", "HOE":"FlyoutAnchorFormat", "HEA":"Clear",
        "HEF":"ClearFormats", "HEM":"DeleteComment", "HEL":"LinkBreak",
        "HER":"DeleteHyperlink", "HII":"InsertCells", "HIR":"InsertRows",
        "HIC":"InsertColumns", "HIS":"InsertWorksheet", "HDD":"DeleteCells",
        "HDR":"DeleteRows", "HDC":"DeleteColumns", "HDS":"DeleteSheet",
        "HUS":"AutoSum", "HUF":"Function", "HSS":"ic_fluent_text_sort_ascending",
        "HSO":"ic_fluent_text_sort_descending", "HSU":"XLSortRibbonCustom", "HSF":"Filter",
        "HSC":"DeleteFilter", "HSY":"XLReapplyFilter", "HFID":"FillDown",
        "HFIR":"FillRight", "HFIU":"FillUp", "HFIL":"FillLeft",
        "HFIJ":"FullJustify", "HFIF":"OOCLightFlashEdits", "HFDF":"Find",
        "HFDR":"Replace", "HFDG":"GoTo", "HFDU":"Function",
        "HFDM":"NewNote", "HFDC":"ConditionalFormatting", "HFDO":"SelectConstant",
        "HFDV":"ValidationDefine", "HFDB":"Pointer", "HFDP":"LaunchSelectionPane",
        "PMC":"UxGalPageMargins", "POP":"Portrait", "POL":"Landscape",
        "PRS":"FlyoutAnchorPrintArea", "PBI":"PageBreak", "PBR":"RemovePageBreak",
        "HFIA":"Copy"
    ]
    private static let office: Bundle? = {
        guard let excel = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.microsoft.Excel"),
              let resources = Bundle(url: excel.appendingPathComponent("Contents/Frameworks/mso40ui.framework")),
              resources.bundleIdentifier == "com.microsoft.mso40ui" else { return nil }
        return resources
    }()

    static func officeImage(_ name: String, dark: Bool) -> NSImage? {
        guard let identifier = officeNames[name], let bundle = office else { return nil }
        let variant = dark ? "normal_dark" : "normal"
        let base = "TcidAssets/" + identifier + "." + variant + "."
        let sizes = dark ? ["M2.20x20", "M2.16x16", "M2.32x32"]
                         : ["M2.20x20", "M2.16x16", "M2.32x32", "standard.20x20", "standard.32x32"]
        for size in sizes {
            if let img = bundle.image(forResource: NSImage.Name(base + size)), img.isValid { return img }
        }
        return nil
    }

    static let systemNames: [String: String] = [
        "HOU":"eye", "HOR":"pencil", "HOM":"doc.on.doc", "HOT":"paintpalette",
        "HOP":"lock.doc", "HOL":"lock", "HOE":"tablecells",
        "HUS":"sum", "HUC":"number",
        "HUM":"arrow.up.to.line", "HUI":"arrow.down.to.line", "HUF":"function",
        "HSU":"list.number", "HSF":"line.3.horizontal.decrease.circle", "HSY":"arrow.clockwise",
        "HFID":"arrow.down.square", "HFIR":"arrow.right.square", "HFIU":"arrow.up.square",
        "HFIL":"arrow.left.square", "HFIA":"square.on.square", "HFIS":"list.number",
        "HFIJ":"text.justify", "HFIF":"bolt.fill",
        "HFDF":"magnifyingglass", "HFDR":"arrow.left.arrow.right", "HFDG":"arrow.right.circle",
        "HFDS":"scope", "HFDU":"function", "HFDM":"note.text", "HFDC":"tablecells",
        "HFDO":"number.square", "HFDV":"checkmark.circle", "HFDB":"cursorarrow",
        "HFDP":"rectangle.split.3x1", "PMC":"slider.horizontal.3"
    ]
    static func name(_ prefix: String, _ key: String) -> String {
        (prefix == "HEE" ? "HE" : prefix) + key
    }
    static func image(_ name: String, appearance: NSAppearance = .currentDrawing()) -> NSImage {
        let dark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let id = (dark ? "dark/" : "light/") + name
        if let existing = images[id] { return existing }
        let result = officeImage(name, dark: dark) ?? fallbackImage(name)
        images[id] = result
        return result
    }
    // Decode the icon set before the first shortcut. The second appearance
    // is only needed if the user switches between light and dark modes.
    static func prepare(appearance: NSAppearance) {
        for (prefix, rows) in menuHints {
            for row in rows { _ = image(name(prefix, row.key), appearance: appearance) }
        }
    }
    static func fallbackImage(_ name: String) -> NSImage {
        if let symbol = systemNames[name],
           let sf = NSImage(systemSymbolName: symbol, accessibilityDescription: nil) {
            let scaled = sf.withSymbolConfiguration(.init(pointSize: 15, weight: .medium)) ?? sf
            return scaled
        }
        let drawn = NSImage(size: NSSize(width: 20, height: 20), flipped: true) { _ in
            paint(name)
            return true
        }
        return drawn
    }
    static func tint(_ name: String) -> NSColor {
        if name == "HFIF" { return .systemOrange }
        if name == "HFDV" || name == "HOP" { return .systemGreen }
        if name == "HFDM" || name == "HOT" { return .systemPurple }
        if name.hasPrefix("HFI") || name.hasPrefix("HS") || name == "HUS" { return .systemBlue }
        return .labelColor
    }

    private static func paint(_ name: String) {
        let ink = NSColor.labelColor.withAlphaComponent(0.82)
        let blue = NSColor.systemBlue
        let red = NSColor.systemRed
        let green = NSColor.systemGreen
        let eraser = NSColor.systemPurple
        func line(_ color: NSColor, _ points: [(CGFloat, CGFloat)], _ width: CGFloat = 1.4) {
            guard let first = points.first else { return }
            let p = NSBezierPath()
            p.lineCapStyle = .round
            p.lineJoinStyle = .round
            p.lineWidth = width
            p.move(to: NSPoint(x: first.0, y: first.1))
            for pt in points.dropFirst() { p.line(to: NSPoint(x: pt.0, y: pt.1)) }
            color.setStroke()
            p.stroke()
        }
        func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: NSColor, fill: Bool = false) {
            let p = NSBezierPath(roundedRect: NSRect(x:x,y:y,width:w,height:h), xRadius:1, yRadius:1)
            p.lineWidth = 1.25
            color.set()
            if fill { p.fill() } else { p.stroke() }
        }
        func mark(_ x: CGFloat, _ y: CGFloat, plus: Bool) {
            if plus {
                line(green,[(x-3,y),(x+3,y)],2)
                line(green,[(x,y-3),(x,y+3)],2)
            } else {
                line(red,[(x-2.5,y-2.5),(x+2.5,y+2.5)],2)
                line(red,[(x+2.5,y-2.5),(x-2.5,y+2.5)],2)
            }
        }
        func letter(_ text: String, _ x: CGFloat, _ y: CGFloat, _ color: NSColor, _ sz: CGFloat = 10) {
            (text as NSString).draw(at: NSPoint(x:x,y:y), withAttributes: [
                .font:NSFont.systemFont(ofSize:sz,weight:.bold),.foregroundColor:color
            ])
        }
        func erase() {
            let p = NSBezierPath()
            p.move(to: NSPoint(x:6, y:14))
            p.line(to:NSPoint(x:14,y:6))
            p.line(to:NSPoint(x:19,y:11))
            p.line(to:NSPoint(x:12,y:18))
            p.line(to:NSPoint(x:10,y:18))
            p.close()
            eraser.setFill()
            p.fill()
            line(.white,[(9,11),(14,16)],1.3)
            line(ink,[(10,18.5),(18,18.5)],1.1)
        }
        switch name {
        case "HOI", "HOW", "HOD", "HOA", "HOH":
            let vertical = name == "HOA" || name == "HOH"
            func axis(_ pts: [(CGFloat,CGFloat)], _ color: NSColor) {
                line(color, vertical ? pts.map{ ($0.1,$0.0) } : pts)
            }
            axis([(2,2),(2,18)], ink)
            axis([(18,2),(18,18)], ink)
            axis([(2,5),(18,5)], ink)
            if name == "HOI" || name == "HOA" {
                axis([(5,2),(5,5)], blue)
                axis([(15,2),(15,5)], blue)
                axis([(7.5,8),(4,11.5),(7.5,15)], blue)
                axis([(12.5,8),(16,11.5),(12.5,15)], blue)
                axis([(4,11.5),(16,11.5)], blue)
            } else if name == "HOD" {
                axis([(7,5),(7,18)],blue)
                axis([(13,5),(13,18)],blue)
            } else {
                axis([(4,9),(7,12),(4,15)], blue)
                axis([(16,9),(13,12),(16,15)], blue)
                axis([(7,12),(13,12)], blue)
            }
        case "HEA", "HEF", "HEC", "HEM", "HEL", "HER":
            if name == "HEA" {
                line(blue,[(5,1.5),(5,8)],1.7)
                line(blue,[(1.75,4.75),(8.25,4.75)],1.7)
                line(blue,[(9,8),(9,10)],1.5)
                line(blue,[(8,9),(10,9)],1.5)
            } else if name == "HEF" {
                letter("A",1,0,ink,13)
            } else if name == "HEC" {
                rect(1.5,2,11,8,ink)
                line(blue,[(4,5),(9,5)])
                line(blue,[(4,7.5),(7,7.5)])
            } else if name == "HEM" {
                rect(1.5,2,12,7,.systemPurple)
                line(.systemPurple,[(3,9),(3,12),(6,9)])
            } else {
                let first=NSBezierPath(ovalIn:NSRect(x:1,y:6,width:7,height:5))
                let second=NSBezierPath(ovalIn:NSRect(x:6,y:2,width:7,height:5))
                blue.setStroke()
                first.lineWidth=1.45
                second.lineWidth=1.45
                first.stroke()
                second.stroke()
            }
            if name == "HER" { mark(14.5,14.5,plus:false) } else { erase() }
        case "HII","HIR","HIC","HIS","HDD","HDR","HDC","HDS",
             "HOUR","HOUC","HOUS","HOUO","HOUL","HOUH":
            let sheet = ["HIS","HDS","HOUS","HOUH"].contains(name)
            let column = ["HIC","HDC","HOUC","HOUL"].contains(name)
            let row = ["HIR","HDR","HOUR","HOUO"].contains(name)
            rect(1.5,2.5,12,12,ink)
            if sheet {
                rect(4,1,6,3,blue,fill:true)
                line(ink,[(4,7),(11,7)],1)
                line(ink,[(4,10),(9,10)],1)
            } else {
                if column { rect(5.5,3,4,11,blue.withAlphaComponent(0.36),fill:true) }
                if row { rect(2,6.5,11,4,blue.withAlphaComponent(0.36),fill:true) }
                for i in 1...2 {
                    let a = CGFloat(i)*4
                    line(column ? blue : ink,[(1.5+a,2.5),(1.5+a,14.5)],1)
                    line(row ? blue : ink,[(1.5,2.5+a),(13.5,2.5+a)],1)
                }
            }
            if name.hasPrefix("HOU") {
                line(blue,[(9,15.5),(12,13),(16,13),(19,15.5),(16,18),(12,18),(9,15.5)])
                rect(13,14.5,2,2,blue,fill:true)
                if ["HOUR","HOUC","HOUS"].contains(name) { line(red,[(11,19),(17,11.5)],1.7) }
            } else { mark(15.5,15.5,plus:name.hasPrefix("HI")) }
        case "HUA":
            letter("x",5,0,ink,16)
            line(blue,[(5,3),(15,3)],1.5)
        case "HSS", "HSO":
            let ascending = name == "HSS"
            letter(ascending ? "A" : "Z",1,-1,blue,10)
            letter(ascending ? "Z" : "A",1,8,red,10)
            line(ink,[(14,2),(14,17)])
            line(ink,[(10.5,13.5),(14,17),(17.5,13.5)])
        case "HSC":
            line(ink,[(1,3),(16,3),(10,10),(10,15),(7,17),(7,10),(1,3)])
            mark(15.5,14.5,plus:false)
        case "PMN","PMW","PMR","PML","POP","POL":
            if name == "POL" {
                rect(1.5,4,17,12,ink)
                for y in [7,10,13] { line(blue,[(4,CGFloat(y)),(15,CGFloat(y))],1) }
            } else {
                rect(3.5,1,13,18,ink)
                if name == "POP" {
                    for y in [4,7,10,13] { line(blue,[(6,CGFloat(y)),(14,CGFloat(y))],1) }
                } else {
                    let m: CGFloat = name == "PMW" ? 4 : (name == "PMR" ? 1.6 : 2.8)
                    rect(3.5+m,1+m,13-2*m,18-2*m,blue)
                    if name == "PML" { line(.systemOrange,[(14,10),(14,15),(18,15)],2) }
                }
            }
        case "PRS","PRC","PRA":
            rect(1.5,2,13,13,ink)
            rect(4,4.5,8,8,blue)
            if name != "PRS" { mark(15,15,plus:name=="PRA") }
        case "PBI","PBR","PBA":
            line(ink,[(2,7),(2,2),(16,2),(16,7)])
            line(ink,[(2,12),(2,18),(8,18)])
            for x in [2,6,10,14] { line(blue,[(CGFloat(x),9.5),(CGFloat(x)+1.5,9.5)]) }
            if name == "PBA" {
                line(blue,[(12,12),(17,12),(17,18),(12,18)])
                line(blue,[(14,10),(11,12),(14,14)])
            } else { mark(14.5,15,plus:name=="PBI") }
        default:
            // Use a legible monogram if this OS predates a system symbol.
            letter(String(name.suffix(1)),5,1,ink,14)
        }
    }
}

// Reuse the menu and its controls. A fresh choice closure binds each visible
// row to this session so an older click cannot execute against a new list.
private final class ShortcutList {
    private var panel: NSPanel?
    private var box: NSVisualEffectView?
    private var controls: [(button: ShortcutHintButton, key: NSTextField, icon: NSImageView, title: NSTextField)] = []

    func prepare(frame: NSRect, count: Int, rowHeight: CGFloat) -> NSPanel {
        if panel == nil {
            let window = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
                                 backing: .buffered, defer: false)
            window.level = .popUpMenu
            window.isOpaque = false
            window.backgroundColor = .clear
            window.becomesKeyOnlyIfNeeded = true
            window.hasShadow = true
            window.isReleasedWhenClosed = false
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            let view = NSVisualEffectView(frame: NSRect(origin: .zero, size: frame.size))
            view.material = .popover
            view.state = .active
            view.wantsLayer = true
            view.layer?.cornerRadius = 10
            view.layer?.masksToBounds = true
            window.contentView = view
            panel = window
            box = view
        }
        let window = panel!
        if window.frame != frame { window.setFrame(frame, display: false) }
        box?.frame = NSRect(origin: .zero, size: frame.size)
        while controls.count < count {
            let button = ShortcutHintButton(frame: .zero)
            button.title = ""
            button.isBordered = false
            button.focusRingType = .none
            button.target = button
            button.action = #selector(ShortcutHintButton.choose)
            let key = NSTextField(labelWithString: "")
            key.font = .monospacedSystemFont(ofSize: 13, weight: .bold)
            key.textColor = .white
            key.alignment = .center
            key.frame = NSRect(x: 10, y: 4, width: 21, height: 18)
            key.wantsLayer = true
            key.layer?.cornerRadius = 4
            key.layer?.backgroundColor = NSColor(white: 0.18, alpha: 1).cgColor
            let icon = NSImageView(frame: NSRect(x: 40, y: 3, width: 20, height: 20))
            icon.imageScaling = .scaleProportionallyDown
            icon.setAccessibilityElement(false)
            let title = NSTextField(labelWithString: "")
            title.font = .systemFont(ofSize: 13)
            title.textColor = .labelColor
            title.frame = NSRect(x: 68, y: 4, width: frame.width - 80, height: 18)
            button.addSubview(key)
            button.addSubview(icon)
            button.addSubview(title)
            box?.addSubview(button)
            controls.append((button, key, icon, title))
        }
        for (index, row) in controls.enumerated() {
            row.button.selectItem = nil
            row.button.isHidden = index >= count
            if index < count {
                let y = frame.height - 8 - CGFloat(index + 1) * rowHeight
                row.button.frame = NSRect(x: 0, y: y, width: frame.width, height: rowHeight)
            }
        }
        return window
    }

    func configure(_ index: Int, prefix: String, key: String, title: String, handler: @escaping () -> Void) {
        let row = controls[index]
        row.button.setAccessibilityLabel(title + ", " + key)
        row.key.stringValue = key
        let name = ShortcutSymbols.name(prefix, key)
        let image = ShortcutSymbols.image(name, appearance: row.icon.effectiveAppearance)
        row.icon.image = image
        row.icon.contentTintColor = image.isTemplate ? ShortcutSymbols.tint(name) : nil
        row.title.stringValue = title.replacingOccurrences(of: "...", with: "…")
        row.button.selectItem = handler
    }
}

private let shortcutList = ShortcutList()

// Keep the worksheet in charge of focus while shortcuts are incomplete.
// Keyboard input and a click on a row share the exact same dispatch.
func showMenuHints(pid: pid_t, prefix: String, started: Date) {
    guard hints.matches(started, prefix), let rows = menuHints[prefix],
          NSWorkspace.shared.frontmostApplication?.processIdentifier == pid,
          let primary = NSScreen.screens.first(where: { $0.frame.origin == .zero }) ?? NSScreen.screens.first else { return }
    let anchorKey = prefix.hasPrefix("HE") ? "E" : String(prefix.suffix(1))
    let anchor = hintAnchors[anchorKey] ?? (menuHints[currentDrawnBuffer] == nil ? nil :
        CGRect(x: currentMenuRect.midX, y: currentMenuRect.maxY + 4, width: 1, height: 1))
    let visible = (anchor.flatMap { rect in NSScreen.screens.first { $0.frame.intersects(rect) } }
                   ?? NSScreen.main ?? primary).visibleFrame
    clearBadges()
    let width: CGFloat = 288
    let row: CGFloat = 26
    let height = CGFloat(rows.count) * row + 16
    let x = min(max((anchor?.midX ?? visible.midX) - width / 2, visible.minX + 6), visible.maxX - width - 6)
    let y = min(max((anchor?.minY ?? (visible.maxY - 110)) - height - 4, visible.minY + 6), visible.maxY - height - 6)
    let frame = NSRect(x: x, y: y, width: width, height: height)
    let panel = shortcutList.prepare(frame: frame, count: rows.count, rowHeight: row)
    for (index, item) in rows.enumerated() {
        let (key, name) = item
        shortcutList.configure(index, prefix: prefix, key: key, title: name) {
            guard hints.matches(started, prefix),
                  NSWorkspace.shared.frontmostApplication?.processIdentifier == pid else { return }
            onKeyboard {
                guard armed, buffer == prefix, armedAt == started else { return }
                _ = chooseMenuItem(key, pid: pid)
            }
        }
    }
    currentDrawnBuffer = prefix
    currentMenuRect = frame
    badgeWindows.append(panel)
    if !panel.isVisible { panel.orderFrontRegardless() }
    if panel.isVisible { hints.markVisible(started) }
}

// Each read crosses the Office process boundary. Read a control once and
// discard the snapshot after this scan. Commands still resolve fresh targets.
struct RibbonNode {
    let element: AXUIElement
    let kind: String
    let text: String
    let detail: String
    let help: String
    let rect: CGRect?
    let nested: [AXUIElement]

    private static let fields = [kAXRoleAttribute, kAXTitleAttribute, kAXDescriptionAttribute,
                                 kAXHelpAttribute, kAXPositionAttribute, kAXSizeAttribute,
                                 kAXChildrenAttribute] as CFArray

    init(_ e: AXUIElement) {
        element = e
        var raw: CFArray?
        let request = OfficeRequest.current
        let result: AXError = request?.valid == false ? .cannotComplete :
            AXUIElementCopyMultipleAttributeValues(e, Self.fields, AXCopyMultipleAttributeOptions(rawValue: 0), &raw)
        request?.check(result)
        if result == .success,
           let values = raw as? [AnyObject], values.count == 7,
           let r = values[0] as? String, !r.isEmpty {
            kind = r
            text = values[1] as? String ?? ""
            detail = values[2] as? String ?? ""
            help = values[3] as? String ?? ""
            nested = values[6] as? [AXUIElement] ?? []
            var p = CGPoint.zero, size = CGSize.zero
            if CFGetTypeID(values[4]) == AXValueGetTypeID(), CFGetTypeID(values[5]) == AXValueGetTypeID(),
               AXValueGetValue(values[4] as! AXValue, .cgPoint, &p),
               AXValueGetValue(values[5] as! AXValue, .cgSize, &size) {
                rect = CGRect(origin: p, size: size)
            } else {
                rect = nil
            }
        } else {
            // Some Office versions implement individual attributes only.
            kind = role(e)
            text = title(e)
            detail = (attr(e, kAXDescriptionAttribute) as? String) ?? ""
            help = ["AXCheckBox","AXMenuButton","AXButton"].contains(kind) ? (attr(e, kAXHelpAttribute) as? String ?? "") : ""
            rect = frameOf(e)
            nested = children(e)
        }
    }

    var isTab: Bool { kind == "AXTabButton" || kind == "AXRadioButton" }
    var selected: Bool {
        guard isTab else { return false }
        let value = attr(element, kAXValueAttribute)
        return (value as? Int) == 1 || (value as? String) == "1"
    }
}

func collectRibbonBadges(pid: pid_t, mode: String) -> [(String, CGRect)] {
    let app = AXUIElementCreateApplication(pid)
    let wins = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
    guard !hasExcelKeyTips(wins), let main = activeStandardWindow(app, wins),
          let group = children(main).first(where: { role($0) == "AXTabGroup" }) else { return [] }

    var hits = [(String, CGRect)]()
    let roots = children(group).map(RibbonNode.init)
    let tabs = roots.filter { $0.isTab }
    if mode == "tabs" {
        for tab in tabs {
            guard let key = tabKeyTips[tab.text], let f = tab.rect, f.height > 0, f.width > 0 else { continue }
            let width: CGFloat = key.count > 1 ? 22 : 16
            hits.append((key, CGRect(x: f.midX - width/2, y: f.maxY - 8, width: width, height: 16)))
        }
        return hits
    }
    guard let level = ribbonLevel(mode), let map = ribbonTipsByTab[level.tab] else { return [] }
    if let selected = tabs.first(where: { $0.selected }),
       let actual = tabKeyTips[selected.text], actual != level.tab {
        // The ribbon has not caught up with the keystroke. Let the next pass retry.
        return []
    }
    var collapsedEditing: CGRect?
    var seen = Set<String>()
    func suffix(_ key: String) -> String? {
        guard key.hasPrefix(level.typed), key.count > level.typed.count else { return nil }
        return String(key.dropFirst(level.typed.count))
    }
    func add(_ key: String, _ rect: CGRect) {
        guard let tail = suffix(key), seen.insert(key).inserted else { return }
        let width: CGFloat = tail.count > 1 ? 22 : 16
        hits.append((tail, CGRect(x: rect.midX - width/2, y: rect.maxY - 14, width: width, height: 16)))
    }
    func scan(_ node: RibbonNode, depth: Int) {
        guard depth <= 8 else { return }
        let r = node.kind
        if ["AXTabButton","AXRadioButton","AXMenu","AXPopover","AXStaticText","AXLayoutArea","AXTable"].contains(r) { return }
        let t = node.text.replacingOccurrences(of: "\u{2011}", with: "-")
        let d = node.detail
        var key = map[t] ?? map[d]
        if level.tab == "H" {
            if r == "AXComboBox" {
                if d.hasPrefix("Font Size:") { key = "FS" }
                else if d.hasPrefix("Font:") { key = "FF" }
                else if d.hasPrefix("Number Format") { key = "N" }
            }
            if (r == "AXCheckBox" || r == "AXToggleButton") && t == "Format" { key = "FP" }
            if t == "Editing" || d == "Editing" { collapsedEditing = node.rect }
        } else if level.tab == "P" {
            if r == "AXCheckBox", !node.help.isEmpty { key = map[node.help] }
            if d.hasPrefix("Width:") { key = "W" }
            if d.hasPrefix("Height:") { key = "H" }
        }
        if let key = key, let f = node.rect, f.width > 0, f.height > 0 { add(key, f) }
        if r == "AXButton" || r == "AXMenuButton" || r == "AXCheckBox" || r == "AXComboBox" || r == "AXToggleButton" { return }
        for c in node.nested { scan(RibbonNode(c), depth: depth + 1) }
    }
    for node in roots where !node.isTab { scan(node, depth: 1) }
    if let rect = collapsedEditing {
        // These five buttons share one position when Excel collapses Editing.
        // Show distinct keys in a strip, never stacked on top of one another.
        let keys = ["U", "FI", "E", "S", "FD"].filter { !seen.contains($0) && suffix($0) != nil }
        for (i, key) in keys.enumerated() {
            let x = rect.midX + (CGFloat(i) - CGFloat(keys.count - 1) / 2) * 24
            add(key, CGRect(x: x - 8, y: rect.maxY - 1, width: 16, height: 16))
        }
    }
    return hits
}

let functionLibraryWindows: Set<String> = [
    "Recently Used", "Financial", "Logical", "Text", "Date & Time",
    "Lookup & Reference", "Math & Trig",
    "Statistical", "Engineering", "Cube", "Information", "Compatibility", "Web"
]

func collectAXBadges(pid: pid_t, windowTitle: String) -> [(String, CGRect)] {
    let app = AXUIElementCreateApplication(pid)
    let wins = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
    var hits: [(String, CGRect)] = []
    let onlyInsertFunction = functionLibraryWindows.contains(windowTitle)
    var menus = wins.filter { subrole($0) != "AXStandardWindow" && popupWindowMatches(title($0), windowTitle) }
    if menus.isEmpty, let main = activeStandardWindow(app, wins),
       let attached = findRibbonDropdown(main, buttonTitle: windowTitle) {
        menus.append(attached)
    }
    for w in menus {
        func walk(_ e: AXUIElement, depth: Int = 0) {
            if depth > 8 { return }
            let r = role(e)
            if r != "AXWindow" && r != "AXMenu" {
                let t = title(e)
                let d = (attr(e, kAXDescriptionAttribute) as? String) ?? ""
                let rawKey = !t.isEmpty ? t : d
                let firstLine = rawKey.components(separatedBy: "\n").first ?? rawKey
                let letter: String?
                if onlyInsertFunction {
                    letter = (rawKey == "Insert Function..." || firstLine == "Insert Function...") ? "F" : nil
                } else {
                    let normalized = firstLine.replacingOccurrences(of: "…", with: "...")
                    letter = axTitleBadges[rawKey] ?? axTitleBadges[firstLine] ?? axTitleBadges[normalized]
                }
                if let letter = letter, let f = frameOf(e), f.width > 0 && f.height > 0 {
                    if windowTitle == "Themes" && r != "AXMenuButton" {
                        // Only badge the bottom menu buttons in Themes gallery
                    } else {
                        let w: CGFloat = letter.count > 1 ? 22 : 16
                        let badgeFrame = CGRect(x: f.minX + 8, y: f.midY - 8, width: w, height: 16)
                        hits.append((letter, badgeFrame))
                    }
                }
            }
            for c in children(e) { walk(c, depth: depth + 1) }
        }
        walk(w)
    }
    return hits
}

// Compute screen coordinates without creating a separate window per label.
// Accessibility uses a top-left origin, AppKit uses bottom-left on the primary screen.
struct HintGeometry {
    let frame: CGRect
    let items: [(label: String, local: CGRect)]
    let anchors: [String: CGRect]

    init?(_ hits: [(String, CGRect)], primaryTop: CGFloat, screens: [CGRect]) {
        var bounds = CGRect.null
        var labels: [(String, CGRect)] = []
        var frames: [String: CGRect] = [:]
        for (label, source) in hits {
            guard !label.isEmpty, source.origin.x.isFinite, source.origin.y.isFinite,
                  source.width.isFinite, source.height.isFinite, source.width > 0, source.height > 0 else { continue }
            let rect = CGRect(x: source.minX, y: primaryTop - source.maxY,
                              width: source.width, height: source.height)
            guard screens.contains(where: { $0.intersects(rect) }) else { continue }
            if frames[label] == nil { frames[label] = rect }
            labels.append((label, rect))
            bounds = bounds.union(rect)
        }
        guard !labels.isEmpty, !bounds.isNull, !bounds.isInfinite else { return nil }
        let whole = bounds.integral
        frame = whole
        anchors = frames
        items = labels.map { ($0.0, $0.1.offsetBy(dx: -whole.minX, dy: -whole.minY)) }
    }
}

// AppKit is only touched on the main run loop, outside the keyboard callback.
private final class HintCanvas: NSView {
    var items: [(label: String, local: CGRect)] = []
    var disabled = Set<String>()
    override var isOpaque: Bool { false }
    override func draw(_ dirtyRect: NSRect) {
        NSColor.clear.setFill()
        dirtyRect.fill(using: .copy)
        for item in items where item.local.intersects(dirtyRect) {
            let label = item.label as NSString
            let bounds = item.local.insetBy(dx: 0.25, dy: 0.25)
            let shape = NSBezierPath(roundedRect: bounds, xRadius: 2, yRadius: 2)
            NSColor(white: disabled.contains(item.label) ? 0.46 : 0.15, alpha: 0.88).setFill()
            shape.fill()
            NSColor(white: 1.0, alpha: 0.4).setStroke()
            shape.lineWidth = 0.5
            shape.stroke()
            let style: [NSAttributedString.Key: Any] = [
                .font: NSFont.boldSystemFont(ofSize: label.length > 1 ? 10 : 11),
                .foregroundColor: NSColor.white
            ]
            let size = label.size(withAttributes: style)
            let at = NSPoint(x: (bounds.midX - size.width / 2).rounded(),
                             y: (bounds.midY - size.height / 2).rounded())
            label.draw(at: at, withAttributes: style)
        }
    }
}

private var hintCanvasPanel: NSPanel?
private var hintAnchors: [String: CGRect] = [:]

private func reusableHintPanel(_ frame: CGRect) -> NSPanel {
    if let panel = hintCanvasPanel { return panel }
    let panel = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
                        backing: .buffered, defer: false)
    panel.level = .popUpMenu
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.isReleasedWhenClosed = false
    panel.hasShadow = false
    panel.ignoresMouseEvents = true
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    panel.contentView = HintCanvas(frame: NSRect(origin: .zero, size: frame.size))
    hintCanvasPanel = panel
    return panel
}

func clearBadges() {
    guard Thread.isMainThread else {
        DispatchQueue.main.async { clearBadges() }
        return
    }
    let obsolete = badgeWindows
    badgeWindows.removeAll()
    hintAnchors.removeAll()
    currentDrawnBuffer = ""
    currentMenuRect = .zero
    guard !obsolete.isEmpty else { return }
    DispatchQueue.main.async {
        // A fast second request might already have reused the same overlay.
        for panel in obsolete where !badgeWindows.contains(where: { $0 === panel }) {
            panel.orderOut(nil)
        }
    }
}

func drawBadges(_ hits: [(String, CGRect)], forBuffer buf: String, menuRect: CGRect, disabled: Set<String> = []) {
    guard hints.active,
          let primary = NSScreen.screens.first(where: { $0.frame.origin == .zero }) ?? NSScreen.screens.first,
          let geometry = HintGeometry(hits, primaryTop: primary.frame.maxY, screens: NSScreen.screens.map({ $0.frame }))
          else { return }
    if currentDrawnBuffer == buf && currentMenuRect.equalTo(menuRect) &&
        !badgeWindows.isEmpty && hintAnchors == geometry.anchors &&
        (hintCanvasPanel?.contentView as? HintCanvas)?.disabled == disabled { return }

    let panel = reusableHintPanel(geometry.frame)
    guard let canvas = panel.contentView as? HintCanvas else { return }
    for other in badgeWindows where other !== panel { other.orderOut(nil) }
    if panel.frame != geometry.frame { panel.setFrame(geometry.frame, display: false) }
    canvas.frame = NSRect(origin: .zero, size: geometry.frame.size)
    canvas.disabled = disabled
    canvas.items = geometry.items
    canvas.needsDisplay = true
    currentDrawnBuffer = buf
    currentMenuRect = menuRect
    hintAnchors = geometry.anchors
    badgeWindows = [panel]
    if !panel.isVisible { panel.orderFrontRegardless() }
}

// Only accessibility reads happen off the main queue. Session identity,
// windows and the set of in-flight requests stay on the main run loop.
private var badgeScans = Set<Date>()
private let badgeQueue = DispatchQueue(label: "com.altkeys.badgeReads", qos: .userInitiated)

func readBadgeTargets(pid: pid_t, currentBuffer: String) -> [(String, CGRect)] {
    if currentBuffer.isEmpty || ribbonLevel(currentBuffer) != nil {
        return collectRibbonBadges(pid: pid, mode: currentBuffer.isEmpty ? "tabs" : currentBuffer)
    }

    var hits: [(String, CGRect)] = []
    switch currentBuffer {
    case "HL":
        hits = collectAXBadges(pid: pid, windowTitle: "Conditional Formatting")
    case "HLH":
        hits = collectAXBadges(pid: pid, windowTitle: "Highlight Cells Rules")
    case "HLT":
        hits = collectAXBadges(pid: pid, windowTitle: "Top/Bottom Rules")
    case "HLC":
        hits = collectAXBadges(pid: pid, windowTitle: "Clear Rules")
    case "HB":
        hits = collectAXBadges(pid: pid, windowTitle: "Borders")
    case "HH":
        hits = collectAXBadges(pid: pid, windowTitle: "Shading")
    case "HM":
        hits = collectAXBadges(pid: pid, windowTitle: "Merge & Center")
    case "HFQ":
        hits = collectAXBadges(pid: pid, windowTitle: "Orientation")
    case "HT":
        hits = collectAXBadges(pid: pid, windowTitle: "Format as Table")
    case "HJ":
        hits = collectAXBadges(pid: pid, windowTitle: "Cell Styles")
    case "HW":
        hits = collectAXBadges(pid: pid, windowTitle: "Wrap Text")
    case "HFC":
        hits = collectAXBadges(pid: pid, windowTitle: "Font Color")
    case "H3":
        hits = collectAXBadges(pid: pid, windowTitle: "Underline")
    case "NFR":
        hits = collectAXBadges(pid: pid, windowTitle: "Forms")
    case "NF1":
        hits = collectAXBadges(pid: pid, windowTitle: "From Picture")
    case "NP1":
        hits = collectAXBadges(pid: pid, windowTitle: "Pictures")
    case "NP1C", "NP1I":
        hits = collectAXBadges(pid: pid, windowTitle: "Place in Cell")
    case "NP1O", "NP1V":
        hits = collectAXBadges(pid: pid, windowTitle: "Place over Cells")
    case "NS3":
        hits = collectAXBadges(pid: pid, windowTitle: "3D Models")
    case "NM":
        hits = collectAXBadges(pid: pid, windowTitle: "SmartArt")
    case "NY5":
        hits = collectAXBadges(pid: pid, windowTitle: "Sparklines")
    case "JIE":
        hits = collectAXBadges(pid: pid, windowTitle: "Eraser")
    case "JIA":
        hits = collectAXBadges(pid: pid, windowTitle: "Add")
    case "PTH":
        hits = collectAXBadges(pid: pid, windowTitle: "Themes")
    case "MU":
        hits = collectAXBadges(pid: pid, windowTitle: "AutoSum")
    case "MR":
        hits = collectAXBadges(pid: pid, windowTitle: "Recently Used")
    case "MI":
        hits = collectAXBadges(pid: pid, windowTitle: "Financial")
    case "ML":
        hits = collectAXBadges(pid: pid, windowTitle: "Logical")
    case "MT":
        hits = collectAXBadges(pid: pid, windowTitle: "Text")
    case "ME":
        hits = collectAXBadges(pid: pid, windowTitle: "Date & Time")
    case "MO":
        hits = collectAXBadges(pid: pid, windowTitle: "Lookup & Reference")
    case "MG":
        hits = collectAXBadges(pid: pid, windowTitle: "Math & Trig")
    case "MQ":
        hits = collectAXBadges(pid: pid, windowTitle: "More Functions")
    case "MQS":
        hits = collectAXBadges(pid: pid, windowTitle: "Statistical")
    case "MQE":
        hits = collectAXBadges(pid: pid, windowTitle: "Engineering")
    case "MQC":
        hits = collectAXBadges(pid: pid, windowTitle: "Cube")
    case "MQI":
        hits = collectAXBadges(pid: pid, windowTitle: "Information")
    case "MQM", "MQO":
        hits = collectAXBadges(pid: pid, windowTitle: "Compatibility")
    case "MQW":
        hits = collectAXBadges(pid: pid, windowTitle: "Web")
    case "MM":
        hits = collectAXBadges(pid: pid, windowTitle: "Define Name")
    case "MA":
        hits = collectAXBadges(pid: pid, windowTitle: "Remove Arrows")
    case "MK":
        hits = collectAXBadges(pid: pid, windowTitle: "Error Checking")
    case "MX":
        hits = collectAXBadges(pid: pid, windowTitle: "Calculation Options")
    case "MXC", "MXV":
        hits = collectAXBadges(pid: pid, windowTitle: "Compatibility Version")
    case "APN":
        hits = collectAXBadges(pid: pid, windowTitle: "Get Data (Power Query)")
    case "AF1":
        hits = collectAXBadges(pid: pid, windowTitle: "From Picture")
    case "AR":
        hits = collectAXBadges(pid: pid, windowTitle: "Refresh All")
    case "AV1":
        hits = collectAXBadges(pid: pid, windowTitle: "Data Validation")
    case "AW":
        hits = collectAXBadges(pid: pid, windowTitle: "What-If Analysis")
    case "AG":
        hits = collectAXBadges(pid: pid, windowTitle: "Group")
    case "AU":
        hits = collectAXBadges(pid: pid, windowTitle: "Ungroup")
    case "RA":
        hits = collectAXBadges(pid: pid, windowTitle: "Check Accessibility")
    case "RT":
        hits = collectAXBadges(pid: pid, windowTitle: "Notes")
    case "RR":
        hits = collectAXBadges(pid: pid, windowTitle: "Restrict Permission")
    case "RH2":
        hits = collectAXBadges(pid: pid, windowTitle: "Hide Ink")
    case "WZSE1":
        hits = collectAXBadges(pid: pid, windowTitle: "Focus Cell")
    case "WF":
        hits = collectAXBadges(pid: pid, windowTitle: "Freeze Panes")
    case "WW":
        hits = collectSwitchWindowsBadges(pid: pid)
    case "UN":
        hits = collectAXBadges(pid: pid, windowTitle: "New Script")
    case "UV":
        hits = collectAXBadges(pid: pid, windowTitle: "View Scripts")
    default:
        break
    }
    return hits
}

func refreshBadges(pid: pid_t, currentBuffer: String, after delay: Double) {
    let started = armedAt
    let turn = currentTurn
    DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
        guard hints.matches(started, currentBuffer), !hints.isVisible(started),
              NSWorkspace.shared.frontmostApplication?.processIdentifier == pid,
              menuHints[currentBuffer] == nil, badgeScans.insert(started).inserted else { return }
        let job = OfficeRequest(pid, turn, currentBuffer, seconds: 1.25)
        badgeQueue.async {
            defer { DispatchQueue.main.async { badgeScans.remove(started) } }
            guard job.valid, hints.matches(started, currentBuffer) else { return }
            let hits = OfficeRequest.$current.withValue(job) {
                readBadgeTargets(pid: pid, currentBuffer: currentBuffer)
            }
            guard job.valid, !hits.isEmpty else { return }
            DispatchQueue.main.async {
                guard hints.matches(started, currentBuffer),
                      NSWorkspace.shared.frontmostApplication?.processIdentifier == pid else { return }
                let bounds = hits.reduce(CGRect.null) { $0.union($1.1) }
                drawBadges(hits, forBuffer: currentBuffer, menuRect: bounds)
                if currentDrawnBuffer == currentBuffer, badgeWindows.contains(where: { $0.isVisible }) {
                    hints.markVisible(started)
                }
            }
        }
    }
}

// Reuse the Excel canvas for ribbon letters and the same nonactivating rows
// for nested choices. No hint panel should take focus from the document.
private let officeList = ShortcutList()

private func renderOfficePage(_ page: OfficePage, host: OfficeHost, pid: pid_t, prefix: String,
                              stamp: Date, typed: String, selected: Int?) {
    guard hints.matches(stamp,prefix), NSWorkspace.shared.frontmostApplication?.processIdentifier == pid,
          let primary = NSScreen.screens.first(where: { $0.frame.origin == .zero }) ?? NSScreen.screens.first else { return }
    var indices = page.rows.indices.filter { page.rows[$0].key.hasPrefix(typed) }
    guard !indices.isEmpty else { return }
    var keys = indices.map { String(page.rows[$0].key.dropFirst(typed.count)) }
    let menu: Bool
    if case .menu = page.layer { menu = true } else { menu = false }
    var badgeBoundary: CGRect?
    let fullIndices = indices, fullKeys = keys
    if !menu && selected == nil {
        let screens = NSScreen.screens.map { screen -> CGRect in
            let frame = screen.visibleFrame
            return CGRect(x:frame.minX,y:primary.frame.maxY-frame.maxY,width:frame.width,height:frame.height)
        }
        let layout = OfficePlacement.layout(indices.map { page.rows[$0] },keys:keys,screens:screens)
        let hits = layout.badges
        if !hits.isEmpty {
            let bounds = hits.reduce(CGRect.null) { $0.union($1.1) }
            let disabled = Set(indices.enumerated().compactMap { i,index in
                page.rows[index].enabled ? nil : keys[i]
            })
            drawBadges(hits,forBuffer:prefix,menuRect:bounds,disabled:disabled)
            if currentDrawnBuffer == prefix, hintAnchors.count == hits.count,
               hintCanvasPanel?.isVisible == true {
                if layout.list.isEmpty {
                    hints.markVisible(stamp)
                    return
                }
                // List only the missing badges. Keep page indices for click
                // handling even after typing the first letter of a key.
                indices = layout.list.map { indices[$0] }
                keys = layout.list.map { keys[$0] }
                badgeBoundary = bounds
            }
        }
    }
    let anchor = (badgeBoundary ?? page.anchor ?? page.rows.first?.rect).flatMap { rect -> CGRect? in
        guard !rect.isInfinite, !rect.isNull, rect.midX.isFinite, rect.midY.isFinite else { return nil }
        return CGRect(x:rect.minX, y:primary.frame.maxY - rect.maxY, width:rect.width, height:rect.height)
    }
    let screen = anchor.flatMap { a in NSScreen.screens.first { $0.frame.intersects(a) } } ?? NSScreen.main ?? primary
    let visible = screen.visibleFrame.insetBy(dx:6,dy:6)
    let rowH: CGFloat = 26
    // Choose a side with room for readable rows. If even the larger
    // side is too small, one full list is clearer than a covered badge.
    var above = false
    var space = visible.height
    if badgeBoundary != nil, let region = anchor {
        let below = region.minY - visible.minY - 5
        let over = visible.maxY - region.maxY - 5
        let maxColumns = max(1,Int(visible.width / 160))
        let needed = CGFloat((indices.count + maxColumns - 1) / maxColumns) * rowH + 16
        if max(below,over) >= needed {
            above = over > below
            space = min(visible.height,above ? over : below)
        } else {
            badgeBoundary = nil
            indices = fullIndices
            keys = fullKeys
        }
    }
    let rows = min(max(Int((space - 16) / rowH),1),indices.count)
    let columns = (indices.count + rows - 1) / rows
    let width = min(306,visible.width / CGFloat(columns))
    let size = CGSize(width: width * CGFloat(columns), height: CGFloat(rows) * rowH + 16)
    var x = (anchor?.midX ?? visible.midX) - size.width / 2
    var top = (anchor?.minY ?? (visible.maxY - 105)) - 4
    if above, let a = anchor { top = a.maxY + 4 + size.height }
    if let a = anchor, a.height > 55 && menu {
        // Keep the native popup readable if it remains alongside the helper.
        x = a.maxX + size.width + 6 < visible.maxX ? a.maxX + 6 : a.minX - size.width - 6
        top = a.maxY
    }
    let frame = CGRect(x:min(max(visible.minX,x),visible.maxX-size.width),
                       y:min(max(visible.minY,top-size.height),visible.maxY-size.height),
                       width:size.width,height:size.height)
    if badgeBoundary == nil { clearBadges() }
    let panel = officeList.prepare(frame:frame,count:indices.count,rowHeight:rowH)
    for (i,index) in indices.enumerated() {
        let item = page.rows[index]
        let box = CGRect(x:CGFloat(i / rows) * width,
                         y:frame.height - 8 - CGFloat(i % rows + 1) * rowH,
                         width:width,height:rowH)
        officeList.configureOffice(i, frame:box, key:keys[i], title:item.title, item:item,
                                   host:host, layer:page.layer, highlighted:selected == index) {
            guard hints.matches(stamp,prefix), NSWorkspace.shared.frontmostApplication?.processIdentifier == pid else { return }
            onKeyboard {
                guard armed, armedAt == stamp, buffer == prefix, let nav = officeNavigation,
                      nav.pid == pid, nav.host == host else { return }
                let effect = nav.flow.select(index)
                nav.transition(effect)
            }
        }
    }
    currentDrawnBuffer = prefix
    currentMenuRect = frame
    if !badgeWindows.contains(where: { $0 === panel }) { badgeWindows.append(panel) }
    if !panel.isVisible { panel.orderFrontRegardless() }
    if panel.isVisible { hints.markVisible(stamp) }
}

private extension ShortcutList {
    func configureOffice(_ i: Int, frame: CGRect, key: String, title: String, item: OfficeItem,
                         host: OfficeHost, layer: OfficeLayer, highlighted: Bool, handler: @escaping () -> Void) {
        let row = controls[i]
        row.button.frame = frame
        row.button.isEnabled = item.enabled
        row.button.alphaValue = item.enabled ? 1 : 0.48
        row.button.wantsLayer = true
        row.button.layer?.backgroundColor = highlighted ? NSColor.controlAccentColor.withAlphaComponent(0.25).cgColor : nil
        row.button.setAccessibilityLabel(title + ", " + key)
        row.key.frame = NSRect(x:8,y:4,width:32,height:18)
        row.key.stringValue = key
        row.icon.frame = NSRect(x:48,y:3,width:20,height:20)
        let artwork = OfficeResources.image(host,layer,item,row.icon.effectiveAppearance)
        row.icon.image = artwork
        row.icon.contentTintColor = artwork.isTemplate ? (host == .slides ? .systemOrange : host == .notes ? .systemPurple : .systemBlue) : nil
        row.title.frame = NSRect(x:76,y:4,width:max(1,frame.width - 84),height:18)
        row.title.lineBreakMode = .byTruncatingTail
        row.title.stringValue = (item.checked ? "✓ " : "") + item.caption.replacingOccurrences(of:"...",with:"…") + (item.expandable ? "  ›" : "")
        row.button.toolTip = title
        row.button.selectItem = handler
    }
}

private func officeActions(_ element: AXUIElement) -> [String] {
    guard let job = OfficeRequest.current, job.valid else { return [] }
    var list: CFArray?
    let result = AXUIElementCopyActionNames(element, &list)
    job.check(result)
    return job.valid && result == .success ? (list as? [String] ?? []) : []
}

func officeShowsMenu(_ element: AXUIElement) -> Bool { officeActions(element).contains(kAXShowMenuAction) }
func officeCanPress(_ element: AXUIElement) -> Bool { officeActions(element).contains(kAXPressAction) }

// The installed Excel engine retains its own prefixes, badge maps and actions.
// Other hosts use only their active ribbon. Never consult an Excel action table.
func officeValueIsSettable(_ element: AXUIElement) -> Bool {
    guard let job = OfficeRequest.current, job.valid else { return false }
    var canWrite = DarwinBoolean(false)
    let result = AXUIElementIsAttributeSettable(element, kAXValueAttribute as CFString, &canWrite)
    job.check(result)
    return job.valid && result == .success && canWrite.boolValue
}

func officeJobIsValid(_ pid: pid_t) -> Bool {
    guard let job = OfficeRequest.current, job.pid == pid else { return false }
    return job.valid
}

private final class OfficeNavigation {
    let host: OfficeHost
    let pid: pid_t
    let driver: OfficeDriver
    var flow = OfficeFlow()
    var generation = 0
    var terminal = false
    init(_ host: OfficeHost, _ pid: pid_t) {
        self.host = host
        self.pid = pid
        driver = OfficeDriver(host:host,pid:pid)
    }

    func transition(_ effect: OfficeEffect) {
        guard armed, officeNavigation === self else { return }
        switch effect {
        case .ignore: return
        case .unavailable:
            disarm(dismissKeyTips:true)
            setStatus("⌥ —")
            DispatchQueue.main.asyncAfter(deadline:.now()+0.85) {
                if !hints.active { statusItem?.button?.title = "⌥" }
            }
        case .done:
            officeNavigation = nil
            finish(flow.prefix)
        case .cancel: disarm(dismissKeyTips:true)
        case .render:
            guard let page = flow.page else { return }
            buffer = flow.prefix
            touchShortcut()
            setStatus(buffer.isEmpty ? "⌥…" : "⌥ " + buffer)
            let stamp = armedAt, pid = self.pid, host = self.host, typed = flow.typed
            let selected = flow.highlighted, prefix = buffer
            DispatchQueue.main.async {
                renderOfficePage(page, host:host, pid:pid, prefix:prefix, stamp:stamp,
                                 typed:typed, selected:selected)
            }
        case .send(let step):
            generation += 1
            let expected = generation
            if case .choose(let i) = step, let page = flow.page {
                terminal = !page.rows[i].expandable
            } else { terminal = false }
            buffer = flow.prefix
            touchShortcut()
            let owner = currentTurn, backend = driver, pid = self.pid
            let request = OfficeRequest(pid,owner,nil,seconds:1.8)
            actionQueue.async { [weak self] in
                let reply: OfficeReply = OfficeRequest.$current.withValue(request) {
                    guard request.valid, acceptsOfficeWindow(request) else { return .unavailable }
                    let answer = backend.perform(step)
                    return request.valid ? answer : .unavailable
                }
                DispatchQueue.main.async {
                    guard NSWorkspace.shared.frontmostApplication?.processIdentifier == pid else { return }
                    onKeyboard { [weak self] in
                        guard let nav = self, officeNavigation === nav, nav.generation == expected,
                              keyboardTarget()?.processIdentifier == pid, currentTurn === owner else { return }
                        let effect = nav.flow.accept(reply)
                        nav.transition(effect)
                    }
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.95) { [weak self] in
                onKeyboard { [weak self] in
                    guard let nav = self, officeNavigation === nav, nav.generation == expected,
                          nav.flow.waiting else { return }
                    nav.transition(.unavailable)
                }
            }
        }
    }
}

private var officeNavigation: OfficeNavigation?
private func beginOfficeNavigation(_ host: OfficeHost, _ pid: pid_t) {
    let nav = OfficeNavigation(host,pid)
    officeNavigation = nav
    nav.transition(.send(.start))
}

private func abandonOfficeNavigation(_ close: Bool) {
    guard let nav = officeNavigation else { return }
    officeNavigation = nil
    if close {
        let backend = nav.driver
        let pid = nav.pid
        // Dismiss only a menu this session opened, never a new window's menu.
        let prior = currentTurn
        let job = OfficeRequest(pid,OfficeTurn(Cancellation()),nil,seconds:0.5)
        actionQueue.async {
            guard let original = prior.window else { return }
            job.turn.window = original
            OfficeRequest.$current.withValue(job) {
                if acceptsOfficeWindow(job) { _ = backend.perform(.cancel) }
            }
        }
    }
}

private let officeKeyNames: [Int64:String] = [
    0:"A", 1:"S", 2:"D", 3:"F", 4:"H", 5:"G", 6:"Z", 7:"X", 8:"C", 9:"V",
    11:"B",12:"Q",13:"W",14:"E",15:"R",16:"Y",17:"T",18:"1",19:"2",20:"3",
    21:"4",22:"6",23:"5",25:"9",26:"7",28:"8",29:"0",31:"O",32:"U",34:"I",
    35:"P",37:"L",38:"J",40:"K",45:"N",46:"M",36:"enter",76:"enter",53:"escape",
    51:"delete",125:"down",126:"up"
]

private func officeKey(_ code: Int64, _ pid: pid_t) -> Bool {
    if optionDown {
        otherKeyUsed = true
        if armed { disarm(dismissKeyTips:false) }
        return false
    }
    guard armed, let nav = officeNavigation, nav.pid == pid else {
        if optionOwner != nil { resetKeyboardState() }
        return false
    }
    guard let key = officeKeyNames[code], !nav.terminal else {
        disarm(dismissKeyTips:false)
        return false
    }
    let result = nav.flow.input(key)
    nav.transition(result)
    consumedShortcutKey = code
    return true
}

func setStatus(_ s: String) {
    DispatchQueue.main.async { statusItem?.button?.title = s }
}

func disarm(dismissKeyTips: Bool = true) {
    let dismiss = dismissKeyTips && !buffer.isEmpty && officeNavigation == nil
    let previousTurn = currentTurn
    abandonOfficeNavigation(dismissKeyTips)
    armed = false
    buffer = ""
    hints.update(nil)
    cancelCommands()
    setStatus("⌥")
    clearBadges()
    if dismiss, let pid = keyboardTarget()?.processIdentifier {
        let job = OfficeRequest(pid,OfficeTurn(Cancellation()),nil,seconds:0.5)
        actionQueue.async {
            guard let original = previousTurn.window else { return }
            job.turn.window = original
            job.turn.openedPopovers = previousTurn.openedPopovers
            OfficeRequest.$current.withValue(job) {
                guard acceptsOfficeWindow(job) else { return }
                closeShowPopovers(pid:pid)
            }
        }
    }
}

func resetKeyboardState() {
    optionDown = false
    heldExcelTab = false
    otherKeyUsed = false
    optionOwner = nil
    consumedShortcutKey = nil
    if armed { disarm(dismissKeyTips: false) } else { cancelCommands() }
}

func finish(_ seq: String) {
    armed = false
    buffer = ""
    hints.update(nil)
    setStatus("⌥ " + seq)
    clearBadges()
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
        if !hints.active { statusItem?.button?.title = "⌥" }
    }
}

// Windows KeyTips wait for a choice, Esc, another Option tap or a click.
// Only expire an invisible sequence if Excel failed to expose a ribbon.
let shortcutLifetime: TimeInterval = 20

func visibleHintLevel(_ prefix: String) -> Bool {
    hints.isVisible(armedAt)
}

func touchShortcut() {
    armedAt = Date()
    let started = armedAt
    currentTurn.update(buffer)
    hints.update(started, buffer)
    DispatchQueue.main.asyncAfter(deadline: .now() + shortcutLifetime) {
        onKeyboard {
            if armed && armedAt == started && !visibleHintLevel(buffer) { disarm(dismissKeyTips: false) }
        }
    }
}

// Pin the workbook on the first tap. Do not remain armed in a cell
// editor or a modal window when a worker rejects the window.
private func checkExcelTurn(_ pid: pid_t) {
    let turn = currentTurn
    turn.onRejection = { [weak turn] in
        DispatchQueue.main.async {
            onKeyboard {
                guard let active = turn, currentTurn === active, armed else { return }
                disarm(dismissKeyTips:false)
            }
        }
    }
    enqueueOffice(pid) {}
}

func presentShortcutLevel(pid: pid_t) {
    let prefix = buffer
    if menuHints[prefix] != nil {
        let started = armedAt
        DispatchQueue.main.async {
            showMenuHints(pid: pid, prefix: prefix, started: started)
        }
    } else {
        clearBadges()
        for delay in [0.0, 0.035, 0.09, 0.18, 0.35, 0.70, 1.2] {
            refreshBadges(pid: pid, currentBuffer: prefix, after: delay)
        }
    }
}

@discardableResult
func chooseMenuItem(_ key: String, pid: pid_t) -> Bool {
    guard armed, menuHints[buffer] != nil,
          keyboardTarget()?.processIdentifier == pid else { return false }
    let sequence = buffer + key
    if menuHints[sequence] != nil {
        buffer = sequence
        touchShortcut()
        setStatus("⌥ " + buffer)
        presentShortcutLevel(pid: pid)
        return true
    }
    guard let action = sequences[sequence] else { return false }
    finish(sequence)
    run(action, pid: pid)
    return true
}

func backOneLevel(pid: pid_t, backspace: Bool) {
    if buffer.isEmpty { disarm(dismissKeyTips: false); return }
    if backspace {
        buffer.removeLast()
    } else if buffer == "HOU" || buffer == "HEE" {
        buffer.removeLast()
    } else if menuHints[buffer] != nil {
        buffer = String(buffer.prefix(1))
    } else if buffer == "JI" {
        buffer = ""
    } else {
        buffer.removeLast()
    }
    touchShortcut()
    setStatus(buffer.isEmpty ? "⌥…" : "⌥ " + buffer)
    presentShortcutLevel(pid: pid)
}

let callback: CGEventTapCallBack = { _, type, event, _ in
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        resetKeyboardState()
        requestRecheck()
        return Unmanaged.passUnretained(event)
    }
    guard !ownEvent(event) else { return Unmanaged.passUnretained(event) }
    guard let front = keyboardTarget(),
          let bid = front.bundleIdentifier, targetApps.contains(bid) else {
        if optionOwner != nil || armed { resetKeyboardState() }
        return Unmanaged.passUnretained(event)
    }
    if let owner = optionOwner, owner != front.processIdentifier { resetKeyboardState() }
    if let nav = officeNavigation, nav.host.rawValue != bid { resetKeyboardState() }
    if armed && Date().timeIntervalSince(armedAt) > shortcutLifetime && !visibleHintLevel(buffer) {
        disarm(dismissKeyTips: false)
    }

    if type == .flagsChanged {
        let f = event.flags
        let onlyOption = f.contains(.maskAlternate) &&
            !f.contains(.maskCommand) && !f.contains(.maskControl) && !f.contains(.maskShift)
        if f.contains(.maskAlternate) {
            if !optionDown {
                optionOwner = front.processIdentifier
                optionDown = true
                otherKeyUsed = !onlyOption
            } else if !onlyOption {
                otherKeyUsed = true
            }
        } else if optionDown {
            optionDown = false
            heldExcelTab = false
            if !otherKeyUsed {
                if armed {
                    disarm(dismissKeyTips: officeNavigation != nil || (!buffer.isEmpty && menuHints[buffer] == nil && ribbonLevel(buffer) == nil))
                    return Unmanaged.passUnretained(event)
                }
                let pid = front.processIdentifier
                currentTurn = OfficeTurn(commandBatch)
                armed = true
                buffer = ""
                touchShortcut()
                setStatus("⌥…")
                if let host = OfficeHost(rawValue: bid) { beginOfficeNavigation(host, pid) }
                else { checkExcelTurn(pid); presentShortcutLevel(pid: pid) }
            }
        }
        return Unmanaged.passUnretained(event)
    }

    if type == .keyDown {
        // Only the original Option press that started an Excel tab can
        // continue a shortcut. A fresh Option+A in Clear must not clear cells.
        let newOptionChord = armed && !heldExcelTab && (optionDown || event.flags.contains(.maskAlternate))
        if event.flags.contains(.maskCommand) || event.flags.contains(.maskControl) || newOptionChord {
            otherKeyUsed = true
            if armed { disarm(dismissKeyTips: false) } else if optionOwner != nil { cancelCommands() }
            return Unmanaged.passUnretained(event)
        }
        let keycode = event.getIntegerValueField(.keyboardEventKeycode)
        let repeated = event.getIntegerValueField(.keyboardEventAutorepeat) != 0
        if repeated && (armed || consumedShortcutKey == keycode) { return nil }
        consumedShortcutKey = nil
        if bid != "com.microsoft.Excel" {
            return officeKey(keycode, front.processIdentifier) ? nil : Unmanaged.passUnretained(event)
        }
        if optionDown {
            // Preserve Option-N and Option-U (dead keys). Tap and release Option to use Insert or Automate.
            if [4,38,35,46,0,15,13].contains(keycode) && !armed && !otherKeyUsed {
                let tabLetter: String
                switch keycode {
                case 4:  tabLetter = "H"
                case 45: tabLetter = "N"
                case 38: tabLetter = "J"
                case 35: tabLetter = "P"
                case 46: tabLetter = "M"
                case 0:  tabLetter = "A"
                case 15: tabLetter = "R"
                case 13: tabLetter = "W"
                default: tabLetter = "U"
                }
                otherKeyUsed = true
                heldExcelTab = true
                consumedShortcutKey = keycode
                currentTurn = OfficeTurn(commandBatch)
                armed = true
                buffer = tabLetter
                let pid = front.processIdentifier
                checkExcelTurn(pid)
                touchShortcut()
                setStatus("⌥ " + tabLetter)
                clearBadges()

                if keycode != 38 {
                    let tabName: String
                    switch keycode {
                    case 4:  tabName = "Home"
                    case 45: tabName = "Insert"
                    case 35: tabName = "Page Layout"
                    case 46: tabName = "Formulas"
                    case 0:  tabName = "Data"
                    case 15: tabName = "Review"
                    case 13: tabName = "View"
                    default: tabName = "Automate"
                    }
                    // Select tab cleanly via Accessibility without posting synthetic keystrokes that can type into a cell
                    enqueueOffice(pid, prefix: tabLetter) {
                        selectRibbonTab(pid: pid, name: tabName)
                    }
                    presentShortcutLevel(pid: pid)
                }
                return nil
            }
            if !armed {
                otherKeyUsed = true
                cancelCommands()
                return Unmanaged.passUnretained(event)
            }
        }

        // Esc steps out of the open list. Backspace removes one letter.
        // Ordinary Escape belongs to Excel and its add-ins. A WebKit task
        // pane can have keyboard focus even when Excel reports a grid cell.
        // Do not consume the key or redirect focus when our tips are idle.
        if keycode == 53 && !armed && bid == "com.microsoft.Excel" {
            if optionOwner != nil { resetKeyboardState() }
            return Unmanaged.passUnretained(event)
        }
        // Return, navigation and ordinary typing must never wait for Excel.
        // No AX queries even when a ribbon sequence has just completed.
        guard armed else {
            if optionOwner != nil { resetKeyboardState() }
            return Unmanaged.passUnretained(event)
        }
        if (123...126).contains(keycode) || [48, 115, 116, 119, 121].contains(keycode) {
            disarm(dismissKeyTips: false)
            return Unmanaged.passUnretained(event)
        }
        if armed && (keycode == 53 || keycode == 51) &&
            (buffer.isEmpty || buffer == "J" || ribbonLevel(buffer) != nil || menuHints[buffer] != nil) {
            consumedShortcutKey = keycode
            backOneLevel(pid: front.processIdentifier, backspace: keycode == 51)
            return nil
        }
        if keycode == 53 || keycode == 51 {
            disarm(dismissKeyTips: false)
            if keycode == 51 { consumedShortcutKey = keycode }
            return keycode == 53 ? Unmanaged.passUnretained(event) : nil
        }

        let keycodeMap: [Int64: String] = [
            0: "A", 1: "S", 2: "D", 3: "F", 4: "H", 5: "G", 6: "Z", 7: "X", 8: "C", 9: "V",
            11: "B", 12: "Q", 13: "W", 14: "E", 15: "R", 16: "Y", 17: "T", 18: "1", 19: "2",
            20: "3", 21: "4", 22: "6", 23: "5", 25: "9", 26: "7", 28: "8", 29: "0", 31: "O",
            32: "U", 34: "I", 35: "P", 37: "L", 38: "J", 40: "K", 45: "N", 46: "M"
        ]
        var ch: String
        if let mapped = keycodeMap[keycode] {
            ch = mapped
        } else {
            var chars = [UniChar](repeating: 0, count: 4)
            var len = 0
            event.keyboardGetUnicodeString(maxStringLength: 4, actualStringLength: &len, unicodeString: &chars)
            guard len <= chars.count else { return nil }
            ch = String(utf16CodeUnits: chars, count: len).uppercased()
        }

        guard ch.count == 1, ch.first!.isLetter || ch.first!.isNumber else {
            if keycode == 36 || keycode == 76 { // Return or Enter key
                consumedShortcutKey = keycode
                // A binding that is also a prefix can be accepted explicitly.
                if let action = sequences[buffer] {
                    finish(buffer)
                    run(action, pid: front.processIdentifier)
                    return nil
                }
                if buffer == "HW" {
                    finish("HW")
                    run(.pressAX("Wrap Text"), pid: front.processIdentifier)
                    return nil
                } else if buffer == "HU" {
                    finish("HU")
                    run(.pressAX("Sum"), pid: front.processIdentifier)
                    return nil
                } else if buffer == "HM" {
                    finish("HM")
                    run(.pressAX("Merge & Center"), pid: front.processIdentifier)
                    return nil
                } else if buffer == "HB" {
                    finish("HB")
                    run(.pressAX("Bottom Border"), pid: front.processIdentifier)
                    return nil
                } else if buffer == "JIE" {
                    finish("JIE")
                    run(.pressAX("Eraser > Stroke Eraser"), pid: front.processIdentifier)
                    return nil
                } else if buffer == "JIA" {
                    finish("JIA")
                    run(.pressAX("Add > Pen"), pid: front.processIdentifier)
                    return nil
                } else if buffer == "PTH" {
                    finish("PTH")
                    run(.pressAX("Themes > Office"), pid: front.processIdentifier)
                    return nil
                } else if buffer == "PM" {
                    finish("PM")
                    run(.pressAX("Margins > Normal"), pid: front.processIdentifier)
                    return nil
                } else if buffer == "PO" {
                    finish("PO")
                    run(.pressAX("PageOrientation > Portrait"), pid: front.processIdentifier)
                    return nil
                } else if buffer == "PR" {
                    finish("PR")
                    run(.pressAX("Print Area > Set Print Area"), pid: front.processIdentifier)
                    return nil
                } else if buffer == "PB" {
                    finish("PB")
                    run(.pressAX("Breaks > Insert Page Break"), pid: front.processIdentifier)
                    return nil
                } else if buffer == "MU" {
                    finish("MU")
                    run(.pressAX("FormulasAutoSum > Sum"), pid: front.processIdentifier)
                    return nil
                } else if buffer == "MM" {
                    finish("MM")
                    run(.pressAX("Define Name > Define Name..."), pid: front.processIdentifier)
                    return nil
                } else if buffer == "MA" {
                    finish("MA")
                    run(.pressAX("Remove Arrows > Remove Arrows"), pid: front.processIdentifier)
                    return nil
                } else if buffer == "MK" {
                    finish("MK")
                    run(.pressAX("Error Checking > Error Checking..."), pid: front.processIdentifier)
                    return nil
                } else if buffer == "MX" {
                    finish("MX")
                    run(.pressAX("Calculation Options > Automatic"), pid: front.processIdentifier)
                    return nil
                } else if buffer == "APN" {
                    finish("APN")
                    run(.pressAX("Get Data (Power Query) > Get Data (Power Query)..."), pid: front.processIdentifier)
                    return nil
                } else if buffer == "AF1" {
                    finish("AF1")
                    run(.pressAX("DataFromPicture > Picture From File..."), pid: front.processIdentifier)
                    return nil
                } else if buffer == "AR" {
                    finish("AR")
                    run(.pressAX("Refresh All > Refresh All"), pid: front.processIdentifier)
                    return nil
                } else if buffer == "AV1" {
                    finish("AV1")
                    run(.pressAX("Data Validation > Data Validation..."), pid: front.processIdentifier)
                    return nil
                } else if buffer == "AW" {
                    finish("AW")
                    run(.pressAX("What-If Analysis > Scenario Manager..."), pid: front.processIdentifier)
                    return nil
                } else if buffer == "AG" {
                    finish("AG")
                    run(.pressAX("Group > Group..."), pid: front.processIdentifier)
                    return nil
                } else if buffer == "AU" {
                    finish("AU")
                    run(.pressAX("Ungroup > Ungroup..."), pid: front.processIdentifier)
                    return nil
                } else if buffer == "RA" {
                    finish("RA")
                    run(.pressAX("Check Accessibility > Check Accessibility"), pid: front.processIdentifier)
                    return nil
                } else if buffer == "RT" {
                    finish("RT")
                    run(.pressAX("ReviewNotes > New Note"), pid: front.processIdentifier)
                    return nil
                } else if buffer == "RR" {
                    finish("RR")
                    run(.pressAX("Restrict Permission > No Restrictions"), pid: front.processIdentifier)
                    return nil
                } else if buffer == "RH2" {
                    finish("RH2")
                    run(.pressAX("Hide Ink > Hide Ink"), pid: front.processIdentifier)
                    return nil
                } else if buffer == "WZSE1" {
                    finish("WZSE1")
                    run(.pressAX("Focus Cell > Focus Cell"), pid: front.processIdentifier)
                    return nil
                } else if buffer == "WF" {
                    finish("WF")
                    run(.pressAX("Freeze Panes > Freeze Panes"), pid: front.processIdentifier)
                    return nil
                } else if buffer == "WW" {
                    finish("WW")
                    switchExcelWindowByKey(pid: front.processIdentifier, key: "1")
                    return nil
                } else if buffer == "WZM" {
                    finish("WZM")
                    run(.pressAX("MacrosPopover > View Macros"), pid: front.processIdentifier)
                    return nil
                } else if buffer == "UN" {
                    finish("UN")
                    run(.pressAX("New Script > Create in Code Editor"), pid: front.processIdentifier)
                    return nil
                } else if buffer == "UV" {
                    finish("UV")
                    run(.pressAX("View Scripts > Recent Scripts"), pid: front.processIdentifier)
                    return nil
                }
                // Return cannot commit or move the selection while a list is waiting for a choice.
                return nil
            }
            if keycode == 49 || ch.unicodeScalars.contains(where: {
                !CharacterSet.controlCharacters.contains($0) && !(0xF700...0xF8FF).contains($0.value)
            }) { return nil }
            disarm(dismissKeyTips: false)
            return Unmanaged.passUnretained(event)
        }

        consumedShortcutKey = keycode
        if menuHints[buffer] != nil {
            // A typo in a menu must not replace the selected cell.
            _ = chooseMenuItem(ch, pid: front.processIdentifier)
            return nil
        }
        if !buffer.hasPrefix("WW") && buffer + ch != "WW" && !shortcutPrefixes.contains(buffer + ch) {
            return nil
        }
        buffer += ch
        touchShortcut()
        setStatus("⌥ " + buffer)

        let buf = buffer
        let pid = front.processIdentifier

        if buf.count == 1 {
            clearBadges()
            if let name = tabNames[buf] {
                enqueueOffice(pid, prefix: buf) { selectRibbonTab(pid: pid, name: name) }
            }
            presentShortcutLevel(pid: pid)
            return nil
        }

        // Prefixes that show a list never open Excel's native menu while
        // the user is still choosing. Avoid passing the last letter to Excel.
        if menuHints[buf] != nil || (buf != "JI" && ribbonLevel(buf) != nil) {
            presentShortcutLevel(pid: pid)
            return nil
        }

        // Invalidate the previous level now. A late action must not hide newer labels.
        clearBadges()
        // Directly trigger menu/submenu opening via Accessibility on serialized actionQueue so event tap never stalls
        enqueueOffice(pid, prefix: buf) {
            if buf == "HL" {
                openRibbonMenu(pid: pid, name: "Conditional Formatting")
            } else if buf == "HLH" {
                _ = pressAXNamedItem(pid: pid, name: "Highlight Cells Rules")
            } else if buf == "HLT" {
                _ = pressAXNamedItem(pid: pid, name: "Top/Bottom Rules")
            } else if buf == "HLC" {
                _ = pressAXNamedItem(pid: pid, name: "Clear Rules")

            } else if buf == "HB" {
                openRibbonMenu(pid: pid, name: "Borders")
            } else if buf == "HH" {
                openRibbonMenu(pid: pid, name: "Shading")
            } else if buf == "HM" {
                openRibbonMenu(pid: pid, name: "Merge & Center")
            } else if buf == "HFQ" {
                openRibbonMenu(pid: pid, name: "Orientation")
            } else if buf == "HT" {
                openRibbonMenu(pid: pid, name: "Format as Table")
            } else if buf == "HJ" {
                openRibbonMenu(pid: pid, name: "Cell Styles")
            } else if buf == "HW" {
                openRibbonMenu(pid: pid, name: "Wrap Text")
            } else if buf == "HFC" {
                openRibbonMenu(pid: pid, name: "Font Color")
            } else if buf == "H3" {
                openRibbonMenu(pid: pid, name: "Underline")
            } else if buf == "NFR" {
                openRibbonMenu(pid: pid, name: "Forms", tab: "Insert")
            } else if buf == "NF1" {
                openRibbonMenu(pid: pid, name: "From Picture", tab: "Insert")
            } else if buf == "NP1" {
                openRibbonMenu(pid: pid, name: "Pictures", tab: "Insert")
            } else if buf == "NP1C" || buf == "NP1I" {
                openRibbonMenu(pid: pid, name: "Pictures", tab: "Insert")
                for _ in 0..<10 {
                    if pressAXNamedItem(pid: pid, name: "Pictures > Place in Cell") { break }
                    usleep(25_000)
                }
            } else if buf == "NP1O" || buf == "NP1V" {
                openRibbonMenu(pid: pid, name: "Pictures", tab: "Insert")
                for _ in 0..<10 {
                    if pressAXNamedItem(pid: pid, name: "Pictures > Place over Cells") { break }
                    usleep(25_000)
                }
            } else if buf == "NS3" {
                openRibbonMenu(pid: pid, name: "3D Models", tab: "Insert")
            } else if buf == "NM" {
                openRibbonMenu(pid: pid, name: "SmartArt", tab: "Insert")
            } else if buf == "NY5" {
                openRibbonMenu(pid: pid, name: "Sparklines", tab: "Insert")
            } else if buf == "JI" {
                selectRibbonTab(pid: pid, name: "Draw")
            } else if buf == "JIE" {
                openRibbonMenu(pid: pid, name: "Eraser", tab: "Draw")
            } else if buf == "JIA" {
                openRibbonMenu(pid: pid, name: "Add", tab: "Draw")
            } else if buf == "PTH" {
                openRibbonMenu(pid: pid, name: "Themes", tab: "Page Layout")
            } else if buf == "MU" {
                openRibbonMenu(pid: pid, name: "FormulasAutoSum", tab: "Formulas")
            } else if buf == "MR" {
                openRibbonMenu(pid: pid, name: "Recently Used", tab: "Formulas")
            } else if buf == "MI" {
                openRibbonMenu(pid: pid, name: "Financial", tab: "Formulas")
            } else if buf == "ML" {
                openRibbonMenu(pid: pid, name: "Logical", tab: "Formulas")
            } else if buf == "MT" {
                openRibbonMenu(pid: pid, name: "Text", tab: "Formulas")
            } else if buf == "ME" {
                openRibbonMenu(pid: pid, name: "Date & Time", tab: "Formulas")
            } else if buf == "MO" {
                openRibbonMenu(pid: pid, name: "Lookup & Reference", tab: "Formulas")
            } else if buf == "MG" {
                openRibbonMenu(pid: pid, name: "Math & Trig", tab: "Formulas")
            } else if buf == "MQ" {
                openRibbonMenu(pid: pid, name: "More Functions", tab: "Formulas")
            } else if buf == "MQS" {
                openRibbonMenu(pid: pid, name: "More Functions", tab: "Formulas")
                for _ in 0..<10 {
                    if pressAXNamedItem(pid: pid, name: "More Functions > Statistical") { break }
                    usleep(25_000)
                }
            } else if buf == "MQE" {
                openRibbonMenu(pid: pid, name: "More Functions", tab: "Formulas")
                for _ in 0..<10 {
                    if pressAXNamedItem(pid: pid, name: "More Functions > Engineering") { break }
                    usleep(25_000)
                }
            } else if buf == "MQC" {
                openRibbonMenu(pid: pid, name: "More Functions", tab: "Formulas")
                for _ in 0..<10 {
                    if pressAXNamedItem(pid: pid, name: "More Functions > Cube") { break }
                    usleep(25_000)
                }
            } else if buf == "MQI" {
                openRibbonMenu(pid: pid, name: "More Functions", tab: "Formulas")
                for _ in 0..<10 {
                    if pressAXNamedItem(pid: pid, name: "More Functions > Information") { break }
                    usleep(25_000)
                }
            } else if buf == "MQM" || buf == "MQO" {
                openRibbonMenu(pid: pid, name: "More Functions", tab: "Formulas")
                for _ in 0..<10 {
                    if pressAXNamedItem(pid: pid, name: "More Functions > Compatibility") { break }
                    usleep(25_000)
                }
            } else if buf == "MQW" {
                openRibbonMenu(pid: pid, name: "More Functions", tab: "Formulas")
                for _ in 0..<10 {
                    if pressAXNamedItem(pid: pid, name: "More Functions > Web") { break }
                    usleep(25_000)
                }
            } else if buf == "MM" {
                openRibbonMenu(pid: pid, name: "Define Name", tab: "Formulas")
            } else if buf == "MA" {
                openRibbonMenu(pid: pid, name: "Remove Arrows", tab: "Formulas")
            } else if buf == "MK" {
                openRibbonMenu(pid: pid, name: "Error Checking", tab: "Formulas")
            } else if buf == "MX" {
                openRibbonMenu(pid: pid, name: "Calculation Options", tab: "Formulas")
            } else if buf == "MXC" || buf == "MXV" {
                openRibbonMenu(pid: pid, name: "Calculation Options", tab: "Formulas")
                for _ in 0..<10 {
                    if pressAXNamedItem(pid: pid, name: "Calculation Options > Compatibility Version") { break }
                    usleep(25_000)
                }
            } else if buf == "APN" {
                openRibbonMenu(pid: pid, name: "Get Data (Power Query)", tab: "Data")
            } else if buf == "AF1" {
                openRibbonMenu(pid: pid, name: "DataFromPicture", tab: "Data")
            } else if buf == "AR" {
                openRibbonMenu(pid: pid, name: "Refresh All", tab: "Data")
            } else if buf == "AV1" {
                openRibbonMenu(pid: pid, name: "Data Validation", tab: "Data")
            } else if buf == "AW" {
                openRibbonMenu(pid: pid, name: "What-If Analysis", tab: "Data")
            } else if buf == "AG" {
                openRibbonMenu(pid: pid, name: "Group", tab: "Data")
            } else if buf == "AU" {
                openRibbonMenu(pid: pid, name: "Ungroup", tab: "Data")
            } else if buf == "RA" {
                openRibbonMenu(pid: pid, name: "Check Accessibility", tab: "Review")
            } else if buf == "RT" {
                openRibbonMenu(pid: pid, name: "ReviewNotes", tab: "Review")
            } else if buf == "RR" {
                openRibbonMenu(pid: pid, name: "Restrict Permission", tab: "Review")
            } else if buf == "RH2" {
                openRibbonMenu(pid: pid, name: "Hide Ink", tab: "Review")
            } else if buf == "WZS" {
                openShowPopover(pid: pid)
            } else if buf == "WZSE1" {
                openFocusCellMenu(pid: pid)
            } else if buf == "WZM" {
                openMacrosPopover(pid: pid)
            } else if buf == "WF" {
                openRibbonMenu(pid: pid, name: "Freeze Panes", tab: "View")
            } else if buf == "WW" {
                openRibbonMenu(pid: pid, name: "Switch Windows", tab: "View")
            } else if buf == "UN" {
                openRibbonMenu(pid: pid, name: "New Script", tab: "Automate")
            } else if buf == "UV" {
                openRibbonMenu(pid: pid, name: "View Scripts", tab: "Automate")
            }
        }

        for d in [0.0, 0.04, 0.12, 0.25, 0.45, 0.8, 1.2] {
            refreshBadges(pid: pid, currentBuffer: buf, after: d)
        }

        // Dynamic Switch Windows (Alt + W + W -> 1..N based on exact open Excel windows)
        if buffer == "WW" {
            return nil
        } else if buffer.hasPrefix("WW") {
            let subKey = String(buf.dropFirst(2))
            let started = armedAt
            enqueueOffice(pid, prefix: buf) {
                let choices = validSwitchWindowsKeys(pid: pid).map { $0.uppercased() }
                let exact = choices.filter { $0 == subKey }.count == 1
                let more = choices.contains { $0.count > subKey.count && $0.hasPrefix(subKey) }
                DispatchQueue.main.async {
                    onKeyboard {
                        guard armed, armedAt == started, buffer == buf,
                              keyboardTarget()?.processIdentifier == pid else { return }
                        if exact && !more {
                            finish(buf)
                            switchExcelWindowByKey(pid: pid, key: subKey)
                        } else if !more {
                            buffer = "WW"
                            touchShortcut()
                            setStatus("⌥ WW")
                            presentShortcutLevel(pid: pid)
                        }
                    }
                }
            }
            return nil
        }

        if let action = sequences[buffer] {
            let extendable = longerPrefixes.contains(buffer)
            if !extendable {
                finish(buffer)
                run(action, pid: pid)
                return nil
            }
            return nil // Swallow intermediate completed key if extendable
        } else if shortcutPrefixes.contains(buffer) {
            // Buffer is a valid prefix of an existing sequence (e.g. "HL", "HLH", "HO", "HI", "HD", etc.)
            // Swallow key event so Excel never receives raw keystrokes or emits alert beeps
            return nil
        } else {
            disarm(dismissKeyTips: false)
            return Unmanaged.passUnretained(event)
        }
    }
    return Unmanaged.passUnretained(event)
}

// MARK: - Main & Menu Bar AppDelegate

var statusHeaderItem: NSMenuItem!
var permissionTimer: Timer?
var globalMouseMonitor: Any?

private struct OfficeTarget: Equatable {
    let processIdentifier: pid_t
    let bundleIdentifier: String?
}

private let altKeysEventTag: Int64 = 0x414C544B455953
private func ownEvent(_ event: CGEvent) -> Bool {
    event.getIntegerValueField(.eventSourceUserData) == altKeysEventTag
}

// Only the dedicated input loop owns the tap, keyboard state and target.
// UI code posts changes to this loop without waiting for a response.
private var monitoredTarget: OfficeTarget?
private func keyboardTarget() -> OfficeTarget? { monitoredTarget }
private var inputLoop: CFRunLoop?  // accessed only on the main thread

private func onKeyboard(_ work: @escaping () -> Void) {
    precondition(Thread.isMainThread)
    guard let loop = inputLoop else { return }
    CFRunLoopPerformBlock(loop, CFRunLoopMode.defaultMode.rawValue, work)
    CFRunLoopWakeUp(loop)
}

private func startInputLoop(_ ready: @escaping () -> Void) {
    let thread = Thread {
        let loop = CFRunLoopGetCurrent()!
        let keepAlive = CFRunLoopTimerCreateWithHandler(nil, CFAbsoluteTimeGetCurrent() + 3600,
                                                       3600, 0, 0) { _ in }
        CFRunLoopAddTimer(loop, keepAlive, .commonModes)
        DispatchQueue.main.async {
            inputLoop = loop
            ready()
        }
        // Drain autoreleased objects regularly, including when only shortcuts arrive.
        while !Thread.current.isCancelled {
            autoreleasepool { _ = CFRunLoopRunInMode(.defaultMode, 8, true) }
        }
    }
    thread.name = "AltKeysLite input"
    thread.qualityOfService = .userInteractive
    thread.start()
}

private func updateHeader(_ message: String) {
    DispatchQueue.main.async {
        statusHeaderItem?.title = "AltKeysLite — " + message
    }
}

private func releaseKeyboard() {
    if let old = tap {
        CGEvent.tapEnable(tap: old, enable: false)
        CFMachPortInvalidate(old)
        tap = nil
    }
    monitoredTarget = nil
    resetKeyboardState()
}

// Invalidate stale keys immediately, even when Outlook is slow to reply.
// A periodic recheck of a stable compose editor must not interrupt typing.
private func prepareForComposeCheck(_ next: OfficeTarget, windowChanged: Bool) {
    if let previous = monitoredTarget, previous != next || windowChanged {
        releaseKeyboard()
        updateHeader("Checking Outlook compose window…")
    }
}

private func reconcileKeyboard(_ target: OfficeTarget?, trusted: Bool, competing: Bool) {
    if let existing = tap, trusted && !competing && target != nil && monitoredTarget == target,
       CFMachPortIsValid(existing) && CGEvent.tapIsEnabled(tap: existing) {
        return
    }
    if tap != nil || monitoredTarget != nil { releaseKeyboard() }
    guard !competing else { updateHeader("Paused while RibbonKeys is open"); return }
    guard trusted else { updateHeader("Enable in Accessibility Settings…"); return }
    guard let front = target else { updateHeader("Ready for an Office window"); return }
    let mask = CGEventMask((1 << CGEventType.keyDown.rawValue) | (1 << CGEventType.flagsChanged.rawValue))
    // No session-wide or HID tap. Never subscribe to another process's input.
    guard let created = CGEvent.tapCreateForPid(pid: front.processIdentifier, place: .headInsertEventTap,
                                                options: .defaultTap, eventsOfInterest: mask,
                                                callback: callback, userInfo: nil) else {
        updateHeader("Keyboard unavailable, retrying…")
        return
    }
    guard let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, created, 0) else {
        CFMachPortInvalidate(created)
        updateHeader("Keyboard unavailable, retrying…")
        return
    }
    CFRunLoopAddSource(CFRunLoopGetCurrent(), source, .commonModes)
    CGEvent.tapEnable(tap: created, enable: true)
    guard CFMachPortIsValid(created), CGEvent.tapIsEnabled(tap: created) else {
        CFMachPortInvalidate(created)
        updateHeader("Keyboard unavailable, retrying…")
        return
    }
    monitoredTarget = front
    tap = created
    let label = front.bundleIdentifier.flatMap(OfficeHost.init(rawValue:))?.name ?? "Excel"
    updateHeader("Active ✓ (" + label + (label == "Outlook" ? " compose" : "") + ")")
}

private func requestRecheck() {
    DispatchQueue.main.async { (NSApp.delegate as? AppDelegate)?.refreshKeyboard() }
}

class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var suspended = false
    private var eligibility = 0
    private var prepared = Set<OfficeHost>()

    private let shortcutMenu = NSMenu()
    private var menuTracking = false

    func menuWillOpen(_ menu: NSMenu) {
        menuTracking = true
        refreshKeyboard()
    }

    func menuDidClose(_ menu: NSMenu) {
        menuTracking = false
        // Let AppKit finish dispatching Quit or Settings before hiding.
        DispatchQueue.main.async { [weak self] in self?.refreshKeyboard() }
    }

    private func syncStatusItem(frontID: String?) {
        precondition(Thread.isMainThread)
        // Show registration errors as well as active shortcuts. An Outlook
        // inbox may show status, but its keys still require compose evidence.
        let supported = frontID.map { targetApps.contains($0) } ?? false
        guard !suspended, supported || menuTracking else {
            if statusItem?.isVisible == true { statusItem?.isVisible = false }
            return
        }
        if statusItem == nil {
            statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        } else if statusItem.isVisible {
            return
        }
        statusItem.isVisible = true
        statusItem.menu = shortcutMenu
        statusItem.button?.title = "⌥"
        statusItem.button?.toolTip = "AltKeysLite — Office ribbon shortcuts"
    }

    @objc func refreshKeyboard() {
        guard inputLoop != nil else { return }
        let workspace = NSWorkspace.shared
        let trusted = AXIsProcessTrusted()
        let competing = !NSRunningApplication.runningApplications(withBundleIdentifier: "com.github.noahsilv.RibbonKeys").isEmpty
        let front = workspace.frontmostApplication
        var target: OfficeTarget?
        if !suspended, let app = front, !app.isHidden, !app.isTerminated, let id = app.bundleIdentifier, targetApps.contains(id) {
            target = OfficeTarget(processIdentifier: app.processIdentifier, bundleIdentifier: id)
        }
        syncStatusItem(frontID:target?.bundleIdentifier)
        if let id = target?.bundleIdentifier, let host = OfficeHost(rawValue:id), prepared.insert(host).inserted {
            actionQueue.async { _ = OfficeResources.index(for:host) }
        }
        eligibility += 1
        let revision = eligibility
        if let front = target, front.bundleIdentifier == OfficeHost.outlook.rawValue, trusted, !competing {
            onKeyboard { prepareForComposeCheck(front, windowChanged: false) }
            watchOutlook(front)
            // Compose windows and the inbox share a PID. Check the active
            // window before attaching and again before dispatching a command.
            let request = OfficeRequest(front.processIdentifier,OfficeTurn(Cancellation()),nil,seconds:1.0)
            actionQueue.async { [weak self] in
                let composing = OfficeRequest.$current.withValue(request) {
                    acceptsOfficeWindow(request) && OfficeDriver(host:.outlook,pid:request.pid).isComposeWindow() && request.valid
                }
                DispatchQueue.main.async { [weak self] in
                    guard let self = self, self.eligibility == revision,
                          NSWorkspace.shared.frontmostApplication?.processIdentifier == front.processIdentifier else { return }
                    self.applyTarget(composing ? front : nil, trusted:trusted, competing:competing, waitingForCompose:!composing)
                }
            }
            return
        }
        watchOutlook(nil)
        applyTarget(target, trusted:trusted, competing:competing)
    }

    // A compose editor and the inbox can share a PID. Observe only the
    // foreground Outlook process and only its focused-window notification.
    // Registration runs on the Office worker. If unsupported, the periodic
    // check and per-command window validation still apply.
    private var observedOutlook: OfficeTarget?
    private var focusObserver: AXObserver?
    private var watchGeneration = 0

    private func watchOutlook(_ target: OfficeTarget?) {
        guard observedOutlook != target else { return }
        watchGeneration += 1
        let token = watchGeneration
        observedOutlook = target
        if let old = focusObserver {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(old), .commonModes)
            focusObserver = nil
        }
        guard let target = target else { return }
        actionQueue.async { [weak self] in
            let pid = target.processIdentifier
            guard NSWorkspace.shared.frontmostApplication?.processIdentifier == pid,
                  AXIsProcessTrusted() else { return }
            var candidate: AXObserver?
            let result = AXObserverCreate(pid, { observer, _, _, _ in
                (NSApp.delegate as? AppDelegate)?.composeWindowChanged(observer)
            }, &candidate)
            guard result == .success, let observer = candidate,
                  AXObserverAddNotification(observer, AXUIElementCreateApplication(pid),
                                            kAXFocusedWindowChangedNotification as CFString, nil) == .success
            else { return }
            DispatchQueue.main.async { [weak self] in
                guard let self = self, self.watchGeneration == token,
                      self.observedOutlook == target else { return }
                self.focusObserver = observer
                CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
            }
        }
    }

    private func composeWindowChanged(_ observer: AXObserver) {
        guard let current = focusObserver, current === observer, let target = observedOutlook else { return }
        onKeyboard { prepareForComposeCheck(target, windowChanged: true) }
        refreshKeyboard()
    }

    private func applyTarget(_ target: OfficeTarget?, trusted: Bool, competing: Bool, waitingForCompose: Bool = false) {
        if target != nil && trusted && !competing && globalMouseMonitor == nil {
            globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { _ in
                onKeyboard { resetKeyboardState() }
            }
        } else if (target == nil || !trusted || competing), let old = globalMouseMonitor {
            NSEvent.removeMonitor(old)
            globalMouseMonitor = nil
        }
        let next = target
        onKeyboard {
            reconcileKeyboard(next, trusted: trusted, competing: competing)
            if waitingForCompose { updateHeader("Outlook · waiting for a compose window") }
        }
    }

    @objc private func workspaceChanged(_ note: Notification) {
        if note.name == NSWorkspace.willSleepNotification || note.name == NSWorkspace.sessionDidResignActiveNotification {
            suspended = true
        } else if note.name == NSWorkspace.didWakeNotification || note.name == NSWorkspace.sessionDidBecomeActiveNotification {
            suspended = false
        }
        refreshKeyboard()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let workspace = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didActivateApplicationNotification, NSWorkspace.didTerminateApplicationNotification,
                     NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didHideApplicationNotification,
                     NSWorkspace.didUnhideApplicationNotification, NSWorkspace.activeSpaceDidChangeNotification,
                     NSWorkspace.willSleepNotification,
                     NSWorkspace.didWakeNotification, NSWorkspace.sessionDidBecomeActiveNotification,
                     NSWorkspace.sessionDidResignActiveNotification] {
            workspace.addObserver(self, selector: #selector(workspaceChanged(_:)), name: name, object: nil)
        }
        // Build the menu now, and create its icon only on the first Office activation.
        let menu = shortcutMenu
        statusHeaderItem = NSMenuItem(title: "AltKeysLite — Starting…", action: nil, keyEquivalent: "")
        statusHeaderItem.isEnabled = false
        menu.addItem(statusHeaderItem)
        menu.addItem(NSMenuItem.separator())

        let axItem = NSMenuItem(title: "Open Accessibility Settings…", action: #selector(openAccessibilitySettings), keyEquivalent: "")
        axItem.target = self
        menu.addItem(axItem)

        let imItem = NSMenuItem(title: "Open Input Monitoring Settings…", action: #selector(openInputMonitoringSettings), keyEquivalent: "")
        imItem.target = self
        menu.addItem(imItem)

        menu.addItem(NSMenuItem.separator())
        let quitItem = NSMenuItem(title: "Quit AltKeysLite", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
        menu.delegate = self
        _ = (shortcutPrefixes, longerPrefixes)

        ShortcutSymbols.prepare(appearance: NSApp.effectiveAppearance)

        // No unsolicited privacy prompts. Registration is retried without
        // restarting Office after permission changes, a wake or an Excel relaunch.
        startInputLoop { [weak self] in
            self?.refreshKeyboard()
            let timer = Timer(timeInterval: 3, repeats: true) { [weak self] _ in self?.refreshKeyboard() }
            timer.tolerance = 0.3
            RunLoop.main.add(timer, forMode: .common)
            permissionTimer = timer
        }
    }

    @objc func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc func openInputMonitoringSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc func quitApp() {
        NSApplication.shared.terminate(nil)
    }
}

@main
struct AltKeysApplication {
    static let appDelegate = AppDelegate()
    static func main() {
        setbuf(stdout, nil)
        // A single slow AX reply ends the current request on its worker. No AX
        // waits, cross-process focus queries or window operations run in the tap.
        AXUIElementSetMessagingTimeout(AXUIElementCreateSystemWide(), 0.25)

        // Cooperate with an existing copy, even if started by another launcher.
        let myPid = ProcessInfo.processInfo.processIdentifier
        if NSRunningApplication.runningApplications(withBundleIdentifier: "com.altkeyslite.excel")
            .contains(where: { $0.processIdentifier != myPid && !$0.isTerminated }) {
            exit(0)
        }

        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        app.delegate = appDelegate
        app.run()
    }
}
