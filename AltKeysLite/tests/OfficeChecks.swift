
func settle(_ amount: Double = 0.015) {
    let deadline=Date().addingTimeInterval(max(amount,1))
    RunLoop.main.run(until:Date().addingTimeInterval(amount))
    while officeNavigation?.flow.waiting==true && Date()<deadline {
        RunLoop.main.run(until:Date().addingTimeInterval(0.006))
    }
}
func letter(_ c:String) {
    guard let code = officeKeyNames.first(where:{$0.value==c})?.key else {fatalError("No key "+c)}
    check(feed(.keyDown,code),"key consumed "+c)
}
func fast(_ keys:String) {for c in keys {letter(String(c))}}
func begin(_ host:OfficeHost,_ tabs:[String],_ controls:[String]) {
    resetKeyboardState()
    calls=[]; testPages=[]
    FakeOffice.enabled=true;FakeOffice.approveShow=true;FakeOffice.split=false
    FakeOffice.menuOpen=false;FakeOffice.nested=false;FakeOffice.composed=false;FakeOffice.hasHeaders=false
    FakeOffice.newPopup=false;FakeOffice.staticHeaders=false
    FakeOffice.kinds=[:];FakeOffice.direct=[];FakeOffice.wrapped=[];FakeOffice.unframed=[]
    FakeOffice.galleryButtons=0;FakeOffice.duplicateReference=false
    FakeOffice.popupRoles=[:];FakeOffice.oldPane=false;FakeOffice.useGalleryContainer=false;FakeOffice.partialReads=0
    FakeOffice.writableHeaders=true;FakeOffice.disabledHeaders=false
    FakeOffice.noHelp=false;FakeOffice.missingShow=false
    FakeOffice.delayedPopup=false;FakeOffice.delayInProgress=false
    FakeOffice.expanded="";FakeOffice.disabled="";FakeOffice.duplicate=false;FakeOffice.gallery=false
    FakeOffice.menu=["First","Second","Third"];FakeOffice.bad=false
    FakeOffice.plain=[];FakeOffice.plainArrange=false
    FakeOffice.windowID="Test"
    FakeOffice.tabs=tabs;FakeOffice.tab=tabs.first ?? "";FakeOffice.controls=controls
    FakeOffice.visits=[]
    NSWorkspace.shared.frontmostApplication=FakeFront(bundleIdentifier:host.rawValue)
}
func done(_ press:String) {
    settle()
    check(!armed && FakeOffice.visits.filter{$0.hasPrefix("press ")}.last==press,
          "expected "+press+" got "+String(describing:FakeOffice.visits))
    check(!FakeOffice.visits.contains("press control/Align Left"),"object alignment never hits paragraph button")
    check(calls.isEmpty,"no Excel commands")
}
let pHome = ["Home","Insert","Draw","Design","Transitions","Animations","Slide Show","Record","Review","View","Shape Format","Picture Format"]
let pCommands = ["New Slide","Layout","Section","Arrange","Align Left","Center","Line Spacing","Bold"]
let alignByLetter=["L":"Align Left","C":"Align Center","R":"Align Right","T":"Align Top","M":"Align Middle","B":"Align Bottom","H":"Distribute Horizontally","V":"Distribute Vertically","A":"Align to Slide","O":"Align Selected Objects"]
for (key,name) in alignByLetter {
    begin(.slides,pHome,pCommands)
    FakeOffice.plainArrange=true
    optionTap();fast("HGA"+key);done("press item/"+name)
    check(FakeOffice.visits==["press item/"+name],"single alignment dispatch")
    begin(.slides,pHome,["Align"])
    optionTap();fast("JDAA"+key);done("press item/"+name)
    begin(.slides,pHome,["Align"])
    optionTap();fast("JPAA"+key);done("press item/"+name)
}
// Independent expectations. Reading the expected letters from the routing
// table would let a swapped layer command pass unnoticed.
let arrangeExpectations = [
    "HGR":"Bring to Front", "HGK":"Send to Back", "HGF":"Bring Forward", "HGB":"Send Backward",
    "HGG":"Group", "HGU":"Ungroup", "HGE":"Regroup", "HGP":"Selection Pane...",
    "HGOL":"Rotate Left 90°", "HGOR":"Rotate Right 90°", "HGOH":"Flip Horizontal",
    "HGOV":"Flip Vertical", "HGOM":"More Rotation Options...",
    "HGW":"Reorder Objects", "HGD":"Reorder Overlapping Objects"
]
for (sequence,command) in arrangeExpectations {
    begin(.slides,pHome,pCommands);optionTap();fast(sequence);done("press item/"+command)
    check(FakeOffice.visits == ["press item/"+command],"one exact command for "+sequence)
}
begin(.slides,pHome,pCommands);optionTap();fast("HGO");settle()
check(armed && testPages.last?.layer == .menu("Rotate") && FakeOffice.visits.isEmpty,"Rotate opens without acting")
letter("escape");settle()
check(armed && buffer=="HG","leave Rotate without changing the objects")
print("PASS Arrange layer order, grouping, rotation and Mac-specific choices against 15 independent expectations")
for (route, button, commands) in [("JDAG","Group",OfficeKeys.group),("JDAY","Rotate",OfficeKeys.rotate),
    ("JPAG","Group",OfficeKeys.group),("JPAY","Rotate",OfficeKeys.rotate)] {
    for (key,title,_) in commands {
        begin(.slides,pHome,[button]);optionTap();fast(route+key);done("press item/"+title)
    }
}
print("PASS PowerPoint 30 shape alignment paths, ordering, grouping and rotation. Exact native path on inert controls.")
let slideLists:[(String,String,[(String,String)])]=[
    ("Align Text","HAT",[("T","Top"),("M","Middle"),("B","Bottom"),("O","More Options…")]),
    ("Text Direction","HAX",[("H","Horizontal"),("R","Rotate all text 90°"),("O","Rotate all text 270°"),("S","Stacked"),("M","More Options…")]),
    ("Columns","HJ",[("O","One Column"),("T","Two Columns"),("H","Three Columns"),("M","More Columns…")]),
    ("Shape Fill","HSF",[("N","No Fill"),("M","More Fill Colors…"),("P","Picture…"),("G","Gradient"),("T","Texture")]),
    ("Shape Outline","HSO",[("N","No Outline"),("M","More Outline Colors…"),("W","Weight"),("K","Sketched"),("S","Dashes"),("R","Arrows")]),
    ("Line Spacing","HK",[("L","Line Spacing Options…")])
]
var slideChoices=0
for (name,path,choices) in slideLists {
    for (key,title) in choices {
        begin(.slides,pHome,slideLists.map{$0.0})
        FakeOffice.menu=choices.map{$0.1}
        optionTap();fast(path+key);done("press choice/"+title)
        check(FakeOffice.visits.first == "AXShowMenu control/"+name,"specific parent for "+path)
        slideChoices+=1
    }
}
print("PASS",slideChoices,"PowerPoint text, column, shape and spacing menu keys with inert leaf choices")
begin(.slides,pHome,pCommands);optionTap();fast("HGA");settle()
check(armed && testPages.last?.rows.count==10,"alignment menu")
check(testPages.last?.rows.filter{$0.checked}.map{$0.title}==["Align Selected Objects"],"current alignment mode")
settle(6.10)
check(armed && hints.isVisible(armedAt),"alignment list survives real six-second pause")
letter("escape");settle()
check(armed && buffer=="HG","one level up")
letter("A");settle()
letter("down");settle()
letter("enter");done("press item/Align Left")
begin(.slides,pHome,pCommands);FakeOffice.duplicate=true;optionTap();fast("HGAL");settle()
check(armed && testPages.last?.rows.first?.enabled==false && FakeOffice.visits.isEmpty,"ambiguous item disabled")
begin(.slides,pHome,pCommands);FakeOffice.disabled="Align Left";optionTap();fast("HGAL");settle()
check(armed && testPages.last?.rows.first?.enabled==false && FakeOffice.visits.isEmpty,"disabled alignment does nothing")
begin(.slides,pHome,pCommands);optionTap();fast("HGA");settle()
FakeOffice.tab="Insert";letter("L");settle()
check(!armed && FakeOffice.visits.isEmpty,"changed tab cannot invoke stale alignment")
begin(.slides,pHome,pCommands);optionTap();fast("HOI");settle()
check(calls.isEmpty && !FakeOffice.visits.contains("press AutoFit Selection"),"PowerPoint can never trigger AutoFit")
print("PASS paused HGA, Esc, arrows, Enter, disabled, ambiguous, changed tab and no Excel crossover")
let spacing = ["1.0","1.15","1.5","2.0","2.5","3.0","Line Spacing Options…","Add Space Before Paragraph","Remove Space After Paragraph"]
let layouts = ["Title Slide","Title and Content","Section Header","Two Content","Comparison","Title Only","Blank","Content with Caption","Picture with Caption"]
begin(.word,["Home","Layout"],["Line and Paragraph Spacing","Bold","Center"])
FakeOffice.menu=spacing
optionTap();fast("HK");settle()
check(testPages.last?.rows.map{$0.title} == spacing && armed && buffer=="HK","attached Word spacing list")
letter("5");done("press choice/1.5")
begin(.word,["Home","Layout"],["Margins","Orientation","Size","Align"])
FakeOffice.menu=["Portrait","Landscape"];FakeOffice.plain=["Orientation"]
optionTap();fast("POL");done("press choice/Landscape")
begin(.word,["Home","Layout"],["Margins"])
FakeOffice.gallery=true
FakeOffice.menu=["Normal\nTop: 1, Bottom: 1","Narrow\nTop: 0.5, Bottom: 0.5","Moderate\nTop: 1","Wide\nTop: 1","Mirrored\nTop: 1","Custom Margins","Custom Margins..."]
optionTap();fast("PM");settle()
check(testPages.last?.rows.prefix(5).map{$0.key}==["N","R","M","W","I"],"multiline gallery keys")
check(testPages.last?.rows[1].caption=="Narrow","label fits in one line")
letter("R");done("press gallery/Narrow\nTop: 0.5, Bottom: 0.5")
begin(.word,["Home","Layout"],["Center","Bold"]);optionTap();fast("HAC");done("press control/Center")
begin(.slides,pHome,pCommands)
FakeOffice.gallery=true;FakeOffice.menu=layouts
optionTap();fast("HL");settle()
check(testPages.last?.rows.map{$0.title} == layouts,"PowerPoint theme gallery "+String(describing:testPages.last?.rows.map{$0.title}))
if let nav=officeNavigation {
    let result=nav.flow.select(6)
    nav.transition(result)
} else { fatalError("expected an active gallery") }
done("press gallery/Blank")
begin(.word,["Home"],["Bullets"]);FakeOffice.nested=true
optionTap();fast("HU");settle();letter("F");settle()
check(testPages.last?.rows.map{$0.title}==["One","Two"],"native second level")
letter("O");done("press choice/One")
begin(.word,["Home"],["Bullets"]);FakeOffice.nested=true;optionTap();fast("HU");settle()
FakeOffice.disabled="First";letter("F");settle()
check(!armed && !FakeOffice.menuOpen && !FakeOffice.visits.contains("press choice/First"),"disabled submenu owner")
begin(.slides,pHome,pCommands)
FakeOffice.approveShow=false;FakeOffice.split=true
optionTap();fast("HI");settle()
check(!armed && FakeOffice.visits==["AXShowMenu control/New Slide"],"never default-press split button")
begin(.slides,pHome,pCommands)
FakeOffice.plain=["New Slide"];FakeOffice.approveShow=false;FakeOffice.split=true
optionTap();fast("HI");settle()
check(!armed && FakeOffice.visits==["AXShowMenu control/New Slide"],"split help on AXButton must never trigger its default")
begin(.word,["Home"],["Bold"]);optionTap();fast("H");settle()
FakeOffice.split=true;letter("1");settle()
check(!armed && FakeOffice.visits.isEmpty,"a control that becomes split must be reconsidered before pressing")
for (host,title,path) in [(OfficeHost.slides,"New Slide","HI"),(.word,"Paste","HV"),(.notes,"Paste","HV"),(.slides,"Shape Fill","HSF")] {
    for plain in [true,false] {
        begin(host,["Home"],[title])
        if plain { FakeOffice.plain = [title] }
        FakeOffice.missingShow=true;FakeOffice.approveShow=false;FakeOffice.noHelp=true
        optionTap();fast(path);settle()
        check(!armed && FakeOffice.visits==["AXShowMenu control/"+title],
              "no default action with absent help and numeric AXValue for "+title)
    }
}
begin(.word,["Home"],["Unknown Menu"])
FakeOffice.approveShow=false;FakeOffice.noHelp=true
optionTap();fast("HU");settle()
check(!armed && FakeOffice.visits==["AXShowMenu control/Unknown Menu"],"unknown menu is never pressed as fallback")
print("PASS press-only split button and a control that changed after rendering")
print("PASS unlabelled splits, numeric values, absent AXShowMenu and unknown commands never trigger a default")
begin(.word,["Home"],["Paste"]);FakeOffice.menu=[]
optionTap();fast("HV");settle()
check(!armed && !FakeOffice.menuOpen,"clean up owned empty menu")
begin(.word,["Home"],["Line and Paragraph Spacing"]);FakeOffice.menu=spacing
optionTap();fast("HK");settle()
FakeOffice.menuOpen=false;letter("5");settle()
check(!armed && !FakeOffice.visits.contains("press choice/1.5"),"closed popup invalidates the helper")
begin(.word,["Home"],["Line and Paragraph Spacing"]);FakeOffice.menu=spacing
optionTap();fast("HK");settle()
FakeOffice.newPopup=true;letter("5");settle()
check(!armed && FakeOffice.menuOpen && !FakeOffice.visits.contains("press choice/1.5") &&
      !FakeOffice.visits.contains("cancel replacement"),"replacement popup cannot be used or closed")
