// Host-aware navigation. Only values cross from the Office worker to the input loop.
// No AX, AppKit, resource loading or synchronous dispatch is allowed in OfficeFlow.
import Foundation

enum OfficeHost: String, CaseIterable {
    case word = "com.microsoft.Word"
    case slides = "com.microsoft.Powerpoint"
    case notes = "com.microsoft.onenote.mac"
    case outlook = "com.microsoft.Outlook"

    var name: String {
        switch self {
        case .word: return "Word"
        case .slides: return "PowerPoint"
        case .notes: return "OneNote"
        case .outlook: return "Outlook"
        }
    }
}

struct OfficeItem {
    let title: String
    var key = ""
    var enabled = true
    var expandable = false
    var rect: CGRect?
    var image = ""
    var preferred = ""
    var checked = false
    var caption: String {
        // Descriptions such as Narrow and the four margin measurements
        // occupy multiple lines. Keep the full identity for dispatch.
        title.split(whereSeparator: { $0.isNewline }).first.map(String.init)?.trimmingCharacters(in:.whitespaces) ?? title
    }
}

enum OfficeLayer: Equatable {
    case tabs
    case buttons(String)
    case menu(String)
}

struct OfficePage {
    var layer: OfficeLayer
    var rows: [OfficeItem]
    var anchor: CGRect?
    var depth: Int
}

enum OfficeStep: Equatable {
    case start
    case choose(Int)
    case back
    case cancel
}

enum OfficeReply {
    case page(OfficePage)
    case completed
    case unavailable
}

// Keep priority command keys stable as the window narrows. The remaining
// labels come from the active ribbon and may vary with versions or templates.
enum OfficeKeys {
    static let tabs = [
        "home":"H", "insert":"N", "draw":"JI", "design":"G", "layout":"P",
        "references":"S", "mailings":"M", "review":"R", "view":"W",
        "transitions":"K", "animations":"A", "slide show":"S", "record":"P",
        "recording":"P", "history":"S", "help":"Y", "developer":"L",
        "shape format":"JD", "picture format":"JP", "graphics format":"JG",
        "table design":"JT", "table layout":"JL", "chart design":"JC",
        "chart format":"JA", "smartart design":"JS", "smartart format":"JO",
        "message":"H", "format text":"O", "options":"P", "send / receive":"S",
        "folder":"O", "class notebook":"JZ"
    ]
    static let home = [
        "paste":"V", "cut":"X", "copy":"C", "format":"FP", "format painter":"FP",
        "font":"FF", "font size":"FS", "grow font":"FG", "increase font size":"FG",
        "shrink font":"FK", "decrease font size":"FK", "change case":"7",
        "clear formatting":"E", "clear all formatting":"E",
        "bold":"1", "italic":"2", "underline":"3", "strikethrough":"4",
        "subscript":"5", "superscript":"6", "text effects":"FX",
        "text highlight color":"I", "font color":"FC", "bullets":"U", "numbering":"N",
        "multilevel list":"M", "decrease indent":"AO", "promote":"AO",
        "increase indent":"AI", "demote":"AI", "sort":"SO", "show formatting marks":"8",
        "align left":"AL", "center":"AC", "center text":"AC", "align right":"AR",
        "justify":"AJ", "line and paragraph spacing":"K", "line spacing":"K",
        "paragraph spacing":"K", "shading":"H", "borders":"B", "styles":"L", "styles pane":"FY",
        "find":"FD", "replace":"RP", "select":"SL", "editor":"RE"
    ]
    static let slideHome = [
        "arrange":"G", "new slide":"I", "layout":"L", "reset":"Q", "section":"T",
        "picture":"P", "shapes":"SH", "text box":"BX", "shape fill":"SF",
        "shape outline":"SO", "shape effects":"SE", "quick styles":"SS",
        "text highlight color":"HT", "text direction":"AX", "align text":"AT",
        "character spacing":"AV", "columns":"J", "convert to smartart":"M"
    ]
    static let layout = [
        "margins":"M", "orientation":"O", "size":"SZ", "columns":"J", "breaks":"B",
        "line numbers":"LN", "hyphenation":"H", "position":"PO", "wrap text":"TW",
        "bring forward":"AF", "send backward":"AE", "align":"AA", "group":"AG",
        "rotate":"AY", "selection pane":"AP"
    ]
    static let insert = [
        "table":"T", "pictures":"P", "picture":"P", "shapes":"SH", "icons":"NS",
        "3d models":"S3", "smartart":"M", "chart":"C", "screenshot":"SC",
        "header":"H", "footer":"O", "page number":"NU", "equation":"E",
        "symbol":"U", "text box":"X", "link":"I", "links":"I", "new slide":"I",
        "wordart":"W", "video":"V", "audio":"A", "zoom":"Q"
    ]
    static let align = [
        ("L","Align Left","AlignObjectsLeft"), ("C","Align Center","AlignObjectsCenterHoriz"),
        ("R","Align Right","AlignObjectsRight"), ("T","Align Top","AlignObjectsTop"),
        ("M","Align Middle","AlignObjectsCenterVert"), ("B","Align Bottom","AlignObjectsBottom"),
        ("H","Distribute Horizontally","DistributeHorizontally"),
        ("V","Distribute Vertically","DistributeVertically"),
        ("A","Align to Slide","AlignRelativeToPage"), ("O","Align Selected Objects","")
    ]
    static let arrange = [
        ("A","Align","AlignObjectsLeft"), ("O","Rotate","GalRotateObject"),
        ("G","Group","Group"), ("U","Ungroup","Ungroup"), ("E","Regroup","Regroup"),
        ("R","Bring to Front","BringToFront"), ("K","Send to Back","SendToBack"),
        ("F","Bring Forward","BringForward"), ("B","Send Backward","SendBackward"),
        ("P","Selection Pane...","LaunchSelectionPane"), ("W","Reorder Objects","ReorderObjects"),
        ("D","Reorder Overlapping Objects","ReorderOverlappingObjects")
    ]
    static let group = [("G","Group","Group"), ("U","Ungroup","Ungroup"), ("R","Regroup","Regroup")]
    static let rotate = [
        ("L","Rotate Left 90°","RotateLeft"), ("R","Rotate Right 90°","RotateRight"),
        ("H","Flip Horizontal","FlipHorizontal"), ("V","Flip Vertical","FlipVertical"),
        ("M","More Rotation Options...","Rotate")
    ]

