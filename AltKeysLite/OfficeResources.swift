// Load metadata and artwork only from an installed Office resource bundle.
// Do not link its code, ship copies or persist menu text or document data.
import Cocoa

enum OfficeResources {
    static func bundle(_ host: OfficeHost) -> Bundle? {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: host.rawValue),
              Bundle(url: url)?.bundleIdentifier == host.rawValue,
              let resources = Bundle(url: url.appendingPathComponent("Contents/Frameworks/mso40ui.framework")),
              resources.bundleIdentifier == "com.microsoft.mso40ui" else { return nil }
        return resources
    }

    // Single writer on the serial Office worker.
    private static var indexes = [OfficeHost:Index]()
    static func index(for host: OfficeHost) -> Index {
        if let cached = indexes[host] { return cached }
        let result = Index(root: bundle(host)?.resourceURL)
        indexes[host] = result
        return result
    }

    struct Index {
        private var keys = [String:String]()
        private var images = [String:String]()
        private static let common = [
            "arrange":"ArrangeObjects", "align":"FlyoutAnchorAlign", "layout":"SlideLayout",
            "new slide":"NewSlide", "margins":"UxGalPageMargins", "orientation":"UxGalPageOrientation",
            "size":"GalPageSize", "rotate":"GalRotateObject", "group":"Group",
            "line and paragraph spacing":"LineSpacing", "line spacing":"LineSpacing",
            "paragraph spacing":"LineSpacing", "font color":"FontColorNoPreview",
            "numbering":"NumberedList", "bullets":"BulletedList", "paste":"Paste",
            "copy":"Copy", "cut":"Cut", "clear formatting":"ClearFormats",
            "left":"TextAlignLeft", "center":"TextAlignCenter", "right":"TextAlignRight",
            "paragraph alignment":"TextAlignLeft", "selection pane":"LaunchSelectionPane"
        ]

        init(root: URL?) {
            func list(_ name: String) -> [String:Any] {
                guard let file = root?.appendingPathComponent(name), let data = try? Data(contentsOf:file),
                      let dict = try? PropertyListSerialization.propertyList(from:data,format:nil) as? [String:Any]
                else { return [:] }
                return dict
            }
            let labels = list("en.lproj/tbbtn.strings") as? [String:String] ?? [:]
            let tips = list("en.lproj/tbkeytip.strings") as? [String:String] ?? [:]
            let names = list("tbnamex.strings") as? [String:String] ?? [:]
            let assets = list("TcidImages.plist")["Base"] as? [String:Any] ?? [:]
            var byKey = [String:Set<String>]()
            var byImage = [String:Set<String>]()
            for (id, text) in labels {
                let label = OfficeKeys.normalize(text.replacingOccurrences(of: "&&",with:"\u{1f}")
                    .replacingOccurrences(of:"&",with:"").replacingOccurrences(of:"\u{1f}",with:"&"))
                if let key = tips[id], !key.isEmpty { byKey[label, default: []].insert(key) }
                if let asset = names[id], assets[asset] != nil { byImage[label, default: []].insert(asset) }
            }
            for (label, codes) in byKey where codes.count == 1 { keys[label] = codes.first }
            for (label, options) in byImage where options.count == 1 { images[label] = options.first }
        }

        func key(_ label: String) -> String { keys[OfficeKeys.normalize(label)] ?? "" }
        func icon(_ label: String) -> String {
            let normalized = OfficeKeys.normalize(label)
            return Self.common[normalized] ?? images[normalized] ?? ""
        }
    }

    // Used when an installed Office bundle has no usable art for a button.
    // Match only static labels on the ribbon. The same wording inside a
    // menu can refer to a different operation, such as aligning objects.
    private static func ribbonSymbol(_ name: String) -> String? {
        switch name {
        case "3d models", "object": return "cube"
        case "action", "trigger": return "bolt"
        case "add": return "plus"
        case "add text", "insert caption": return "text.badge.plus"
        case "add-ins": return "puzzlepiece.extension"
        case "advanced symbol", "symbol": return "character"
        case "after": return "arrow.down.to.line"
        case "before": return "arrow.up.to.line"
        case "left": return "arrow.left.to.line"
        case "right": return "arrow.right.to.line"
        case "align": return "align.horizontal.center"
        case "align text", "center": return "text.aligncenter"
        case "align left": return "text.alignleft"
        case "align right": return "text.alignright"
        case "justify": return "text.justify"
        case "alt text", "comment", "comments", "show comments": return "text.bubble"
        case "always open read-only", "protect", "restrict permission", "lock aspect ratio": return "lock"
        case "always use subtitles", "subtitle settings": return "captions.bubble"
        case "animation painter", "format": return "paintbrush"
        case "animation pane", "reorder objects", "arrange", "arrange all": return "rectangle.stack"
        case "apply to all", "set as default": return "checkmark.rectangle"
        case "audio", "play narrations", "sound", "read aloud": return "speaker.wave.2"
        case "automatically", "duration", "use timings", "rehearse timings": return "clock"
        case "background styles", "colors", "themes", "variants", "page color", "quick styles": return "paintpalette"
        case "bibliography", "citations", "insert citation", "mark citation", "thesaurus", "immersive reader", "reading view": return "book"
        case "cut": return "scissors"
        case "breaks": return "text.insert"
        case "bring forward": return "square.2.layers.3d.top.filled"
        case "send backward": return "square.2.layers.3d.bottom.filled"
        case "cameo", "reset to cameo", "video": return "video"
        case "change case", "spelling", "spelling and grammar", "editor": return "textformat.abc"
        case "change provider", "switch modes", "compare": return "arrow.left.arrow.right"
        case "changes", "show changes", "tracking", "reviewing": return "doc.badge.ellipsis"
        case "character spacing", "width", "page width": return "arrow.left.and.right"
        case "chart": return "chart.bar"
        case "check accessibility": return "accessibility"
        case "clear formatting", "clear recording", "eraser": return "eraser"
        case "columns": return "rectangle.split.3x1"
        case "convert to smartart", "smartart": return "arrow.triangle.branch"
        case "copilot chat": return "bubble.left.and.bubble.right"
        case "copy", "multiple pages": return "doc.on.doc"
        case "cross-reference", "link", "links": return "link"
        case "custom show", "play from current slide", "from current slide", "show media controls": return "play.rectangle"
        case "date & time": return "calendar"
        case "decrease font size", "shrink font": return "textformat.size.smaller"
        case "decrease indent", "promote": return "decrease.indent"
        case "delete": return "trash"
        case "demote", "increase indent": return "increase.indent"
        case "design suggestions": return "lightbulb"
        case "dictate": return "mic"
        case "draft", "outline", "outline view", "normal", "one page": return "doc.plaintext"
        case "draw with trackpad": return "hand.draw"
        case "edit recipient list", "select recipients": return "person.2"
        case "edit shape": return "pencil"
        case "effect options", "text effects", "shape effects", "exit effects": return "sparkles"
        case "envelopes", "start mail merge", "finish & merge": return "envelope"
        case "equation", "ink to math": return "function"
        case "filter recipients": return "line.3.horizontal.decrease.circle"
        case "find recipient": return "person.crop.circle.badge.magnifyingglass"
        case "first": return "backward.end"
        case "last": return "forward.end"
        case "fit to window": return "arrow.up.left.and.arrow.down.right"
        case "focus", "screenshot": return "viewfinder"
        case "font", "fonts", "style", "styles", "text", "ink to text": return "textformat"
        case "font size": return "textformat.size"
        case "increase font size", "grow font": return "textformat.size.larger"
        case "font color", "text fill", "text outline", "wordart": return "textformat.alt"
        case "footer": return "rectangle.bottomthird.inset.filled"
        case "format pane", "styles pane", "selection pane": return "sidebar.right"
        case "from", "to", "line numbers", "page number", "slide number": return "number"
        case "from beginning", "play from start", "start", "preview": return "play.fill"
        case "gridlines", "guides", "slide sorter": return "grid"
        case "group", "merge shapes", "position": return "square.on.square"
        case "handout master", "notes master", "slide master": return "rectangle.stack.fill"
        case "header", "header & footer": return "rectangle.topthird.inset.filled"
        case "height": return "arrow.up.and.down"
        case "hide ink", "hide slide": return "eye.slash"
        case "hyphenation": return "textformat.abc.dottedunderline"
        case "icons": return "square.grid.2x2"
        case "ink to shape", "shapes": return "square.on.circle"
        case "insert endnote", "insert footnote", "insert index", "insert table of authorities", "insert table of figures", "insert merge field", "mark entry": return "text.append"
        case "interactive slide", "on mouse click": return "hand.tap"
        case "keep slides updated", "update index", "update labels", "update table": return "arrow.triangle.2.circlepath"
        case "labels": return "tag"
        case "language", "translate", "web layout": return "globe"
        case "lasso select": return "lasso"
        case "learn more": return "questionmark.circle"
        case "line and paragraph spacing", "line spacing", "paragraph spacing": return "arrow.up.and.down.text.horizontal"
        case "macros": return "chevron.left.forwardslash.chevron.right"
        case "mark all as read": return "checkmark.circle"
        case "media", "pictures", "picture": return "photo.on.rectangle"
        case "merge range": return "rectangle.and.pencil.and.ellipsis"
        case "multilevel list": return "list.number"
        case "navigation pane": return "sidebar.left"
        case "new comment": return "plus.bubble"
        case "new window": return "plus.rectangle.on.rectangle"
        case "next", "next footnote": return "chevron.right"
        case "notes", "notes page", "show notes": return "note.text"
        case "orientation": return "rotate.right"
        case "page borders", "shape outline": return "square.dashed"
        case "pages", "print layout", "size", "watermark": return "doc"
        case "path animation": return "point.topleft.down.curvedto.point.bottomright.up"
        case "presenter view", "set up slide show", "rehearse with coach": return "display"
        case "preview results": return "eye"
        case "previous": return "chevron.left"
        case "record": return "record.circle"
        case "reset": return "arrow.counterclockwise"
        case "rotate": return "rotate.right"
        case "ruler", "slide size": return "ruler"
        case "rules": return "checklist"
        case "section", "split": return "rectangle.split.1x2"
        case "shading", "shape fill": return "square.fill"
        case "show formatting marks": return "paragraphsign"
        case "show more items": return "ellipsis.circle"
        case "sort": return "arrow.up.arrow.down"
        case "strikethrough": return "strikethrough"
        case "subscript": return "textformat.subscript"
        case "superscript": return "textformat.superscript"
        case "switch windows": return "macwindow.on.rectangle"
        case "table": return "tablecells"
        case "table of contents": return "list.bullet"
        case "text box": return "textbox"
        case "text direction": return "text.alignleft"
        case "text highlight color": return "highlighter"
        case "word count": return "number.circle"
        case "wrap text": return "text.alignleft"
        case "zoom", "zoom to 100%": return "magnifyingglass"
        case "paste": return "doc.on.clipboard"
        default: return nil
        }
    }

    static func symbol(_ label: String, _ layer: OfficeLayer, _ expandable: Bool) -> String {
        let text = OfficeKeys.normalize(label)
        if case .buttons = layer, let name = ribbonSymbol(text) { return name }
        let symbols = ["align left":"align.horizontal.left", "align right":"align.horizontal.right",
                       "align top":"align.vertical.top", "align bottom":"align.vertical.bottom",
                       "align center":"align.horizontal.center", "align middle":"align.vertical.center",
                       "distribute horizontally":"arrow.left.and.right", "distribute vertically":"arrow.up.and.down",
                       "align selected objects":"square.on.square", "align to slide":"rectangle.inset.filled",
                       "bold":"bold","italic":"italic","underline":"underline","borders":"square.grid.3x3",
                       "new slide":"plus.rectangle", "layout":"rectangle.split.2x1","landscape":"rectangle",
                       "portrait":"rectangle.portrait","more choices":"ellipsis.circle",
                       "bullets":"list.bullet","numbering":"list.number", "margins":"rectangle.inset.filled",
                       "normal":"doc","narrow":"rectangle.compress.vertical","wide":"rectangle.expand.vertical",
                       "title slide":"textformat.size.larger","title and content":"rectangle.topthird.inset.filled",
                       "section header":"textformat","two content":"rectangle.split.2x1","comparison":"rectangle.split.2x2",
                       "title only":"textformat.alt","blank":"rectangle","picture with caption":"photo",
                       "content with caption":"text.below.photo","home":"house","insert":"plus.square","view":"eye",
                       "review":"text.bubble","design":"paintpalette","draw":"pencil.tip"]
        if let icon = symbols[text] { return icon }
        if case .menu(let name) = layer {
            let parent = OfficeKeys.normalize(name)
            if parent.contains("spacing") { return "arrow.up.and.down.text.horizontal" }
            if parent.contains("style") { return "textformat" }
            if parent.contains("case") { return "textformat.abc" }
            if parent.contains("font") { return "textformat" }
            if parent.contains("shapes") { return "square.on.circle" }
            if parent.contains("theme") { return "paintpalette" }
            if parent.contains("table") { return "tablecells" }
            if parent.contains("chart") { return "chart.bar" }
            if parent.contains("margin") || parent.contains("size") { return "doc" }
            if parent.contains("bullet") { return "list.bullet" }
            if parent.contains("color") { return "paintpalette" }
            if parent.contains("number") { return "list.number" }
            if parent.contains("layout") { return "rectangle.split.2x1" }
        }
        return expandable ? "menucard" : "square.dotted"
    }

    // Images and AppKit views stay on the main thread. Cache only identifiers,
    // never user-named gallery items, recent files, or the contents of a note.
    private static var cache = [String:NSImage]()
    private static var bundles = [OfficeHost:Bundle]()
    static func original(_ host: OfficeHost, _ identifier: String, dark: Bool) -> NSImage? {
        guard !identifier.isEmpty else { return nil }
        if bundles[host] == nil { bundles[host] = bundle(host) }
        guard let b = bundles[host] else { return nil }
        let variant = dark ? "normal_dark" : "normal"
        for size in ["M2.20x20","M2.16x16","M2.32x32","standard.20x20","standard.32x32",
                     "M2.en.16x16","standard.en.20x20","M2.24x24","M2.48x48","standard.18x18",
                     "standard.24x24","standard.45x45","standard.48x48"] {
            let name = "TcidAssets/" + identifier + "." + variant + "." + size
            if let img = b.image(forResource: NSImage.Name(name)), img.isValid { return img }
        }
        return nil
    }

    // Static command names for assets in the installed Office bundle. Generic
    // global labels such as Center, Format and Font can refer to other commands.
    private static let ribbonArtwork = [
        "3d models":"Insert3DModel", "add-ins":"GetAddins",
        "advanced symbol":"CharacterMap", "align":"FlyoutAnchorAlign",
        "align left":"ic_fluent_text_align_left", "align right":"ic_fluent_text_align_right",
        "alt text":"AltText", "always open read-only":"AlwaysOpenReadOnly",
        "animation painter":"AnimationPainter", "animation pane":"AnimationCustom",
        "apply to all":"TransitionApplyAll", "arrange":"ArrangeGallery",
        "arrange all":"ArrangeWindows", "audio":"PlayAudio",
        "bibliography":"InsertBibliography", "bold":"ic_fluent_text_bold",
        "borders":"Borders", "bring forward":"BringForward",
        "bullets":"ic_fluent_text_bullet_list", "cameo":"CameoFeatureIcon",
        "center":"ic_fluent_text_align_center", "change case":"ChangeCase",
        "character spacing":"TextSpacing", "chart":"Chart",
        "check accessibility":"AccessibilityChecker", "citations":"Citations",
        "clear formatting":"ic_fluent_text_clear_formatting", "clear recording":"ClearRecording",
        "colors":"UxGalColorSchemePicker", "columns":"Columns",
        "comment":"ic_fluent_comment_add", "comments":"CommentsPane",
        "compare":"CompareDocumentsFlyout", "copilot chat":"AskCopilotFluentColor",
        "copy":"Copy", "cross-reference":"CrossReference",
        "custom show":"FlyoutCustomSlideShow", "cut":"Cut",
        "date & time":"InsertDateTime", "decrease font size":"ShrinkFont",
        "decrease indent":"ic_fluent_text_indent_decrease", "demote":"ic_fluent_text_indent_increase",
        "design suggestions":"DesignSuggestions", "dictate":"ic_fluent_mic",
        "draw":"DrawMode", "edit recipient list":"MailMergeRecipients",
        "effect options":"FlyoutAnchorEffectOptions", "envelopes":"Envelope",
        "equation":"MathZone", "filter recipients":"MSWordMailMergeQueryOpt",
        "finish & merge":"FlyoutAnchorFinishMerge", "first":"FirstRecord",
        "focus":"FocusMode", "font":"FontCombo",
        "font color":"ic_fluent_text_color", "font size":"FontSizeCombo",
        "fonts":"UxGalFontSchemePicker", "footer":"LegoFooterGallery",
        "format":"ic_fluent_paint_brush", "format pane":"TogglePropertyPanel",
        "from beginning":"FromBeginning", "from current slide":"SlideshowFromCurrent",
        "gridlines":"Gridlines", "group":"Group",
        "grow font":"GrowFont", "guides":"Guides",
        "handout master":"ViewHandoutMaster", "header":"LegoHeaderGallery",
        "header & footer":"HeaderAndFooter", "hide slide":"HideSlide",
        "hyphenation":"Hyphenation", "icons":"InsertIcon",
        "immersive reader":"ReadingMode", "increase font size":"GrowFont",
        "increase indent":"ic_fluent_text_indent_increase", "insert citation":"InsertCitation",
        "insert endnote":"MSWordInsertEndnoteNow", "insert footnote":"Footnote",
        "insert index":"MSWordInsertIndex", "insert merge field":"InsertMergeField",
        "insert table of authorities":"MSWordInsertTableOfAuthorities", "insert table of figures":"MSWordInsertTableOfFigures",
        "interactive slide":"CreateInteractiveSlide", "italic":"ic_fluent_text_italic",
        "language":"Language", "lasso select":"JotLassoTool",
        "last":"LastRecord", "layout":"SlideLayout",
        "learn more":"ic_fluent_question_circle", "line and paragraph spacing":"LineSpacing",
        "line numbers":"FlyoutLineNumbers", "line spacing":"LineSpacing",
        "link":"ic_fluent_link", "links":"ic_fluent_link",
        "macros":"PlayMacro", "margins":"UxGalPageMargins",
        "mark all as read":"MarkAllAsRead", "mark citation":"MSWordMarkCitation",
        "mark entry":"MSWordMarkIndexEntry", "media":"InsertMedia",
        "merge shapes":"OartCombineShapes", "multilevel list":"UxGalWordOutlineNumbering",
        "multiple pages":"MultiplePages", "navigation pane":"ShowNavigationPane",
        "new comment":"ic_fluent_comment_add", "new slide":"NewSlide",
        "new window":"NewWindow", "next":"NextRecord",
        "next footnote":"MSWordGoToNextFootnote", "notes":"Notes",
        "notes master":"ViewNotesMaster", "numbering":"ic_fluent_text_number_list",
        "object":"InsertObject", "orientation":"UxGalPageOrientation",
        "outline":"OutlineView", "outline view":"OutlineView",
        "page borders":"BorderShadingDialog", "page color":"PageColor",
        "page number":"PageNumber", "page width":"PageWidth",
        "paragraph spacing":"UxGalWordParagraphSpacing", "paste":"ic_fluent_clipboard_paste",
        "picture":"InsertPictureFromFile", "pictures":"InsertPictureFromFile",
        "play from current slide":"SlideshowFromCurrent", "play from start":"FromBeginning",
        "position":"GalPicturePosition", "presenter view":"PresenterView",
        "preview":"AnimationPreview", "previous":"PreviousRecord",
        "promote":"ic_fluent_text_indent_decrease", "quick styles":"QuickStyles",
        "read aloud":"ic_fluent_read_aloud", "reading view":"ReadingMode",
        "rehearse timings":"RehearseTiming", "reorder objects":"ReorderObjects",
        "reset":"ResetSlideLayout", "reset to cameo":"ResetToCameo",
        "restrict permission":"Permissions", "rotate":"GalRotateObject",
        "ruler":"Ruler", "section":"PPTSections",
        "select recipients":"FlyoutAnchorSelectMailingList", "selection pane":"LaunchSelectionPane",
        "send backward":"SendBackward", "set as default":"WordQFSetAsDefault",
        "set up slide show":"SetUpShow", "shading":"FillColorSplitDropdown",
        "shape effects":"FlyoutAnchorEffects", "shape fill":"FlyoutAnchorFill",
        "shape outline":"LineColorSplitDropdown", "shapes":"AutoShapes",
        "show comments":"CommentsPane", "show formatting marks":"ic_fluent_text_paragraph",
        "show more items":"ic_fluent_more_horizontal", "show notes":"ShowNotes",
        "shrink font":"ShrinkFont", "size":"GalPageSize",
        "slide master":"SlideMaster", "slide number":"InsertSlideNumber",
        "slide sorter":"SlideSorterView", "sort":"ic_fluent_text_sort_ascending",
        "sound":"GalTransitionSound", "spelling":"ic_fluent_text_proofing_tools",
        "spelling and grammar":"ic_fluent_text_proofing_tools", "split":"Split",
        "start mail merge":"FlyoutAnchorStartMailMerge", "strikethrough":"ic_fluent_text_strikethrough",
        "styles":"UxGalWordQuickFormats", "styles pane":"StylesPane",
        "subscript":"ic_fluent_text_subscript", "subtitle settings":"SubtitleSettings",
        "superscript":"ic_fluent_text_superscript", "symbol":"CharacterMap",
        "table":"ic_fluent_table", "table of contents":"MSWordInsertTableOfContents",
        "text box":"Textbox", "text direction":"TextDirectionContext",
        "text effects":"TextEffects", "text fill":"TextFill",
        "text highlight color":"ic_fluent_highlight", "text outline":"TextOutline",
        "themes":"UxGalThemeGallery", "thesaurus":"ThesaurusRR",
        "tracking":"RevisionsTrackChanges", "translate":"Translate",
        "trigger":"FlyoutAnchorAnimationTrigger", "underline":"ic_fluent_text_underline",
        "variants":"ChunkThemeVariants", "video":"InsertMovieFromFile",
        "watermark":"Watermark", "web layout":"WebLayoutView",
        "wordart":"WordArt", "wrap text":"FlyoutAnchorTextWrap",
        "zoom":"Zoom"
    ]

    static func artworkID(_ host: OfficeHost, _ layer: OfficeLayer, _ row: OfficeItem) -> String {
        // Word Layout’s Left and Right are indent fields. The global icon
        // index would pick paragraph alignment for these two labels.
        if host == .word, case .buttons("Layout") = layer,
           ["left","right","before","after"].contains(OfficeKeys.normalize(row.caption)) { return "" }
        let name = OfficeKeys.normalize(row.caption)
        if case .buttons(let tab) = layer, host == .word || host == .slides {
            if host == .slides && name == "normal" && tab == "View" { return "NormalViewPPT" }
            if host == .slides && name == "record" && tab == "Slide Show" { return "Record" }
            if let id = ribbonArtwork[name] { return id }
        }
        if case .menu(let parent) = layer {
            switch OfficeKeys.normalize(parent) {
            case "line spacing","line and paragraph spacing":
                if let id = ["1.0":"SingleSpacing","1.5":"OneAndAHalfSpacing","2.0":"DoubleSpacing"][name] { return id }
            case "layout" where host == .slides:
                if let id = ["title slide":"TitleSlide","title only":"TitleOnly","blank":"Blank"][name] { return id }
            case "paragraph alignment":
                if let id = ["left":"ic_fluent_text_align_left","center":"ic_fluent_text_align_center",
                             "right":"ic_fluent_text_align_right"][name] { return id }
            default: break
            }
        }
        return row.image
    }

    static func image(_ host: OfficeHost, _ layer: OfficeLayer, _ row: OfficeItem, _ appearance: NSAppearance) -> NSImage {
        precondition(Thread.isMainThread)
        let dark = appearance.bestMatch(from:[.aqua,.darkAqua]) == .darkAqua
        let fallback = symbol(row.caption, layer, row.expandable)
        let artwork = artworkID(host, layer, row)
        let id = host.rawValue + (dark ? "/dark/" : "/light/") + artwork + "/" + fallback
        if let found = cache[id] { return found }
        let image = original(host, artwork, dark: dark)
            ?? NSImage(systemSymbolName:fallback, accessibilityDescription:nil)
            ?? NSImage(systemSymbolName:"circle.fill",accessibilityDescription:nil)!
        if cache.count < 512 { cache[id] = image }
        return image
    }
}
