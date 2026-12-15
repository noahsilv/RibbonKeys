// Inert controls only. No AppKit, AX calls, Office connections or event posting.
let kAXIdentifierAttribute = "identifier", kAXShowMenuAction = "AXShowMenu"
struct OfficeResources {
    struct Index {
        func key(_ label:String) -> String { "" }
        func icon(_ label:String) -> String { "" }
    }
    static func index(for _:OfficeHost)->Index { Index() }
}
var testPages = [OfficePage]()
func renderOfficePage(_ page:OfficePage,host:OfficeHost,pid:pid_t,prefix:String,stamp:Date,typed:String,selected:Int?) {
    guard hints.matches(stamp,prefix),NSWorkspace.shared.frontmostApplication?.bundleIdentifier==host.rawValue,
          NSWorkspace.shared.frontmostApplication?.processIdentifier==pid else { return }
    hints.markVisible(stamp)
    testPages.append(page)
}
enum FakeOffice {
    static var enabled = false
    static var tabs = ["Home","Insert","Shape Format"]
    static var kinds = [String:String]()
    static var direct = [String]()
    static var wrapped = [String]()
    static var unframed = Set<String>()
    static var galleryButtons = 0
    static var oldPane = false
    static var partialReads = 0
    static var popupRoles = [String:String]()
    static var useGalleryContainer = false
    static var duplicateReference = false
    static var controls = ["Arrange","Layout","Align Left","Center","Line Spacing","New Slide","Bold"]
    static var disabled = ""
    static var tab = "Home"
    static var expanded = ""
    static var menuOpen = false
    static var newPopup = false
    static var staticHeaders = false
    static var writableHeaders = true
    static var disabledHeaders = false
    static var noHelp = false
    static var missingShow = false
    static var delayedPopup = false
    static var delayInProgress = false
    static var approveShow = true
    static var duplicate = false
    static var split = false
    static var composed = false
    static var hasHeaders = false
    static var plain = Set<String>()
    static var plainArrange = false
    static var visits = [String]()
    static var menu = ["First","Second","Third"]
    static var gallery = false
    static var nested = false
    static var windowID = "Test"
    static var bad = false

