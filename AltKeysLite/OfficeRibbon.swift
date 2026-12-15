// The Office command worker is the sole owner of AX references. No controls
// from a document or another Office process enter an application's key map.
import Cocoa
import ApplicationServices

private enum OfficeOperation {
    case tab, composeToolbar, control, popup, submenu, focus, arrange, align, rotate, group, more
    case menuPath([String])
}

private struct OfficeTargetItem {
    var item: OfficeItem
    let element: AXUIElement?
    let action: OfficeOperation
    var originalRole: String? = nil
}

private struct OfficeFrame {
    var page: OfficePage
    let targets: [OfficeTargetItem]
    let popup: AXUIElement?
    let observedMenu: AXUIElement?
    let owner: AXUIElement?
    let overflow: [OfficeTargetItem]
}

final class OfficeDriver {
    let host: OfficeHost
    let pid: pid_t
    private var frames = [OfficeFrame]()
    // No AX calls when this driver is created by the keyboard loop.
    private lazy var app = AXUIElementCreateApplication(pid)
    private var remaining = 0
    private var opened: (source: AXUIElement, menu: AXUIElement)?
    private let tabKinds = ["AXRadioButton", "AXTabButton"]
    private let buttons = ["AXButton","AXToggleButton","AXCheckBox","AXMenuButton",
                           "AXPopUpButton","AXComboBox","AXMenuItem","AXRadioButton","AXColorWell"]
    private let containers = ["AXGroup","AXScrollArea","AXSplitGroup","AXToolbar","AXList",
                              "AXOutline","AXRow","AXGrid","AXCell","AXCollection","AXPopover",
                              "AXWindow","AXUnknown","AXMenu","AXMenuItem"]

    init(host: OfficeHost, pid: pid_t) {
        self.host = host
        self.pid = pid
    }

    private var valid: Bool { officeJobIsValid(pid) }
    private func frameWindow() -> AXUIElement? {
        guard valid, let wins = attr(app, kAXWindowsAttribute) as? [AXUIElement] else { return nil }
        return activeStandardWindow(app, wins)
    }

    // Only inspect UI chrome. Do not walk into document, page, mail or slide panes.
    private func ribbon() -> AXUIElement? {
        guard let window = frameWindow() else { return nil }
        var candidates = children(window)
        for _ in 0..<3 {
            var groups = [AXUIElement]()
            for e in candidates.prefix(40) {
                guard valid else { return nil }
                let r = role(e)
                if r == "AXTabGroup" {
                    let detail = (attr(e, kAXDescriptionAttribute) as? String ?? "").lowercased()
                    let tabs = children(e).filter { tabKinds.contains(role($0)) }
                    guard !tabs.isEmpty else { continue }
                    if detail.contains("ribbon") || (detail.isEmpty && tabs.contains(where: {
                        ["Home","Insert","Message","Format Text"].contains(title($0))
                    })) { return e }
                } else if r == "AXGroup" || r == "AXToolbar" {
                    groups.append(e)
                }
            }
            candidates = groups.flatMap(children)
            if candidates.isEmpty { break }
        }
        return nil
    }