begin(.word,["Home"],["Bullets"]);FakeOffice.nested=true;optionTap();fast("HU");settle()
letter("F");settle();FakeOffice.disabled="First";letter("O");settle()
check(!armed && !FakeOffice.visits.contains("press choice/One"),"disabled parent after nested menu opens")
begin(.word,["Home"],["Change Case"]);FakeOffice.approveShow=false
FakeOffice.menu=["Sentence case.","lowercase","UPPERCASE","Capitalize Each Word","tOGGLE cASE"]
optionTap();fast("H7");settle()
check(armed && testPages.last?.rows.count==5 &&
    FakeOffice.visits == ["AXShowMenu control/Change Case","press control/Change Case"],
    "simple native menu with press only opens once")
begin(.word,["Home"],["Bullets"]);FakeOffice.plain=["Bullets"];FakeOffice.approveShow=false
optionTap();fast("HU");settle()
check(!armed && !FakeOffice.visits.contains("press control/Bullets"),"unknown action never invokes an ordinary button as fallback")
begin(.word,["Home"],["Line and Paragraph Spacing"]);FakeOffice.delayedPopup=true
optionTap();fast("HK");settle()
check(!armed && FakeOffice.delayInProgress && !FakeOffice.menuOpen,"canceled before native menu became attached")
FakeOffice.menuOpen=true;settle()
check(FakeOffice.visits==["AXShowMenu control/Line and Paragraph Spacing"] && FakeOffice.menuOpen,"a late unidentified menu is never clicked or closed")
print("PASS delayed native popup after cancellation is left untouched without sending Escape")
print("PASS menu ownership, replaced and closed popups, disabled parent, press-only and split fallback")
print("PASS Word spacing, Center, Layout, PowerPoint theme gallery, click, nested menu, unsupported split and empty menu")
begin(.notes,["Home","Insert","Draw","View"],["Paragraph Alignment","Tags","To\u{a0}Do"])
FakeOffice.menu=["Left","Center","Right"]
optionTap();fast("HP");settle();check(buffer=="HP" && testPages.last?.rows.count==3,"OneNote paragraph list")
letter("C");done("press choice/Center")
let unsafe=["Send","Send Later","Send/Receive","Send (⌘Return)","Schedule Send","Save as","Reply All",
            "Delete","Discard","Sign","Digitally sign message","New Email","Attach","Signature","Teams Meeting",
            "Encrypt","Forward","Move","Archive","Send/Receive Settings","OutlookDelayDelivery","SendDefault"]