    // Use known ribbon positions and conservative compose labels when a
    // split control exposes no AXShowMenu or help. Do not turn a request
    // for a menu into a press on its default action.
    private static let menuPositions: [OfficeHost:[String:Set<String>]] = [
        .word: [
            "home": ["paste","change case","underline","text effects","text highlight color",
                "font color","bullets","numbering","multilevel list","line and paragraph spacing",
                "shading","borders","styles"],
            "insert": ["pages","table","pictures","shapes","3d models","smartart","chart","screenshot",
                "media","links","header","footer","page number","text","equation"],
            "draw": ["eraser","add"],
            "design": ["themes","show more items","colors","fonts","paragraph spacing","page color"],
            "layout": ["margins","orientation","size","columns","breaks","line numbers","hyphenation",
                "position","wrap text","bring forward","send backward","align","group","rotate"],
            "references": ["table of contents","add text","next footnote","style","bibliography",
                "change provider"],
            "mailings": ["start mail merge","select recipients","insert merge field","rules",
                "merge range","finish & merge"],
            "review": ["spelling and grammar","translate","comments","tracking","changes","compare",
                "protect","hide ink"],
            "view": ["switch windows","macros"],
        ],
        .slides: [
            "home": ["paste","copy","new slide","interactive slide","layout","section",
                "character spacing","change case","text highlight color","font color","bullets",
                "numbering","line spacing","columns","text direction","align text","convert to smartart",
                "picture","shapes","arrange","quick styles","shape fill","shape outline"],
            "insert": ["new slide","interactive slide","table","pictures","screenshot","shapes",
                "3d models","smartart","chart","zoom","wordart","equation","video","audio"],
            "draw": ["eraser","add"],
            "design": ["show more items","variants","colors","fonts","background styles","layout",
                "slide size"],
            "transitions": ["show more items","effect options","sound"],
            "animations": ["preview","show more items","exit effects","path animation","effect options",
                "trigger","start"],
            "slide show": ["custom show","record","subtitle settings"],
            "record": ["clear recording","reset to cameo"],
            "review": ["check accessibility","delete","show comments","restrict permission","hide ink"],
            "shape format": ["shapes","edit shape","merge shapes","show more items","shape fill",
                "shape outline","shape effects","text fill","text outline","text effects",
                "bring forward","send backward","reorder objects","align","group","rotate"],
        ],
        .notes: [
            "home": ["paste","bullets","numbering","subscript and superscript","text highlight color",
                "font color","paragraph alignment","show more items"],
            "insert": ["table","screenshot","show more items"],
            "draw": ["eraser","show more items","ink color"],
            "view": ["page versions","deleted notes","password protection","paper color","paper style",
                "translate"],
        ],
        .outlook: [
            "message": ["paste","bullets","numbering","paragraph alignment","text highlight color",
                "font color","line spacing","borders","styles","change case"],
            "format text": ["paste","bullets","numbering","paragraph alignment","text highlight color",
                "font color","line spacing","borders","styles","change case"],
        ],
    ]