    static var state:String { controls.joined(separator:"|") }
    static func title(_ n:String)->String {
        if n=="group" || n == "galleryWrapper" || n.hasPrefix("gallery/") {return ""}
        return n.split(separator:"/",omittingEmptySubsequences:false).dropFirst().joined(separator:"/").components(separatedBy:"~copy~")[0]
    }
    static func role(_ n:String)->String {
        if n.hasPrefix("tab/") {return "AXRadioButton"}
        if n=="group" {return "AXTabGroup"}
        if n=="commandGallery" {return "AXGallery"}
        if n=="unnamedWrapper" {return "AXButton"}
        if n.hasPrefix("inline/") {return "AXButton"}
        if n.hasPrefix("control/"), let kind=kinds[title(n)] {return kind}
        if n=="toolbar" {return "AXToolbar"}
        if n=="ribbonpane" || n=="former" {return "AXScrollArea"}
        if n.hasPrefix("choice/"),let r=popupRoles[title(n)] {return r}
        if n=="galleryGroup" && useGalleryContainer {return "AXGallery"}
        if n.hasPrefix("menubar/") {return "AXMenuBarItem"}
        if n.hasPrefix("outerMenu") || n=="replacement" || n=="popup" || n=="submenu" {return "AXMenu"}
        if n.hasPrefix("item/") || n.hasPrefix("choice/") || n=="galleryWrapper" {return "AXMenuItem"}
        if n.hasPrefix("hdr/"){return staticHeaders ? "AXStaticText" : "AXTextField"}
        if n.hasPrefix("control/") && ((plainArrange && title(n)=="Arrange") || plain.contains(title(n))) {return "AXButton"}
        if n.hasPrefix("control/") {return ["Align Left","Center","Bold","Italic","Send","Send Later","Discard","Reply All"].contains(title(n)) ? "AXButton":"AXMenuButton"}
        if n.hasPrefix("gallery/") {return "AXButton"}
        if n=="workbook" {return "AXWindow"}
        if n=="grid" || n=="editor" {fatalError("entered user content")}
        return "AXGroup"
    }
    static func children(_ n:String)->[AXUIElement] {
        let names:[String]
        switch n {
        case "workbook":names=composed ? ["toolbar","hdr/To","hdr/Subject"]:["group","content"] + (hasHeaders ? ["hdr/To","hdr/Subject"]:[])
        case "toolbar":names=controls.map{"control/"+$0}
        case "group":names=(oldPane ? ["former","ribbonpane"]:["ribbonpane"])+direct.map{"control/"+$0}+tabs.map{"tab/"+$0}
        case "former":names=["control/Old button"]
        case "ribbonpane":
            if partialReads>0 && tab=="Home" {
                partialReads-=1
                return [AXUIElement(name:"control/Bold")]
            }
            var seen=Set<String>()
            var tmp=controls.enumerated().map{n,v in "control/"+v+(seen.insert(v).inserted ? "" : "~copy~"+String(n))}
            if duplicateReference, let first=tmp.first {tmp.append(first)}
            if !wrapped.isEmpty {tmp.append("unnamedWrapper")}
            if galleryButtons>0 {tmp.append("commandGallery")}
            names=tmp
        case "unnamedWrapper":names=wrapped.map{"control/"+$0}
        case "commandGallery":names=(0..<galleryButtons).map{"inline/Gallery item "+String($0+1)}
        case "menuBar":names=["menubar/Arrange"]
        case "menubar/Arrange":names=["outerMenu"]
        case "outerMenu":names=["item/Align or Distribute","item/Rotate or Flip"]+OfficeKeys.arrange.dropFirst(2).map{"item/"+$0.1}
        case "item/Align or Distribute":names=["outerMenu2"]
        case "item/Rotate or Flip":names=["outerMenu3"]
        case "outerMenu2":names=OfficeKeys.align.map{"item/"+$0.1}+(duplicate ? ["item/Align Left"]:[])
        case "outerMenu3":names=OfficeKeys.rotate.map{"item/"+$0.1}
        case "popup","replacement":names=gallery ? ["galleryWrapper"]:menu.map{"choice/"+$0}
        case "galleryWrapper":names=["galleryGroup"]
        case "galleryGroup":names=menu.map{(useGalleryContainer ? "choice/":"gallery/")+$0}
        case "choice/First":names=nested ? ["submenu"]:[]
        case "submenu":names=["choice/One","choice/Two"]
        default:names=n==expanded && menuOpen ? [newPopup ? "replacement" : "popup"]:[]
        }
        return names.map{AXUIElement(name:$0)}
    }
    static func attr(_ n:String, _ key:String)->Any? {
        if n=="grid" || n=="editor" { fatalError("editor access") }
        switch key {
        case "window":return [AXUIElement(name:"workbook")]
        case "bar":return AXUIElement(name:"menuBar")
        case "enabled":
            if disabledHeaders && n.hasPrefix("hdr/") {return false}
            return disabled.isEmpty || title(n) != disabled
        case "identifier":return windowID
        case "AXMenuItemMarkChar":return n=="item/Align Selected Objects" ? "✓" : ""
        case "description":
            if n=="group" { return "ribbon" }
            if n=="ribbonpane" {return tab + " Tab Commands"}
            if n=="former" {return "Mailings Tab Commands"}
            if n.hasPrefix("gallery/"){return String(n.dropFirst("gallery/".count))}
            if n.hasPrefix("hdr/"){return title(n)}
            return ""
        case "help":return split && !noHelp ? "For more options, press Control-Option-Shift-M." : ""
        case "value":
            if n.hasPrefix("hdr/"){fatalError("read a header value")}
            return n=="tab/"+tab ? 1 : 0
        default:return nil
        }
    }
    static func perform(_ n:String,_ action:String)->AXResult {
        visits.append(action+" "+n)
        if bad {return .cannotComplete}
        if n.hasPrefix("tab/") && action=="press" { tab=title(n) }
        else if action=="AXShowMenu" {
            if !approveShow {return .actionUnsupported}
            expanded=n;menuOpen = !delayedPopup;delayInProgress=delayedPopup
            if delayedPopup {OfficeRequest.current?.turn.cancellation.cancel()}
        } else if action=="cancel" {menuOpen=false}
        else if action=="press" && role(n)=="AXMenuButton" && !split {expanded=n;menuOpen=true}
        else if action=="press" {menuOpen=false}
        return .success
    }
}

func officeValueIsSettable(_ e:AXUIElement)->Bool {
    precondition(e.name.hasPrefix("hdr/"))
    return FakeOffice.writableHeaders
}
func officeCanPress(_ element:AXUIElement)->Bool { true }
func officeShowsMenu(_ element:AXUIElement)->Bool {
    !FakeOffice.split && !FakeOffice.missingShow && FakeOffice.plain.contains(FakeOffice.title(element.name))
}