for tabs in [["Home","View"],["Message"],["Message","Options"],["Message","Format Text","Home"]] {
    begin(.outlook,tabs,["Send","Bold","Italic"])
    FakeOffice.windowID="OutlookWindow"
    optionTap();settle();check(!armed && testPages.isEmpty,"reject inbox and reading surface")
}
begin(.outlook,["Message","Options"],["Bold","Italic","Send"])
FakeOffice.staticHeaders=true;FakeOffice.hasHeaders=true
optionTap();settle();check(!armed && testPages.isEmpty,"reject static To and Subject labels")
begin(.outlook,["Message","Options"],["Bold","Italic","Send"])
optionTap();settle();check(!armed && testPages.isEmpty,"tab labels without compose evidence")
for identity in ["Test","MessageComposeWindow"] {
    for disabled in [false,true] {
        begin(.outlook,[],["Bold","Italic","Send"])
        FakeOffice.windowID=identity;FakeOffice.composed=true
        FakeOffice.disabledHeaders=disabled;FakeOffice.writableHeaders=disabled
        optionTap();settle()
        check(!armed && testPages.isEmpty && FakeOffice.visits.isEmpty,"read-only or disabled mail headers")
    }
}
begin(.outlook,[],["Bold","Italic"]);FakeOffice.composed=true
optionTap();settle()
check(!armed && testPages.isEmpty,"format bar with unknown owner and no Send is insufficient")
begin(.outlook,["Message","Options"],["Bold","Italic","Send"])
FakeOffice.windowID="MessageComposeWindow"
optionTap();settle()
check(!armed && testPages.isEmpty,"compose ID and Send alone are insufficient")
begin(.outlook,[],["Bold","Italic"]);FakeOffice.composed=true;FakeOffice.windowID="MessageComposeWindow"
optionTap();fast("H1");done("press control/Bold")
print("PASS compose requires a settable enabled header and positive window evidence without reading message values")
begin(.outlook,["Message","Options"],unsafe+["Bold","Italic","Bullets"])
FakeOffice.hasHeaders=true
optionTap();fast("H");settle()
check(testPages.last?.rows.map{$0.title}==["Bold","Italic","Bullets"],"compose formatting allowlist")
letter("1");done("press control/Bold")
begin(.outlook,["Message","Options"],unsafe+["Bold","Italic","Bullets"])
FakeOffice.hasHeaders=true;FakeOffice.menu=unsafe+["None","Change List Level"]
optionTap();fast("HU");settle()
check(testPages.last?.rows.map{$0.title}==["None","Change List Level"],"nested compose allowlist")
FakeOffice.windowID="OutlookWindow";letter("N");settle()
check(!armed && !FakeOffice.visits.contains("press choice/None"),"reject compose-to-inbox change")
begin(.outlook,[],unsafe+["Bold","Italic"]);FakeOffice.composed=true
optionTap();fast("H2");done("press control/Italic")
print("PASS OneNote paragraph alignment, Outlook compose ribbon and toolbar, nested action filtering, inbox and reading rejection")