    static func requiresMenu(_ host: OfficeHost, _ tab: String, _ raw: String) -> Bool {
        let name = normalize(raw)
        // These may move to a different tab on a customized ribbon.
        if ["paste","new slide","new page","text highlight color","font color","shape fill",
            "shape outline","bullets","numbering","shading","borders"].contains(name) { return true }
        return menuPositions[host]?[normalize(tab)]?.contains(name) == true
    }

    // A numeric AXValue on a split button is insufficient. Allow the press
    // fallback only for known menu-only controls in their original context.
    static func permitsMenuPress(_ host: OfficeHost, _ layer: OfficeLayer?, _ title: String) -> Bool {
        guard case .buttons(let tab) = layer else { return false }
        let name = normalize(title)
        switch (host, normalize(tab)) {
        case (.word, "home"): return ["change case","line and paragraph spacing","multilevel list","text effects","styles"].contains(name)
        case (.word, "layout"): return ["margins","orientation","size","columns","breaks","line numbers","hyphenation","align"].contains(name)
        case (.word, "design"): return ["themes","colors","fonts","paragraph spacing","page color"].contains(name)
        case (.word, "insert"): return ["pages","table","pictures","shapes","smartart","chart","header","footer","page number","text"].contains(name)
        case (.word, "references"): return ["table of contents","add text","bibliography"].contains(name)
        case (.word, "review"): return ["tracking","compare"].contains(name)
        case (.slides, "home"): return ["layout","section","quick styles","character spacing","change case","line spacing","columns","text direction","align text","picture","shapes"].contains(name)
        case (.slides, "design"): return ["colors","fonts","background styles","layout","slide size"].contains(name)
        case (.slides, "insert"): return ["pictures","shapes","smartart","chart","zoom","wordart","video","audio"].contains(name)
        case (.slides, "shape format"): return ["edit shape","merge shapes","shape effects","text effects"].contains(name)
        case (.notes, "home"): return name == "paragraph alignment"
        default: return false
        }
    }

    static func normalize(_ text: String) -> String {
        var value = text.lowercased().replacingOccurrences(of: "\u{2011}", with: "-")
            .replacingOccurrences(of: "\u{00a0}", with: " ")
            .replacingOccurrences(of: "…", with: "...")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if value.hasSuffix("...") { value.removeLast(3) }
        if value.hasSuffix(":") { value.removeLast() }
        return value.trimmingCharacters(in: .whitespaces)
    }