    private func label(_ node: RibbonNode) -> String {
        var name = node.text.isEmpty ? node.detail : node.text
        if node.kind == "AXComboBox" { name = String(name.prefix(while: { $0 != ":" })) }
        name = name.replacingOccurrences(of: "\u{2011}", with: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty && !node.help.hasPrefix("For more options") { name = node.help }
        if name.contains("oui_perform") || name.hasSuffix("Selected:") { return "" }
        return name
    }

    private func row(_ node: RibbonNode, _ text: String, _ command: OfficeOperation, opens: Bool = false) -> OfficeTargetItem {
        let enabled = (attr(node.element, kAXEnabledAttribute) as? Bool) != false
        return OfficeTargetItem(item: OfficeItem(title: text, enabled: enabled, expandable: opens,
                                                 rect: node.rect), element: node.element, action: command, originalRole: node.kind)
    }

    private func newFrame(_ layer: OfficeLayer, _ all: [OfficeTargetItem],
                          anchor: CGRect? = nil, popup: AXUIElement? = nil,
                          owner: AXUIElement? = nil) -> OfficeReply {
        guard valid, !all.isEmpty, frames.count < 24 else { return .unavailable }
        let isMenu: Bool
        if case .menu = layer { isMenu = true } else { isMenu = false }
        let limit = isMenu ? 16 : 144
        var targets = Array(all.prefix(limit))
        let overflow = Array(all.dropFirst(limit))
        if !overflow.isEmpty {
            targets.append(OfficeTargetItem(item: OfficeItem(title: "More choices", key: "0", expandable: true),
                                            element: nil, action: .more))
        }
        let index = OfficeResources.index(for: host)
        for i in targets.indices {
            let text = targets[i].item.caption
            targets[i].item.preferred = index.key(text)
            switch targets[i].action {
            case .menuPath: break  // Explicit artwork, or a semantic system symbol.
            default:
                if targets[i].item.image.isEmpty { targets[i].item.image = index.icon(text) }
            }
        }
        let rows = OfficeKeys.assign(host, layer, targets.map { $0.item })
        guard rows.allSatisfy({ !$0.key.isEmpty }) else { return .unavailable }
        let observed = owner.flatMap { self.popup(for:$0) }
        if owner != nil && observed == nil { return .unavailable }
        if let created = popup, let active = observed, !CFEqual(created,active) { return .unavailable }
        let page = OfficePage(layer: layer, rows: rows, anchor: anchor, depth: frames.count)
        frames.append(OfficeFrame(page: page, targets: targets, popup: popup,
                                  observedMenu: observed, owner: owner, overflow: overflow))
        return .page(page)
    }



    // Mail is opt-in by window structure. An account, mailbox, reading pane,
    // signature, meeting or task editor must never act as a compose surface.
    static func isComposeRibbon(_ names: Set<String>) -> Bool {
        names.contains("message") && (names.contains("options") || names.contains("format text"))
            && names.isDisjoint(with:["home","send / receive","folder","calendar","meeting","appointment"])
    }

    private func composeBar(_ bar: AXUIElement) -> Bool {
        let names = Set(children(bar).filter { tabKinds.contains(role($0)) }.map { OfficeKeys.normalize(title($0)) })
        return Self.isComposeRibbon(names)
    }

    static let formatting = Set([
        "message","options","format text","insert","table design","table layout",
        "font","font size","bold","italic","underline","strikethrough","superscript","subscript",
        "increase font size","decrease font size","grow font","shrink font","clear formatting",
        "clear all formatting","text highlight color","highlight","font color","text color",
        "bullets","numbering","multilevel list","decrease indent","increase indent","indent less","indent more",
        "align left","align right","center","center text","justify","paragraph alignment","alignment",
        "left-to-right","right-to-left","left to right","right to left","line spacing",
        "line and paragraph spacing","paragraph spacing","show formatting marks","show/hide ¶",
        "styles","borders","shading","table","insert table","symbol","equation","format painter",
        "format","paste","copy","cut","more choices","text direction","increase list level","decrease list level",
        "zoom","zoom in","zoom out","background color","page color","change case","spelling and grammar"
    ])
    // Only descend from a known formatting control. A top-level mailbox command
    // or the Message Options tab must not expand into arbitrary mail operations.
    static func allowedInCompose(_ text: String, parent: String? = nil) -> Bool {
        let n = OfficeKeys.normalize(text)
        if formatting.contains(n) { return true }
        guard let key = parent.map(OfficeKeys.normalize), !n.isEmpty else { return false }
        switch key {
        case "font color","text color","text highlight color","highlight","shading","background color","page color":
            let colorWords = ["red","blue","green","yellow","orange","white","black","gray","grey","purple",
                              "teal","pink","violet","brown","aqua","turquoise","magenta","dark","light","automatic",
                              "no color","no fill","more colors","standard colors","theme colors","text","background","accent"]
            return colorWords.contains { n == $0 || n.hasPrefix($0 + ",") || n.hasPrefix($0 + " ") }
        case "paragraph alignment","alignment","justify":
            return ["left","right","centered","justified","distributed","distribute","low","medium","high"].contains(n)
        case "line spacing","line and paragraph spacing","paragraph spacing":
            return ["1","1.0","1.15","1.5","2.0","2.5","3.0","single","double","line spacing options",
                "add space before paragraph","add space after paragraph","remove space before paragraph",
                "remove space after paragraph"].contains(n)
        case "bullets","numbering","multilevel list":
            return ["none","change list level","define new bullet","define new number format","bullets and numbering",
                    "restart numbering","continue numbering"].contains(n) ||
                ["bullet ","numbering ","list ","level ","arabic ","roman ","hollow ","filled "].contains(where:n.hasPrefix)
        case "change case":
            return ["sentence case","lowercase","uppercase","capitalize each word","toggle case"].contains(n)
        case "paste": return ["paste special","keep source formatting","keep text only","match destination formatting","paste and match formatting"].contains(n)
        case "table","insert table": return n.range(of: #"^[0-9]+ (?:by|x) [0-9]+(?: table)?$"#,options:.regularExpression) != nil
        default: return false
        }
    }

    private enum ComposeSurface {
        case ribbon(AXUIElement), toolbar(AXUIElement)
    }

    private func composeEvidence() -> (valid:Bool, toolbar:AXUIElement?) {
        guard host == .outlook, let window = frameWindow() else { return (false,nil) }
        let id = (attr(window,kAXIdentifierAttribute) as? String ?? "").lowercased()
        if ["outlookwindow","mailwindow","mainwindow"].contains(id) ||
            ["reading","readmessage","messageread","calendar","signature","meeting","preferences",
             "task","account","inbox","mailbox","searchwindow"].contains(where:id.contains) {
            return (false,nil)
        }
        var send = false, to = false, subject = false, editableHeader = false
        var formatBar: AXUIElement?
        var budget = 200
        func find(_ e: AXUIElement, _ depth: Int) {
            guard budget > 0, depth < 7, valid else { return }
            budget -= 1
            let kind = role(e)
            guard ["AXGroup","AXToolbar","AXTextField","AXComboBox","AXButton","AXMenuButton",
                   "AXTabGroup","AXScrollArea","AXSplitGroup"].contains(kind) else { return }
            let desc = (attr(e,kAXDescriptionAttribute) as? String ?? "")
            if ["AXTextField","AXComboBox","AXGroup"].contains(kind) {
                // Header labels and automation identifiers only. Never inspect
                // the value in a recipient field, subject field or message body.
                let field = OfficeKeys.normalize(desc)
                let input = kind != "AXGroup"
                let ident = input ? (attr(e,kAXIdentifierAttribute) as? String ?? "").lowercased() : ""
                func canEdit() -> Bool {
                    input && (attr(e,kAXEnabledAttribute) as? Bool) == true && officeValueIsSettable(e)
                }
                if field == "to" || ["tofield","toaddressfield","torecipientfield"].contains(ident) {
                    to = true
                    if canEdit() { editableHeader = true }
                }
                if field == "subject" || ["subjectfield","messagesubject","subjecttextfield"].contains(ident) {
                    subject = true
                    if canEdit() { editableHeader = true }
                }
            }
            if kind == "AXButton" || kind == "AXMenuButton" {
                if OfficeKeys.normalize(desc.isEmpty ? title(e) : desc) == "send" { send = true }
            }
            if kind == "AXGroup" || kind == "AXToolbar" || kind == "AXTabGroup" || kind == "AXSplitGroup" ||
                (kind == "AXScrollArea" && desc.lowercased().contains("tab commands")) {
                let kids = children(e)
                if kind == "AXGroup" || kind == "AXToolbar" {
                    let labels = Set(kids.filter { ["AXButton","AXToggleButton","AXCheckBox"].contains(role($0)) }
                        .map { label(RibbonNode($0)) })
                    if labels.contains("Bold") && (labels.contains("Italic") || labels.contains("Underline")) { formatBar = e }
                }
                for child in kids.prefix(60) { find(child,depth+1) }
            }
        }
        for part in children(window).prefix(35) { find(part,0) }
        let known = id.contains("messagecompose") || id.contains("mailcompose") || id.contains("composemessage")
        return (valid && to && subject && editableHeader && (send || (known && formatBar != nil)), formatBar)
    }

    private func composeSurface() -> ComposeSurface? {
        let proof = composeEvidence()
        guard proof.valid else { return nil }
        if let bar = ribbon() {
            return composeBar(bar) ? .ribbon(bar) : nil
        }
        return proof.toolbar.map { .toolbar($0) }
    }

    func isComposeWindow() -> Bool { composeSurface() != nil }

    private func root() -> OfficeReply {
        let bar: AXUIElement
        if host == .outlook {
            guard let surface = composeSurface() else { return .unavailable }
            switch surface {
            case .toolbar(let toolbar):
                let message = OfficeTargetItem(item: OfficeItem(title:"Message",key:"H",expandable:true,rect:frameOf(toolbar)),
                                               element:toolbar, action:.composeToolbar)
                return newFrame(.tabs,[message])
            case .ribbon(let ribbon): bar = ribbon
            }
        } else {
            guard let control = ribbon() else { return .unavailable }
            bar = control
        }
        let visibleTabs = children(bar).filter { tabKinds.contains(role($0)) }
        let tabNames = Set(visibleTabs.map { OfficeKeys.normalize(title($0)) })
        let items = visibleTabs.compactMap { tab -> OfficeTargetItem? in
            let node = RibbonNode(tab)
            guard node.isTab, !node.text.isEmpty, host != .outlook || Self.allowedInCompose(node.text) else { return nil }
            var entry = row(node, node.text, .tab, opens: true)
            if OfficeKeys.normalize(node.text) == "format" {
                if tabNames.contains("chart design") { entry.item.key = "JA" }
                else if tabNames.contains("smartart design") { entry.item.key = "JO" }
            }
            return entry
        }
        return newFrame(.tabs, items)
    }

    // Office can expose a split control as a plain button, advertise only
    // AXPress and describe its menu in the accessibility help. In that case
    // pressing the default half could insert, paste or format immediately.
    private func offersPopup(_ node: RibbonNode) -> Bool {
        switch node.kind {
        case "AXMenuButton", "AXPopUpButton": return true
        case "AXButton":
            return node.help.localizedCaseInsensitiveContains("more options") ||
                node.nested.contains(where: { ["AXMenu","AXPopover"].contains(role($0)) }) ||
                officeShowsMenu(node.element)
        default: return false
        }
    }

    private let focusRoles = ["AXComboBox","AXTextField","AXIncrementor","AXStepper","AXSpinButton"]
    private let extraControls = ["AXSwitch","AXDisclosureTriangle","AXSplitMenuButton"]
    private let extraContainers = ["AXGallery","AXTable","AXSegmentedControl","AXLayoutArea","AXTabGroup"]

    private func commands(_ tab: String, _ bar: AXUIElement, toolbar: Bool = false) -> [OfficeTargetItem] {
        var output = [OfficeTargetItem]()
        let extended = (host == .word || host == .slides) && !toolbar
        var seen = [String:[AXUIElement]]()
        remaining = extended ? 900 : 420
        func walk(_ element: AXUIElement, depth: Int) {
            guard valid, depth < 14, remaining > 0 else { return }
            remaining -= 1
            let n = RibbonNode(element)
            guard n.kind != "AXTabButton", n.kind != "AXMenu", n.kind != "AXPopover" else { return }
            let text = label(n)
            // During an animated switch Office may expose both the old and
            // current panes. Never mix a previous tab's controls into this one.
            if !toolbar && n.kind == "AXScrollArea" && text.hasSuffix(" Tab Commands") &&
                text != tab + " Tab Commands" { return }
            let name = OfficeKeys.normalize(text)
            let input = n.kind == "AXComboBox" || (extended && focusRoles.contains(n.kind))
            let cell = extended && ["AXCell","AXRow"].contains(n.kind) && !text.isEmpty && officeCanPress(element)
            let groupKey = extended && !input ? OfficeKeys.groupKey(host,tab:tab,name:text) : nil
            let group = groupKey != nil && ((n.kind == "AXGroup" && officeShowsMenu(element)) ||
                (["AXButton","AXMenuButton","AXPopUpButton"].contains(n.kind) &&
                  !OfficeKeys.requiresMenu(host,tab,text) && offersPopup(n)))
            if buttons.contains(n.kind) || input || cell || group || (extended && extraControls.contains(n.kind)) {
                if text.isEmpty {
                    // An unnamed wrapper can hold a real button. Never read
                    // nested text values from an editable input or a message.
                    if extended && !input && n.kind == "AXButton" {
                        for child in n.nested { walk(child,depth:depth+1) }
                    }
                    return
                }
                guard host != .outlook || Self.allowedInCompose(text) else { return }
                if !extended {
                    guard let rect = n.rect, rect.width > 1, rect.height > 1 else { return }
                }
                if seen[text]?.contains(where: { CFEqual($0,element) }) == true { return }
                seen[text,default:[]].append(element)
                let action: OfficeOperation
                if input { action = .focus }
                else if host == .slides && tab == "Home" && name == "arrange" { action = .arrange }
                else if host == .slides && ["Shape Format","Picture Format","Graphics Format"].contains(tab) &&
                        ["align","align objects","rotate","rotate objects","group","group objects"].contains(name) {
                    if name.hasPrefix("align") { action = .align }
                    else if name.hasPrefix("group") { action = .group }
                    else { action = .rotate }
                }
                else if group || n.kind == "AXSplitMenuButton" || offersPopup(n) ||
                    (n.kind == "AXButton" && OfficeKeys.requiresMenu(host, tab, text)) { action = .popup }
                else { action = .control }
                let opens: Bool
                switch action {
                case .align,.arrange,.rotate,.group,.popup: opens = true
                default: opens = false
                }
                var choice = row(n,text,action,opens:opens)
                if group, let code = groupKey { choice.item.key = code }
                output.append(choice)
            } else if containers.contains(n.kind) || (extended && extraContainers.contains(n.kind)) {
                for c in n.nested {
                    if !valid || remaining <= 0 { break }
                    walk(c,depth:depth+1)
                }
            }
        }
        for e in children(bar) {
            let r = role(e)
            if toolbar || ["AXScrollArea","AXGroup","AXToolbar"].contains(r) ||
                (extended && !tabKinds.contains(r) &&
                 (buttons.contains(r) || containers.contains(r) || focusRoles.contains(r) ||
                  extraControls.contains(r) || extraContainers.contains(r))) {
                walk(e,depth:0)
            }
        }
        if host == .slides && tab == "Home" && !output.isEmpty && !output.contains(where: { OfficeKeys.normalize($0.item.title) == "arrange" }) {
            output.append(OfficeTargetItem(item: OfficeItem(title:"Arrange",key:"G",expandable:true,image:"ArrangeObjects"),
                                           element:nil, action:.arrange))
        }
        return output
    }

    private func openTab(_ tab: AXUIElement, _ text: String) -> OfficeReply {
        let node = RibbonNode(tab)
        guard node.isTab && node.text == text else { return .unavailable }
        let hasPane = ribbon().map { bar in
            children(bar).contains { ["AXScrollArea","AXGroup","AXToolbar"].contains(role($0)) }
        } ?? false
        let changing = !node.selected || !hasPane
        if changing && performOfficeAction(tab, kAXPressAction as CFString) != .success { return .unavailable }
        for delay in [changing ? 15_000 : 0, 15_000, 35_000, 65_000, 120_000, 180_000] {
            if delay > 0 { usleep(useconds_t(delay)) }
            guard valid else { return .unavailable }
            guard let bar = ribbon() else { continue }
            let parts = children(bar).map(RibbonNode.init)
            guard parts.contains(where: { $0.isTab && $0.text == text && $0.selected }) else { continue }
            // An animated transition can update the tab before its children.
            let panes = parts.filter { $0.kind == "AXScrollArea" }
            let paneNames = panes.map(label).filter { $0.hasSuffix(" Tab Commands") }
            if !paneNames.isEmpty && !paneNames.contains(text + " Tab Commands") { continue }
            let snapshotTime = Date()
            let items = commands(text, bar)
            if changing && (host == .slides || host == .word) && !panes.isEmpty {
                // The tab can be selected one frame before its command groups
                // finish loading. Reuse the children snapshot already read.
                // Only wait for the rest of one frame on a very fast read.
                let wait = 0.015 - Date().timeIntervalSince(snapshotTime)
                if wait > 0 { usleep(useconds_t(min(wait,0.015) * 1_000_000)) }
                guard valid else { return .unavailable }
                let steady = panes.allSatisfy { pane in
                    let name = label(pane)
                    if name.hasSuffix(" Tab Commands") && name != text + " Tab Commands" { return true }
                    let current = children(pane.element)
                    return current.count == pane.nested.count &&
                        zip(current,pane.nested).allSatisfy { CFEqual($0.0,$0.1) }
                }
                if !steady { continue }
            }
            // An always-visible auxiliary button can arrive before the
            // command pane. Never mistake it for a completed tab switch.
            if items.contains(where: { $0.element != nil && $0.item.title != "Copilot Chat" }) {
                return newFrame(.buttons(text), items, anchor: node.rect)
            }
        }
        return .unavailable
    }

    // PowerPoint has two kinds of "Align Left". Resolve only the exact
    // Arrange menu path. The Home paragraph button would align the text.
    private func menuTarget(_ path: [String], enabled: Bool) -> AXUIElement? {
        guard host == .slides, path.first == "Arrange", !path.isEmpty, valid,
              let raw = attr(app, kAXMenuBarAttribute), CFGetTypeID(raw) == AXUIElementGetTypeID()
        else { return nil }
        var current = raw as! AXUIElement
        for label in path {
            guard valid else { return nil }
            let matches = entries(current).filter { title($0).replacingOccurrences(of: "…", with: "...") == label }
            guard matches.count == 1, let found = matches.first,
                  !enabled || (attr(found,kAXEnabledAttribute) as? Bool) != false else { return nil }
            current = found
        }
        return current
    }

    private func arrangePage(_ kind: OfficeOperation, anchor: CGRect?) -> OfficeReply {
        let choices: [(String,String,String)]
        let path: [String]
        let heading: String
        switch kind {
        case .arrange:
            choices = OfficeKeys.arrange
            path = ["Arrange"]
            heading = "Arrange"
        case .align:
            choices = OfficeKeys.align
            path = ["Arrange","Align or Distribute"]
            heading = "Align"
        case .group:
            choices = OfficeKeys.group
            path = ["Arrange"]
            heading = "Group"
        case .rotate:
            choices = OfficeKeys.rotate
            path = ["Arrange","Rotate or Flip"]
            heading = "Rotate"
        default: return .unavailable
        }
        // Office may create menu children lazily. If present, reflect the
        // enabled state and alignment mode. Always re-resolve on dispatch.
        let buttons = menuTarget(path,enabled:false).map(entries) ?? []
        let native = Dictionary(grouping:buttons) { title($0).replacingOccurrences(of:"…",with:"...") }
        let items = choices.map { key, name, image -> OfficeTargetItem in
            let operation: OfficeOperation
            if name == "Align" { operation = .align }
            else if name == "Rotate" { operation = .rotate }
            else { operation = .menuPath(path + [name]) }
            let title = name == "Align" ? "Align or Distribute" : name == "Rotate" ? "Rotate or Flip" : name
            let group = native[title] ?? []
            var item = OfficeItem(title:name,key:key,expandable:name == "Align" || name == "Rotate",image:image)
            if !buttons.isEmpty {
                item.enabled = group.count == 1 && (attr(group[0],kAXEnabledAttribute) as? Bool) != false
            }
            if case .align = kind, let e = group.first, ["A","O"].contains(key) {
                item.checked = !(attr(e,"AXMenuItemMarkChar") as? String ?? "").isEmpty
            }
            return OfficeTargetItem(item:item, element:nil, action:operation)
        }
        return newFrame(.menu(heading), items, anchor: anchor)
    }

    // An attached AXMenu can hold plain menu items, another native menu
    // or a container of gallery buttons (e.g. a custom slide theme).
    private func popupContents(_ root: AXUIElement, under parent: String) -> [OfficeTargetItem] {
        var result = [OfficeTargetItem]()
        let extended = host == .word || host == .slides
        var seen = [String:[AXUIElement]]()
        let tab = frames.compactMap { frame -> String? in
            if case .buttons(let name) = frame.page.layer { return name }
            return nil
        }.first ?? ""
        func add(_ n: RibbonNode, _ text: String, _ command: OfficeOperation, opens: Bool = false) {
            if seen[text]?.contains(where: { CFEqual($0, n.element) }) == true { return }
            seen[text,default:[]].append(n.element)
            result.append(row(n,text,command,opens:opens))
        }
        remaining = 600
        func walk(_ object: AXUIElement, _ depth: Int) {
            guard valid, depth < 12, remaining > 0 else { return }
            remaining -= 1
            let n = RibbonNode(object)
            let text = label(n)
            if host == .outlook && (buttons.contains(n.kind) || n.kind == "AXCell" || n.kind == "AXRow"),
               !text.isEmpty && !Self.allowedInCompose(text, parent:parent) { return }
            if n.kind == "AXComboBox" || (extended && focusRoles.contains(n.kind)) {
                if !text.isEmpty { add(n,text,.focus) }
                return
            }
            if n.kind == "AXMenuItem" {
                if !text.isEmpty && (n.nested.contains(where: { role($0) == "AXMenu" }) || officeShowsMenu(object)) {
                    add(n,text,.submenu,opens:true)
                    return
                }
                if n.nested.contains(where: {
                    let child = role($0)
                    return containers.contains(child) || buttons.contains(child) ||
                        (extended && (extraContainers.contains(child) || extraControls.contains(child) || focusRoles.contains(child)))
                }) {
                    for child in n.nested { walk(child, depth + 1) }
                    return
                }
            }
            let cell = (n.kind == "AXRow" || n.kind == "AXCell") && officeCanPress(n.element)
            if (buttons.contains(n.kind) || cell || (extended && extraControls.contains(n.kind))), !text.isEmpty {
                let more = n.kind == "AXSplitMenuButton" || offersPopup(n) ||
                    (extended && n.kind == "AXButton" && OfficeKeys.requiresMenu(host,tab,text))
                add(n,text,more ? .popup : .control,opens:more)
            } else if containers.contains(n.kind) ||
                        (extended && (extraContainers.contains(n.kind) || (text.isEmpty && n.kind == "AXButton"))) {
                for c in n.nested { walk(c, depth + 1) }
            }
        }
        for element in children(root) { walk(element, 0) }
        return result
    }

    private func popup(for e: AXUIElement) -> AXUIElement? {
        let menus = children(e).filter { ["AXMenu","AXPopover"].contains(role($0)) }
        return menus.count == 1 ? menus.first : nil
    }

    private func openPopup(_ source: AXUIElement, _ item: OfficeItem, originalRole: String?) -> OfficeReply {
        let current = RibbonNode(source)
        guard current.kind == originalRole, label(current) == item.title, !focusRoles.contains(current.kind)
        else { return .unavailable }
        // Never press the default half of a split button as a fallback.
        // That could paste, add a slide or apply the last color.
        let detail = attr(source, kAXHelpAttribute) as? String ?? ""
        let attached = children(source).filter { ["AXMenu","AXPopover"].contains(role($0)) }
        guard attached.count <= 1 else { return .unavailable }
        let existing = attached.first
        if existing == nil || (role(source) == "AXMenuItem" && existing.map({ children($0).isEmpty }) == true) {
            let result = performOfficeAction(source, kAXShowMenuAction as CFString)
            if result == .actionUnsupported || result == .notImplemented {
                guard OfficeKeys.permitsMenuPress(host, frames.last?.page.layer, item.title),
                      ["AXMenuButton","AXPopUpButton"].contains(current.kind), role(source) == current.kind,
                      !detail.localizedCaseInsensitiveContains("more options"),
                      (attr(source,kAXValueAttribute) as? Int) != nil,
                      performOfficeAction(source,kAXPressAction as CFString) == .success
                else { return .unavailable }
            } else if result != .success { return .unavailable }
        }
        for delay in [0, 12_000, 25_000, 50_000, 95_000, 160_000] {
            if delay > 0 { usleep(useconds_t(delay)) }
            guard valid else { return .unavailable }
            guard let menu = popup(for: source) else { continue }
            if existing == nil { opened = (source,menu) }
            let choices = popupContents(menu,under:item.title)
            if !choices.isEmpty {
                let reply = newFrame(.menu(item.title), choices, anchor: frameOf(menu) ?? item.rect,
                                popup: existing == nil ? menu : nil, owner: source)
                if case .page = reply { opened = nil }
                return reply
            }
        }
        return .unavailable
    }

    // A native menu can disappear while the user is reading its helper.
    // A later popup with the same label may belong to a different selection.
    private var menusStillAttached: Bool {
        for frame in frames {
            guard let owner = frame.owner else { continue }
            guard let original = frame.observedMenu, let now = popup(for: owner),
                  CFEqual(original,now), (attr(owner,kAXEnabledAttribute) as? Bool) != false
            else { return false }
        }
        return valid
    }

    private func close(_ frame: OfficeFrame) {
        guard let menu = frame.popup, let owner = frame.owner,
              let now = popup(for: owner), CFEqual(now,menu) else { return }
        _ = performOfficeAction(menu, kAXCancelAction as CFString)
    }
    private func closeMenus() {
        if let pending = opened, let current = popup(for: pending.source), CFEqual(current,pending.menu) {
            _ = performOfficeAction(current, kAXCancelAction as CFString)
        }
        opened = nil
        for frame in frames.reversed() where frame.popup != nil { close(frame) }
        frames.removeAll()
    }

    func perform(_ step: OfficeStep) -> OfficeReply {
        guard valid else { return .unavailable }
        switch step {
        case .start: return frames.isEmpty ? root() : .unavailable
        case .cancel:
            closeMenus()
            return .completed
        case .back:
            guard frames.count > 1, menusStillAttached, host != .outlook || isComposeWindow() else { return .unavailable }
            close(frames.removeLast())
            guard valid, let previous = frames.last else { return .unavailable }
            return .page(previous.page)
        case .choose(let index):
            guard let frame = frames.last, frame.targets.indices.contains(index), menusStillAttached else { return .unavailable }
            let entry = frame.targets[index]
            let item = entry.item
            guard item.enabled else { return .unavailable }
            // Before acting, reject a tab changed outside the navigator.
            var composeToolbar: AXUIElement?
            if host == .outlook {
                let parent: String?
                if case .menu(let text) = frame.page.layer { parent = text } else { parent = nil }
                guard let current = composeSurface(),
                      Self.allowedInCompose(item.title,parent:parent) else { return .unavailable }
                if case .toolbar(let toolbar) = current { composeToolbar = toolbar }
            }
            let singleToolbar = frames.first?.targets.contains(where: { if case .composeToolbar = $0.action { return true }; return false }) ?? false
            if singleToolbar {
                guard let original = frames.first?.targets.first?.element, let active = composeToolbar,
                      CFEqual(original,active) else { return .unavailable }
            }
            if !singleToolbar, let tabFrame = frames.dropFirst().first, case .buttons(let tab) = tabFrame.page.layer {
                guard let bar = ribbon(), children(bar).contains(where: {
                    let node = RibbonNode($0)
                    return node.isTab && node.text == tab && node.selected
                }) else { return .unavailable }
            }
            if let e = entry.element {
                if let expected = entry.originalRole, role(e) != expected { return .unavailable }
                if (attr(e,kAXEnabledAttribute) as? Bool) == false { return .unavailable }
            }
            switch entry.action {
            case .composeToolbar:
                guard let toolbar = composeToolbar else { return .unavailable }
                return newFrame(.buttons("Message"),commands("Message",toolbar,toolbar:true),anchor:frameOf(toolbar))
            case .tab:
                guard let e = entry.element else { return .unavailable }
                return openTab(e, item.title)
            case .arrange, .align, .rotate, .group:
                return arrangePage(entry.action, anchor: item.rect ?? frame.page.anchor)
            case .more:
                let heading: String
                if case .menu(let source) = frame.page.layer { heading = source } else { heading = "More" }
                return newFrame(.menu(heading), frame.overflow, anchor:frame.page.anchor)
            case .menuPath(let path):
                guard let target = menuTarget(path, enabled: true),
                      performOfficeAction(target,kAXPressAction as CFString) == .success
                else { return .unavailable }
                return .completed
            case .submenu:
                guard let e = entry.element, role(e) == "AXMenuItem",
                      label(RibbonNode(e)) == item.title else { return .unavailable }
                if let menu = popup(for:e), !children(menu).isEmpty {
                    return newFrame(.menu(item.title), popupContents(menu,under:item.title), anchor:frame.page.anchor,owner:e)
                }
                return openPopup(e,item,originalRole:entry.originalRole)
            case .popup:
                guard let e = entry.element else { return .unavailable }
                return openPopup(e,item,originalRole:entry.originalRole)
            case .focus:
                guard let e = entry.element else { return .unavailable }
                let current = RibbonNode(e)
                guard current.kind == entry.originalRole, focusRoles.contains(current.kind), label(current) == item.title,
                      setOfficeAttribute(e, kAXFocusedAttribute as CFString, kCFBooleanTrue) == .success
                else { return .unavailable }
                return .completed
            case .control:
                guard let e = entry.element else { return .unavailable }
                let current = RibbonNode(e)
                if case .buttons(let tab) = frame.page.layer, current.kind == "AXButton",
                   OfficeKeys.requiresMenu(host,tab,item.title) { return .unavailable }
                guard current.kind == entry.originalRole, !focusRoles.contains(current.kind),
                      current.kind != "AXSplitMenuButton", label(current) == item.title, !offersPopup(current),
                      performOfficeAction(e,kAXPressAction as CFString) == .success else { return .unavailable }
                return .completed
            }
        }
    }
}