struct Inventory: Decodable {
    let visible:[String:[String:String]]
    let raw:[String:[String]]
}
let data = try JSONDecoder().decode(Inventory.self,from:Data(contentsOf:URL(fileURLWithPath:CommandLine.arguments[1])))
func traverse(_ page:OfficePage) {
    for (index,item) in page.rows.enumerated() {
        var flow=OfficeFlow()
        check(flow.accept(.page(page)) == .render, "load keyboard page")
        var result = OfficeEffect.ignore
        for c in item.key {result=flow.input(String(c))}
        check(result == .send(.choose(index)), "unambiguous pick "+item.key+" "+item.title)
    }
}
var total=0
for host in OfficeHost.allCases {
    let raw=data.raw[host.name] ?? []
    var ids=0
    for offset in stride(from:0,to:raw.count,by:16) {
        let entries=raw.dropFirst(offset).prefix(16).map{OfficeItem(title:$0,expandable:true)}
        let keys=OfficeKeys.assign(host,.menu("Control IDs"),entries)
        traverse(OfficePage(layer:.menu("Control IDs"),rows:keys,depth:0))
        ids += entries.count
    }
    let id=host == .word ? "word" : host == .slides ? "slides" : "notes"
    if host == .outlook { print(host.name,ids,"menu-like metadata IDs checked without invoking any mail actions");continue }
    let tabs=data.visible[id]!
    let roots=OfficeKeys.assign(host,.tabs,tabs.keys.sorted().map{OfficeItem(title:$0,expandable:true)})
    traverse(OfficePage(layer:.tabs,rows:roots,depth:0))
    var menus=0
    for root in roots {
        let controls=tabs[root.title]!.split(separator:"|").map(String.init)
        if controls.isEmpty { continue }
        begin(host,roots.map{$0.title},controls)
        optionTap();fast(root.key);settle()
        guard let page=testPages.last, case .buttons(let tabName)=page.layer, tabName==root.title else {
            fatalError("missing buttons for "+root.title)
        }
        check(page.rows.count==controls.count,"all visible menu buttons retained "+root.title)
        for item in page.rows {
            check(OfficeKeys.requiresMenu(host,root.title,item.title), "missing menu protection "+root.title+" "+item.title)
            begin(host,roots.map{$0.title},controls)
            optionTap();fast(root.key+item.key);settle()
            guard let submenu=testPages.last,case .menu(let name)=submenu.layer, name==item.title else {
                fatalError("could not open \(host.name) \(root.title) \(item.title) \(root.key+item.key) \(FakeOffice.visits)")
            }
            check(armed && submenu.rows.count>0,"menu is live")
            letter("escape");settle()
            check(armed && buffer==root.key && !FakeOffice.menuOpen,"back to toolbar "+item.title)
            menus+=1
        }
    }
    total+=menus
    print("PASS",host.name,roots.count,"captured tabs",menus,"captured menu positions opened and backed out with inert contents",ids,"metadata IDs checked for key collisions")
}
for count in [16,17,32,33,80,139,178,190,215] {
    begin(.word,["Home"],["Styles"])
    FakeOffice.gallery=true
    FakeOffice.menu=(1...count).map{"Style "+String($0)}
    optionTap();fast("HL");settle()
    var observed=[String]()
    while let page=testPages.last, armed {
        let next=page.rows.last?.title=="More choices"
        observed.append(contentsOf:page.rows.dropLast(next ? 1 : 0).map{$0.title})
        if !next {break}
        check(observed.count < count && page.rows.last?.key=="0","paging stays within the gallery")
        letter("0");settle()
    }
    check(observed==FakeOffice.menu,"all choices reachable in "+String(count)+"-item gallery")
    if count>16 {
        letter("escape");settle()
        check(armed && FakeOffice.menuOpen && testPages.last?.rows.last?.key=="0","back one gallery page")
        letter("0");settle()
    }
    guard let final=testPages.last?.rows.last?.key else {fatalError("missing last choice")}
    fast(final);done("press gallery/Style "+String(count))
}
print("PASS paged list boundaries and large galleries of up to 215 buttons, including the final choice")
let displays = [CGRect(x:0,y:24,width:1440,height:830),CGRect(x:-1280,y:-300,width:1280,height:800)]
let example = OfficeItem(title:"Overlap",rect:CGRect(x:-64,y:100,width:61,height:20))
let colliding = Array(repeating:example,count:5)
let badges=OfficePlacement.layout(colliding,keys:["A","B","C","D","ZAA"],screens:displays).badges
check(badges.count==5,"five available neighboring positions")
for (i,row) in badges.enumerated() {
    check(displays[1].contains(row.1) && !badges.prefix(i).contains { $0.1.intersects(row.1) },"badges on left monitor")
}
let mixed=OfficePlacement.layout(colliding+[example,OfficeItem(title:"Missing"),OfficeItem(title:"Offscreen",rect:CGRect(x:1550,y:250,width:20,height:20))],keys:["A","B","C","D","E","F","G","H"],screens:displays)
check(mixed.badges.map{$0.0} == ["A","B","C","D","E"] && mixed.list==[5,6,7],"only unplaced controls go in list")
check(OfficePlacement.layout([OfficeItem(title:"Hidden",rect:.null)],keys:["X"],screens:displays).list==[0],"hidden control uses text list")
print("PASS badge collision avoidance, secondary display, hidden controls and mixed list fallback")
let same=OfficeKeys.assign(.notes,.menu("styles"),Array(repeating:OfficeItem(title:"Duplicate title"),count:144))
traverse(OfficePage(layer:.menu("styles"),rows:same,depth:0))
check(Set(same.map{$0.key}).count==144,"duplicate strings have distinct codes")
begin(.slides,pHome,pCommands);optionTap();fast("J");settle()
check(armed && buffer=="J" && testPages.last?.layer == .tabs,"partial contextual tab")
letter("delete");settle()
check(armed && buffer=="","Backspace restores tabs")
fast("J");letter("escape");settle();check(armed && buffer=="","Escape clears partial")
letter("escape");settle();check(!armed,"Escape closes root")
begin(.word,["Home"],["Bold"]);optionTap();fast("H");settle()
check(!feed(.keyDown,0,[.maskCommand]) && !armed,"command shortcut not swallowed")
begin(.word,["Home"],["Bold"]);optionTap();fast("H");settle()
check(!feed(.flagsChanged,58,[.maskAlternate]) && !feed(.flagsChanged,58) && !armed,"second Option cancels")
for app in OfficeHost.allCases {
    begin(app,["Home"],["Bold"])
    check(!feed(.flagsChanged,58,[.maskAlternate]) && !feed(.keyDown,45,[.maskAlternate]) && !feed(.flagsChanged,58) && !armed,"Option+N passes")
    check(!feed(.keyDown,53) && !feed(.keyDown,36),"idle Escape and Return")
}
begin(.word,["Home"],["Bold"]);optionTap();fast("H1X");settle()
check(!armed && FakeOffice.visits.isEmpty,"early trailing text cancels a pending action")
begin(.slides,pHome,pCommands);optionTap();fast("HGAL");resetKeyboardState();settle()
check(FakeOffice.visits.isEmpty && !armed,"abandoned replies ignored")
check(total==178,"full captured menu count")
print("PASS",total,"visible menu positions, duplicate labels, cancellation, idle keys and quick typing")