    // Match the active tab first. A label like "Duration" or "Zoom"
    // can have a different installed KeyTip on another ribbon.
    private static let sharedTabKeys: [String:[String:String]] = [
        "home": ["add-ins":"AP","dictate":"D","text effects":"FT"],
        "draw": ["eraser":"E","lasso select":"L","ink to text":"IT","ink to shape":"IS","ink to math":"M","pens":"G"],
        "design": ["colors":"TC","fonts":"TF","page color":"PC","page borders":"PB","set as default":"D"],
        "layout": ["left":"IL","right":"IR","before":"SB","after":"SA","indent left":"IL","indent right":"IR","space before":"SB","space after":"SA"],
        "review": ["translate":"L","language":"U","new comment":"C","compare":"M","track changes":"G","accept":"A","reject":"J","reviewing":"O"],
        "insert": ["advanced symbol":"U","object":"J","link":"I","hyperlink":"I","header & footer":"H","header and footer":"H",
                   "date & time":"D","slide number":"SN","action":"K","audio":"O","cameo":"C2"],
        "shape format": ["height":"H","width":"W","shape height":"H","shape width":"W","selection pane":"AP","shape fill":"SF","shape outline":"SO","shape effects":"SE"],
        "picture format": ["height":"H","width":"W","selection pane":"AP"]
    ]
    private static let slideKeys: [String:[String:String]] = [
        // Reserve H X for Cut, H T for Section, N C for Chart. Office's
        // alternate TC and C2 would make those complete tips ambiguous.
        "home": ["designer":"D","design suggestions":"D"],
        "insert": ["cameo":"AM"],
        "design": ["themes":"H","format background":"F","design suggestions":"D","designer":"D","background styles":"B","layout":"L"],
        "transitions": ["preview":"P","effect options":"O","duration":"E","sound":"U","on mouse click":"M","after":"F","automatically":"I","apply to all":"L"],
        "animations": ["preview":"P","effect options":"O","trigger":"AT","animation painter":"AP","start":"T","duration":"DU"],
        "slide show": ["from beginning":"B","play from start":"B","play from current slide":"C","from current slide":"C",
                       "presenter view":"V","custom show":"M","set up slide show":"S","hide slide":"H","rehearse timings":"T",
                       "record":"N","play narrations":"P","use timings":"U","show media controls":"W","keep slides updated":"D"],
        "record": ["from current slide":"CS","from beginning":"B"],
        "view": ["normal":"L","zoom":"Q","macros":"PM","ruler":"R","gridlines":"G"]
    ]
    private static let wordKeys: [String:[String:String]] = [
        "references": ["table of contents":"T","add text":"A","update table":"U","insert footnote":"F","insert endnote":"E","next footnote":"O",
                      "style":"L","bibliography":"B","insert caption":"P","insert table of figures":"G","cross-reference":"RF","mark entry":"N",
                      "insert index":"X","update index":"D","mark citation":"I","insert table of authorities":"RT"],
        "mailings": ["envelopes":"E","labels":"L","start mail merge":"S","select recipients":"R","insert merge field":"I","rules":"U",
                     "update labels":"B","preview results":"P","first":"Q","previous":"M","record":"W","next":"X","last":"V","finish & merge":"F"],
        "review": ["spelling and grammar":"S","thesaurus":"E","word count":"W"],
        "view": ["print layout":"P","web layout":"L","outline":"U","draft":"E","ruler":"R","navigation pane":"K",
                 "zoom":"Q","zoom to 100%":"J","one page":"1","multiple pages":"2","page width":"I","new window":"N",
                 "arrange all":"A","split":"S","switch windows":"W","macros":"M"]
    ]

    // Only actionable collapsed group openers use these keys. Ordinary
    // containers, font inputs and expanded command groups are never pressed.
    static func groupKey(_ host: OfficeHost, tab: String, name: String) -> String? {
        guard host == .word || host == .slides else { return nil }
        let text = normalize(name)
        switch normalize(tab) {
        case "home":
            if host == .slides && text == "slides" { return "ZS" }
            if host == .word && text == "styles" { return "ZS" }
            return ["clipboard":"ZL","font":"ZF","paragraph":"ZP","insert":"ZN","editing":"ZE"][text]
        case "layout": return ["page setup":"ZS","paragraph":"ZG","arrange":"ZA"][text]
        case "insert": return ["slides":"ZA","tables":"ZB","images":"ZI","illustrations":"ZI","links":"ZL","text":"ZT","symbols":"ZS","media":"ZM"][text]
        case "transitions": return ["preview":"ZP","timing":"ZS","transition to this slide":"ZT"][text]
        case "animations": return ["preview":"ZP","timing":"ZM","animation":"ZT","advanced animation":"ZA"][text]
        case "view": return ["views":"ZV","show":"ZS","zoom":"ZZ","macros":"ZM"][text]
        default: return nil
        }
    }

    static func preferred(_ host: OfficeHost, _ layer: OfficeLayer, _ raw: String) -> String? {
        let name = normalize(raw)
        switch layer {
        case .tabs:
            if let key = ["slide master":"M","handout master":"JH","notes master":"JN","outlining":"U","header & footer":"JH",
                          "3d model":"TI","camera format":"C2","playback":"JN","equation":"JE","accessibility":"JB","add-ins":"X"][name] { return key }
            return tabs[name]
        case .buttons(let tab):
            let scope = normalize(tab)
            if host == .slides, let key = slideKeys[scope]?[name] { return key }
            if host == .word, let key = wordKeys[scope]?[name] { return key }
            if host == .word || host == .slides, let key = sharedTabKeys[scope]?[name] { return key }
            switch scope {
            case "home", "message", "format text":
                if host == .slides, let key = slideHome[name] { return key }
                if host == .notes, let key = ["tags":"TG","to do":"TD","to do tag":"TD","to-do":"TD","to-do tag":"TD","outlook tasks":"OT","paragraph alignment":"P"][name] { return key }
                return home[name]
            case "insert":
                if host == .slides && name == "new slide" { return "SI" }
                return insert[name]
            case "layout", "picture format", "graphics format", "shape format":
                if name == "align objects" { return "AA" }
                if name == "rotate objects" { return "AY" }
                if name == "group objects" { return "AG" }
                return layout[name]
            case "design":
                return ["themes":"TH","colors":"C","fonts":"F","variants":"V","slide size":"S","paragraph spacing":"PS"][name]
            default: return nil
            }
        case .menu(let label):
            switch normalize(label) {
            case "orientation": return ["portrait":"P","landscape":"L"][name]
            case "margins": return ["normal":"N","narrow":"R","wide":"W","moderate":"M","mirrored":"I","custom margins":"C"][name]
            case "columns":
                return ["one":"O","two":"T","three":"H","one column":"O","two columns":"T","three columns":"H",
                        "left":"L","right":"R","more columns":"M"][name]
            case "text direction" where host == .slides:
                return ["horizontal":"H","rotate all text 90°":"R","rotate all text 270°":"O",
                        "stacked":"S","more options":"M","more text direction options":"M"][name]
            case "align text" where host == .slides:
                return ["top":"T","middle":"M","bottom":"B","more options":"O","align text options":"O"][name]
            case "shape fill" where host == .slides:
                return ["no fill":"N","more fill colors":"M","picture":"P","gradient":"G","texture":"T"][name]
            case "shape outline" where host == .slides:
                return ["no outline":"N","more outline colors":"M","weight":"W","sketched":"K","dashes":"S","arrows":"R"][name]
            case "line and paragraph spacing","line spacing","paragraph spacing":
                return ["1.0":"1","1.15":"4","1.5":"5","2.0":"2","2.5":"6","3.0":"3","line spacing options":"L"][name]
            case "paragraph alignment": return ["left":"L","center":"C","right":"R","justify":"J","align left":"L","align right":"R"][name]
            case "align","align or distribute":
                return align.first(where: { normalize($0.1) == name })?.0
            case "rotate", "rotate or flip": return rotate.first(where: { normalize($0.1) == name })?.0
            case "group": return ["group":"G","ungroup":"U","regroup":"R"][name]
            default: return nil
            }
        }
    }