// Start a fresh navigation turn for every control. Build expected target
// identities from the independent capture rather than the driver's rows.
// The fake backend can record a visit but contains no native Office calls.
func dispatchEveryRow(_ host:OfficeHost,_ tabs:[String],_ fields:[String],_ types:[String:String],
                      _ extra:Int,_ tabKey:String,_ page:OfficePage) {
    let pane=fields.filter{$0 != "Copilot Chat"}
    var seen=Set<String>()
    var expected=pane.enumerated().map { index,title in
        (title,types[title]!,"control/"+title+(seen.insert(title).inserted ? "" : "~copy~"+String(index)))
    }
    for n in 1..<(extra+1) {
        let title="Gallery item "+String(n)
        expected.append((title,"AXButton","inline/"+title))
    }
    expected.append(("Copilot Chat","AXButton","control/Copilot Chat"))
    check(page.rows.count==expected.count,"expected row identities")
    for (i,spec) in expected.enumerated() {
        let (title,kind,identity)=spec
        let row=page.rows[i]
        let label=host.name+" "+tabs[0]+" "+identity+" "+tabKey+row.key
        check(OfficeKeys.normalize(row.title)==OfficeKeys.normalize(title),"order "+label)
        begin(host,tabs,pane)
        FakeOffice.kinds=types;FakeOffice.direct=["Copilot Chat"]
        FakeOffice.galleryButtons=extra;FakeOffice.duplicateReference=true
        optionTap();fast(tabKey+row.key);settle()
        if ["AXComboBox","AXIncrementor","AXTextField"].contains(kind) {
            check(!armed && calls==["focus "+identity] && FakeOffice.visits.isEmpty,"focus "+label)
        } else if ["AXMenuButton","AXPopUpButton"].contains(kind) {
            let native=host == .slides && ((tabs[0]=="Home" && title=="Arrange") ||
                (tabs[0]=="Shape Format" && ["Align","Group","Rotate"].contains(title)))
            check(armed && officeNavigation?.flow.page?.layer == .menu(row.title) && calls.isEmpty &&
                  FakeOffice.visits==(native ? []:["AXShowMenu "+identity]),"menu "+label+" "+String(describing:FakeOffice.visits))
            letter("escape");settle()
            check(armed && buffer==tabKey && !FakeOffice.menuOpen,"back from "+label)
        } else {
            check(!armed && calls.isEmpty && FakeOffice.visits==["press "+identity],
                  "exact dispatch "+label+" "+String(describing:FakeOffice.visits))
        }
    }
}