    // A complete key can never be a prefix of another. Reserve Z + two
    // characters for overflow, instead of letting a hidden menu steal a key.
    static func assign(_ host: OfficeHost, _ layer: OfficeLayer, _ rows: [OfficeItem]) -> [OfficeItem] {
        let alphabet = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789")
        var result = rows
        var used = Set<String>()
        var prefix = Set<String>()
        func reserve(_ candidate: String, at i: Int, overflow: Bool = false) -> Bool {
            guard !candidate.isEmpty, candidate.count <= 3,
                  candidate.allSatisfy({ alphabet.contains($0) }),
                  overflow || !candidate.hasPrefix("Z"),
                  !prefix.contains(candidate),
                  !(1...candidate.count).contains(where: { used.contains(String(candidate.prefix($0))) })
            else { return false }
            result[i].key = candidate
            used.insert(candidate)
            for n in 1...candidate.count { prefix.insert(String(candidate.prefix(n))) }
            return true
        }
        for i in rows.indices { result[i].key = "" }
        // Reordering or disabling a button must not give its shortcut to
        // another command. Keep the UI order, allocate by name, and break
        // ties between identical names by enabled state and original index.
        var priority = rows.indices.filter { rows[$0].enabled } + rows.indices.filter { !rows[$0].enabled }
        if case .buttons = layer, host == .word || host == .slides {
            let labels = rows.map { normalize($0.title) }
            priority.sort { a,b in
                if labels[a] != labels[b] { return labels[a] < labels[b] }
                if rows[a].enabled != rows[b].enabled { return rows[a].enabled }
                return a < b
            }
        }
        // Exact structural keys win over localized and inferred labels.
        for i in priority where !rows[i].key.isEmpty {
            _ = reserve(rows[i].key, at:i, overflow:rows[i].key.hasPrefix("Z") && rows[i].key.count > 1)
        }
        for i in priority where result[i].key.isEmpty {
            if let hard = preferred(host, layer, rows[i].caption) { _ = reserve(hard, at: i) }
        }
        for i in priority where result[i].key.isEmpty {
            _ = reserve(rows[i].preferred, at: i, overflow:rows[i].preferred.hasPrefix("Z") && rows[i].preferred.count > 1)
        }
        var next = 0
        for i in priority where result[i].key.isEmpty {
            let chars = Array(rows[i].caption.uppercased().filter { alphabet.contains($0) })
            if chars.contains(where: { reserve(String($0), at: i) }) { continue }
            if case .menu = layer, alphabet.suffix(10).contains(where: { reserve(String($0), at: i) }) { continue }
            if let first = chars.first, (chars + alphabet).contains(where: { reserve(String([first,$0]), at: i) }) { continue }
            while next < alphabet.count * alphabet.count {
                let key = "Z" + String([alphabet[next / alphabet.count],alphabet[next % alphabet.count]])
                next += 1
                if reserve(key, at: i, overflow: true) { break }
            }
        }
        return result
    }
}

enum OfficeEffect: Equatable {
    case render
    case send(OfficeStep)
    case done
    case unavailable
    case cancel
    case ignore
}

struct OfficeFlow {
    private(set) var page: OfficePage?
    private(set) var waiting = true
    private(set) var typed = ""
    private(set) var path = [String]()
    private(set) var pending = [String]()
    private(set) var highlighted: Int?
    var prefix: String { path.joined() + typed }
    var visible: [Int] {
        guard let p = page else { return [] }
        return p.rows.indices.filter { p.rows[$0].key.hasPrefix(typed) }
    }
    mutating func accept(_ reply: OfficeReply) -> OfficeEffect {
        guard waiting else { return .ignore }
        waiting = false
        switch reply {
        case .unavailable: return .unavailable
        case .completed: return .done
        case .page(let next):
            guard !next.rows.isEmpty, next.depth == path.count else { return .unavailable }
            page = next
            typed = ""
            highlighted = nil
            while !pending.isEmpty {
                let letter = pending.removeFirst()
                let effect = input(letter)
                if case .send(.choose(let i)) = effect, !next.rows[i].expandable && !pending.isEmpty {
                    return .cancel
                }
                if effect != .render { return effect }
            }
            return .render
        }
    }

    mutating func input(_ key: String) -> OfficeEffect {
        if key == "escape" || key == "delete" {
            if waiting { return .cancel }
            if !typed.isEmpty {
                if key == "delete" { typed.removeLast() } else { typed = "" }
                highlighted = nil
                return .render
            }
            guard !path.isEmpty else { return .cancel }
            path.removeLast()
            waiting = true
            return .send(.back)
        }
        if waiting {
            // Accept fast sequences during a bounded Office read. Never feed
            // subsequent typing back into an app or queue a second action.
            guard key.count == 1, pending.count < 6 else { return .cancel }
            pending.append(key)
            return .ignore
        }
        guard let p = page else { return .cancel }
        if ["up","down","enter"].contains(key) {
            let valid = visible.filter { p.rows[$0].enabled }
            guard !valid.isEmpty else { return .ignore }
            if key == "enter" {
                guard let i = highlighted ?? (valid.count == 1 ? valid.first : nil) else { return .ignore }
                return select(i)
            }
            let start = highlighted.flatMap { valid.firstIndex(of: $0) } ?? (key == "up" ? 0 : -1)
            highlighted = valid[(start + (key == "up" ? -1 : 1) + valid.count) % valid.count]
            return .render
        }
        guard key.count == 1 else { return .cancel }
        let match = typed + key
        let choices = p.rows.indices.filter { p.rows[$0].key.hasPrefix(match) }
        guard !choices.isEmpty else {
            // A miss is swallowed, never inserted into the document.
            pending.removeAll()
            typed = ""
            highlighted = nil
            return .render
        }
        if let i = choices.first(where: { p.rows[$0].key == match }) { return select(i) }
        typed = match
        highlighted = nil
        return .render
    }

    mutating func select(_ index: Int) -> OfficeEffect {
        guard !waiting, let p = page, p.rows.indices.contains(index),
              p.rows[index].key.hasPrefix(typed) else { return .ignore }
        guard p.rows[index].enabled else {
            typed = ""
            pending.removeAll()
            highlighted = nil
            return .render
        }
        typed = ""
        path.append(p.rows[index].key)
        waiting = true
        return .send(.choose(index))
    }
}

// Coordinates use Office's top-left origin. Keep good badges on the ribbon.
// Every unplaced control retains its own index in the companion list.
enum OfficePlacement {
    struct Layout {
        var badges = [(String,CGRect)]()
        var list = [Int]()
    }

    static func layout(_ items: [OfficeItem], keys: [String], screens: [CGRect]) -> Layout {
        var result = Layout()
        guard items.count == keys.count else { result.list = Array(items.indices); return result }
        for (index,item) in items.enumerated() {
            let key = keys[index]
            guard let rect = item.rect, rect.width > 1, rect.height > 1, !key.isEmpty,
                  rect.minX.isFinite, rect.minY.isFinite, rect.maxX.isFinite, rect.maxY.isFinite,
                  let display = screens.first(where: { $0.contains(CGPoint(x:rect.midX,y:rect.midY)) })
            else { result.list.append(index); continue }
            let width = CGFloat(10 + 7 * key.count)
            let x = max(display.minX, min(rect.midX - width/2, display.maxX - width))
            let base = min(max(display.minY,rect.maxY - 11),display.maxY - 16)
            let candidates = [0,-18,18,-36,36].map {
                CGRect(x:x,y:base + CGFloat($0),width:width,height:16).integral
            }
            guard let found = candidates.first(where: { box in
                display.contains(box) && !result.badges.contains { $0.1.intersects(box) }
            }) else { result.list.append(index); continue }
            result.badges.append((key,found))
        }
        return result
    }
}