// Every named position in the two real ribbon snapshots. Gallery counts
// are real, but gallery items use anonymous labels in this offline test.
let inventoryData=try Data(contentsOf:URL(fileURLWithPath:CommandLine.arguments[2]))
let observed=try JSONSerialization.jsonObject(with:inventoryData) as! [String:[String:[Any]]]
let roleCodes=["m":"AXMenuButton","b":"AXButton","c":"AXComboBox","t":"AXToggleButton",
               "k":"AXCheckBox","s":"AXIncrementor","e":"AXTextField","w":"AXSwitch","p":"AXPopUpButton"]
var countAll=0, galleryCount=0
for (label,tabs) in observed {
    let host:OfficeHost = label=="word" ? .word:.slides
    var n=0
    for (tab,record) in tabs {
        let groups=record[0] as! String
        let extra=record[1] as! Int
        var fields=[String](),types=[String:String]()
        for group in groups.split(separator:";") {
            let info=group.split(separator:"=",maxSplits:1)
            let kind=roleCodes[String(info[0])]!
            for cmd in info[1].split(separator:"|") {
                let name=String(cmd)
                fields.append(name);types[name]=kind
            }
        }
        let all=[tab]+tabs.keys.filter{$0 != tab}.sorted()
        begin(host,all,fields.filter{$0 != "Copilot Chat"})
        FakeOffice.kinds=types;FakeOffice.direct=["Copilot Chat"]
        FakeOffice.galleryButtons=extra
        FakeOffice.duplicateReference=true
        optionTap();settle()
        guard let key=testPages.last?.rows.first(where:{$0.title==tab})?.key else {fatalError("missing tab "+tab)}
        fast(key);settle()
        guard var page=testPages.last,page.layer == .buttons(tab) else {fatalError("no page "+tab)}
        let expected=fields+(0..<extra).map{"Gallery item "+String($0+1)}
        check(page.rows.map{OfficeKeys.normalize($0.title)}.sorted()==expected.map{OfficeKeys.normalize($0)}.sorted(),"all actual roles discovered "+label+" "+tab+" "+String(describing:page.rows.map{$0.title}))
        check(Set(page.rows.map{$0.key}).count==expected.count,"unique letters "+tab)
        // Re-run in reverse discovery order with some commands unavailable.
        // Distinct titles retain their letters. Duplicate names retain their key set.
        var reversedRows=Array(page.rows.reversed())
        for i in reversedRows.indices {
            reversedRows[i].key=""
            if i%3==1 {reversedRows[i].enabled=false}
        }
        let resorted=OfficeKeys.assign(host,page.layer,reversedRows)
        let rowIDs=page.rows.map{$0.title+"|"+$0.key}.sorted()
        check(rowIDs==resorted.map{$0.title+"|"+$0.key}.sorted(),"keys independent of exposure order and enabled state "+tab)
        let primary:[String:[String:String]]=[
            "Home":["font":"FF","font size":"FS","cut":"X","add-ins":"AP",
                    host == .slides ? "arrange":"line and paragraph spacing":host == .slides ? "G":"K"],
            "Insert":["chart":"C"],
            "Transitions":["duration":"E"],"Animations":["duration":"DU"],
            "Shape Format":["height":"H","width":"W","align":"AA"],
            "Layout":["left":"IL","right":"IR","before":"SB","after":"SA"],
            "Mailings":["record":"W"]]
        if host == .slides && tab=="Home" {
            check(page.rows.first{$0.title=="Section"}?.key=="T" && page.rows.first{$0.title=="Text Highlight Color"}?.key=="HT","no T/TC collision")
        }
        for (name,code) in primary[tab] ?? [:] {
            let actual=page.rows.first{OfficeKeys.normalize($0.title)==name}?.key
            check(actual==code,"expected "+name+" "+code+" with all controls on "+tab+" got "+(actual ?? "missing"))
        }
        page.depth=0
        traverse(page)
        check(FakeOffice.visits.isEmpty,"key choice alone does not dispatch")
        dispatchEveryRow(host,all,fields,types,extra,key,page)
        n+=expected.count;galleryCount+=extra
    }
    check(n==(host == .word ? 192:286),"named positions per host")
    print("PASS captured control routes",host.name,tabs.count,"tabs",n,"positions including simulated gallery choices")
    countAll+=n
}
check(countAll==478 && galleryCount==111,"snapshot totals")
print("PASS 478 named positions across 20 tabs, including 111 placeholder gallery choices")
print("PASS 478 fresh simulated Option paths reached their expected press, field focus or menu without native actions")
for (host,tab,name,kind,path) in [
    (OfficeHost.word,"Layout","Left:","AXIncrementor","PIL"),
    (.word,"Layout","Right:","AXStepper","PIR"),(.word,"Layout","Before:","AXTextField","PSB"),
    (.word,"Layout","After:","AXSpinButton","PSA"),(.word,"Mailings","Record:","AXTextField","MW"),
    (.slides,"Transitions","Duration:","AXIncrementor","KE"),(.slides,"Animations","Duration:","AXTextField","ADU"),
    (.slides,"Shape Format","Height:","AXIncrementor","JDH"),(.slides,"Shape Format","Width:","AXIncrementor","JDW")] {
    begin(host,[tab],[name]);FakeOffice.kinds=[name:kind]
    optionTap();fast(path);settle()
    check(!armed && calls == ["focus control/"+name] && FakeOffice.visits.isEmpty,"only focus "+path+" "+String(describing:calls))
}
begin(.word,["Home"],["Clipboard","Font:","Font Size:","Paragraph","Bold"])
FakeOffice.kinds=["Clipboard":"AXMenuButton","Paragraph":"AXMenuButton","Font:":"AXComboBox","Font Size:":"AXComboBox","Bold":"AXToggleButton"]
FakeOffice.wrapped=["Wrapped"];FakeOffice.kinds["Wrapped"]="AXCell"
FakeOffice.direct=["Copilot Chat"];FakeOffice.kinds["Copilot Chat"]="AXButton"
FakeOffice.unframed=["Wrapped"];FakeOffice.duplicateReference=true
optionTap();fast("H");settle()
let onHome=testPages.last!.rows
check(onHome.count==7 && onHome.filter{$0.title=="Wrapped" && $0.rect==nil}.count==1,"direct, wrapped, unpositioned and duplicate reference")
check(onHome.first{$0.title=="Clipboard"}?.key=="ZL" && onHome.first{$0.title=="Paragraph"}?.key=="ZP","collapsed groups")
check(onHome.first{$0.title=="Font"}?.key=="FF" && onHome.first{$0.title=="Font Size"}?.key=="FS","ordinary input tips")
letter("F");settle()
check(officeNavigation?.flow.visible.count == 2 && officeNavigation?.flow.typed=="F","partial tip keeps both eligible items")
letter("S");settle();check(calls==["focus control/Font Size:"],"focus by suffix")
begin(.word,["Home"],["Font"]);FakeOffice.kinds=["Font":"AXMenuButton"]
optionTap();fast("HZF");settle()
check(testPages.last?.layer == .menu("Font") && FakeOffice.visits==["AXShowMenu control/Font"],"true collapsed group tip")
begin(.slides,["Home","Chart Design","Format"],["Bold"]);optionTap();settle()
check(testPages.last?.rows.last?.key=="JA","chart format tab")
begin(.word,["Home","SmartArt Design","Format"],["Bold"]);optionTap();settle()
check(testPages.last?.rows.last?.key=="JO","SmartArt format tab")
let duplicates=OfficeKeys.assign(.word,.buttons("Home"),[OfficeItem(title:"Bold",enabled:false),OfficeItem(title:"Bold")])
check(duplicates[1].key=="1" && duplicates[0].key != "1","enabled duplicate gets familiar letter")
check(OfficeKeys.preferred(.word,.buttons("Design"),"Themes")=="TH" && OfficeKeys.preferred(.slides,.buttons("Design"),"Themes")=="H","host-specific design keys")
print("PASS focus-only inputs, collapsed Z groups, directly exposed buttons, wrappers, identity, contextual and partial keys")

// Verify action identity as well as key identity. No simulated click can
// change a value, press a split default or choose a same-named neighbor.
for (initial,replacement,path,name) in [
    ("AXButton","AXComboBox","1","Bold"),
    ("AXButton","AXSplitMenuButton","1","Bold"),
    ("AXButton","AXSwitch","1","Bold"),
    ("AXComboBox","AXButton","FS","Font Size"),
    ("AXMenuButton","AXButton","V","Paste"),
    ("AXMenuButton","AXTextField","V","Paste")] {
    begin(.word,["Home"],[name]);FakeOffice.kinds=[name:initial]
    optionTap();fast("H");settle()
    FakeOffice.kinds=[name:replacement]
    fast(path);settle()
    check(!armed && calls.isEmpty && FakeOffice.visits.isEmpty,"reject retyped "+name+" "+initial+" to "+replacement)
}
for (kind,name) in [("AXComboBox","Font Size"),("AXStepper","Height"),("AXSpinButton","Width"),
                    ("AXIncrementor","Before"),("AXTextField","After")] {
    begin(.word,["Home"],["Font"]);FakeOffice.kinds=["Font":"AXMenuButton"]
    FakeOffice.gallery=true;FakeOffice.useGalleryContainer=true
    FakeOffice.menu=[name];FakeOffice.popupRoles=[name:kind]
    optionTap();fast("HZF");settle()
    guard let page=testPages.last,page.layer == .menu("Font"),page.rows.count==1 else {fatalError("field in collapsed popup")}
    fast(page.rows[0].key);settle()
    check(!armed && calls==["focus choice/"+name] && FakeOffice.visits==["AXShowMenu control/Font"],"only focus nested "+kind)
}
for (name,kind) in [("Paste","AXButton"),("Any split","AXSplitMenuButton")] {
    begin(.word,["Home"],["Clipboard"]);FakeOffice.kinds=["Clipboard":"AXMenuButton"]
    FakeOffice.menu=[name];FakeOffice.popupRoles=[name:kind]
    optionTap();fast("HZL");settle()
    guard let page=testPages.last,page.layer == .menu("Clipboard"),page.rows.first?.expandable==true else {fatalError("split missing")}
    FakeOffice.missingShow=true;FakeOffice.noHelp=true;FakeOffice.approveShow=false
    fast(page.rows[0].key);settle()
    check(!armed && FakeOffice.visits.contains("AXShowMenu choice/"+name) && !FakeOffice.visits.contains(where:{$0.hasPrefix("press ")}),"never press a collapsed split control")
}
for title in ["Text Fill","Text Outline","Shape Fill","Shape Outline","show more items"] {
    begin(.slides,["Shape Format"],[title])
    FakeOffice.kinds=[title:"AXButton"];FakeOffice.approveShow=false;FakeOffice.noHelp=true
    optionTap();fast("JD");settle()
    guard let row=testPages.last?.rows.first(where:{$0.title==title}) else {fatalError("missing Shape Format menu")}
    fast(row.key);settle()
    check(!armed && FakeOffice.visits==["AXShowMenu control/"+title],"only request a menu "+title)
}
for host in [OfficeHost.word,.slides] {
    begin(host,["Home"],["Bold","Add-ins","Cut"])
    FakeOffice.kinds=["Bold":"AXToggleButton","Cut":"AXButton","Add-ins":"AXButton"]
    FakeOffice.oldPane=true
    optionTap();fast("H");settle()
    let page=testPages.last!
    check(!page.rows.contains{$0.title=="Old button"} && page.rows.first{$0.title=="Cut"}?.key=="X","skip earlier pane and keep Cut")
    fast("X");done("press control/Cut")
    begin(host,["Home"],["Cut","Add-ins"]);FakeOffice.disabled="Cut"
    FakeOffice.kinds=["Cut":"AXButton","Add-ins":"AXButton"]
    optionTap();fast("HX");settle()
    check(armed && FakeOffice.visits.isEmpty && testPages.last?.rows.first{$0.key=="X"}?.title=="Cut","disabled Cut keeps X")
}
begin(.word,["Layout","Home"],["Bold","Center"])
FakeOffice.partialReads=2
optionTap();fast("HAC");done("press control/Center")
check(FakeOffice.partialReads==0 && FakeOffice.visits==["press tab/Home","press control/Center"],"reject a changing tab until all groups are present")
for copy in 0..<3 {
    begin(.word,["References"],Array(repeating:"Update Table",count:3))
    FakeOffice.kinds=["Update Table":"AXButton"];FakeOffice.duplicateReference=true
    optionTap();fast("S");settle()
    let controls=testPages.last!.rows
    check(controls.count==3 && Set(controls.map{$0.key}).count==3,"identity for repeated labels")
    fast(controls[copy].key)
    done("press control/Update Table"+(copy==0 ? "" : "~copy~"+String(copy)))
}
begin(.slides,["Home"],["Arrange"]);FakeOffice.kinds=["Arrange":"AXTextField"]
optionTap();fast("HG");settle()
check(!armed && FakeOffice.visits.isEmpty && calls==["focus control/Arrange"],"role wins over Arrange label")
print("PASS role changes rejected, nested inputs focus only, stale panes skipped, split buttons protected and duplicate targets distinct")
