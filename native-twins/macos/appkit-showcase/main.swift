import AppKit

final class FlippedView: NSView { override var isFlipped: Bool { true } }

final class Canvas: NSView {
    override var isFlipped: Bool { true }
    override var isOpaque: Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        NSColor.windowBackgroundColor.setFill(); dirtyRect.fill()
    }
}

func pageHeading(_ title: String, _ specs: [ControlSpec], subtitle: String? = nil) -> NSView {
    let name = label(title, size: 26, weight: .bold)
    let count = label(subtitle ?? "\(specs.count) controls  ·  Lawh: \(specs.filter { $0.lawh.hasEquivalent }.count) yes, \(specs.filter { !$0.lawh.hasEquivalent && !$0.lawh.missing }.count) partial",
                      size: 12, color: .secondaryLabelColor)
    return stack([name, count], .vertical, spacing: 4)
}

func cardList(_ specs: [ControlSpec], context: DemoContext) -> NSStackView {
    let views = specs.isEmpty ? [label("No controls match. Try another search or filter.", color: .secondaryLabelColor)] : specs.map { card($0, context: context) }
    let list = stack(views, .vertical, spacing: 12)
    for view in views { view.widthAnchor.constraint(equalTo: list.widthAnchor).isActive = true }
    return list
}

final class Item: NSObject {
    let title: String
    let page: Page?
    let children: [Item]
    init(_ title: String, page: Page? = nil, children: [Item] = []) {
        self.title = title; self.page = page; self.children = children
    }
}

final class Showcase: NSObject, NSApplicationDelegate, NSOutlineViewDataSource, NSOutlineViewDelegate, NSToolbarDelegate, NSSearchFieldDelegate {
    var window: NSWindow!
    private var split: NSSplitViewController!
    private var sidebar: NSSplitViewItem!
    private let tree = NSOutlineView()
    private let search = NSSearchField()
    private let header = NSView()
    private let detail = NSScrollView()
    private let status = label("Ready · interact with a control to see its action here", size: 11, color: .secondaryLabelColor)
    private let contrast = label("", size: 11, color: .secondaryLabelColor)
    private let accent = NSView()
    private var items: [Item] = []
    private var selected = pages[0]
    private var currentList: NSView?
    private var context: DemoContext?
    private var state = ShowcaseState()
    private var inactive: NSPanel?
    private var reloadingSidebar = false
    private var searching: Bool { !state.query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    private let toolbarIDs = ["appearance", "direction", "size", "disabled", "inactive", "filter"].map(NSToolbarItem.Identifier.init(rawValue:))

    func applicationDidFinishLaunching(_ notification: Notification) {
        setMenu(); prepareWindow()
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(self, selector: #selector(updateSystem), name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(updateSystem), name: NSColor.systemColorsDidChangeNotification, object: nil)
        window.center(); window.makeKeyAndOrderFront(nil); window.makeFirstResponder(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func prepareWindow() {
        state.rtl = NSApp.userInterfaceLayoutDirection == .rightToLeft
        let sideVC = NSViewController(); sideVC.view = makeSidebar()
        let detailVC = NSViewController(); detailVC.view = makeDetail()
        split = NSSplitViewController()
        sidebar = NSSplitViewItem(sidebarWithViewController: sideVC)
        sidebar.minimumThickness = 222; sidebar.maximumThickness = 280; sidebar.canCollapse = true
        sidebar.preferredThicknessFraction = 0.21
        split.addSplitViewItem(sidebar); split.addSplitViewItem(NSSplitViewItem(viewController: detailVC))
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1180, height: 780),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.contentViewController = split; window.title = "AppKit Showcase"; window.minSize = NSSize(width: 900, height: 600)
        let toolbar = NSToolbar(identifier: "appkit-showcase"); toolbar.delegate = self; toolbar.displayMode = .iconOnly
        window.toolbar = toolbar; window.toolbarStyle = .unified
        reloadSidebar(); showPage()
        updateSystem()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func checkOffscreenLayout() throws {
        prepareWindow()
        defer { context?.reset() }
        // A sidebar can resize up to 280 pt. Exercise the corresponding narrowest detail width.
        window.setContentSize(NSSize(width: 900, height: 600))
        split.splitView.setPosition(280, ofDividerAt: 0)
        for page in pages {
            selected = page; showPage()
            window.contentView?.layoutSubtreeIfNeeded()
            guard let list = currentList as? NSStackView, list.bounds.width > 560,
                  detail.bounds.height > 350, tree.numberOfRows == 13,
                  list.arrangedSubviews.count == page.controls.count,
                  detail.documentView?.frame.height ?? 0 >= list.frame.height else {
                throw SnapshotError("invalid live shell layout for \(page.id): list \(String(describing: currentList?.frame)), detail \(detail.frame), sidebar \(tree.numberOfRows) rows")
            }
            try checkControlAlignment(in: list)
        }
        state.query = "NSSearchField"; reloadSidebar(); showPage()
        guard tree.numberOfRows == 2, (currentList as? NSStackView)?.arrangedSubviews.count == 1,
              state.matches(textPage.controls[3]) else { throw SnapshotError("live search did not find NSSearchField") }
        state.query = "new:26 lawh:no"; reloadSidebar(); showPage()
        guard (currentList as? NSStackView)?.arrangedSubviews.count == pages.flatMap(\.controls).filter({ $0.new && $0.lawh.missing }).count else {
            throw SnapshotError("the live metadata search did not match the catalog")
        }
    }

    private func setMenu() {
        let main = NSMenu(), app = NSMenu(title: "AppKit Showcase"), edit = NSMenu(title: "Edit"), view = NSMenu(title: "View")
        for (title, menu) in [("AppKit Showcase", app), ("Edit", edit), ("View", view)] {
            let item = NSMenuItem(title: title, action: nil, keyEquivalent: ""); item.submenu = menu; main.addItem(item)
        }
        app.addItem(withTitle: "Quit AppKit Showcase", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        for (title, action, key) in [("Cut", "cut:", "x"), ("Copy", "copy:", "c"), ("Paste", "paste:", "v"), ("Select All", "selectAll:", "a"), ("Find in Editor", "performFindPanelAction:", "f")] {
            let item = edit.addItem(withTitle: title, action: Selector(action), keyEquivalent: key)
            if key == "f" { item.tag = NSTextFinder.Action.showFindInterface.rawValue }
        }
        let focus = view.addItem(withTitle: "Focus First Demo", action: #selector(focusFirst), keyEquivalent: "F"); focus.target = self
        NSApp.mainMenu = main
    }

    private func makeSidebar() -> NSView {
        let root = NSView(); search.placeholderString = "Search controls"; search.delegate = self
        search.toolTip = "Search names, classes, and uses. Try lawh:yes, lawh:no, lawh:partial, or new:26."
        search.sendsSearchStringImmediately = true
        tree.style = .sourceList; tree.headerView = nil; tree.delegate = self; tree.dataSource = self
        tree.rowSizeStyle = .custom; tree.rowHeight = 26
        let column = NSTableColumn(identifier: .init("categories")); tree.addTableColumn(column); tree.outlineTableColumn = column
        tree.columnAutoresizingStyle = .lastColumnOnlyAutoresizingStyle
        let scroll = NSScrollView(); scroll.drawsBackground = false; scroll.hasVerticalScroller = true; scroll.documentView = tree
        let settingsAppearance = NSButton(title: "Appearance…", target: self, action: #selector(openAppearance))
        let settingsContrast = NSButton(title: "Accessibility Display…", target: self, action: #selector(openContrast))
        settingsAppearance.controlSize = .small; settingsContrast.controlSize = .small
        accent.wantsLayer = true; accent.layer?.cornerRadius = 6
        let foot = stack([stack([sized(accent, 12, 12), settingsAppearance]), contrast, settingsContrast], .vertical, spacing: 5)
        for v in [search, scroll, foot] { v.translatesAutoresizingMaskIntoConstraints = false; root.addSubview(v) }
        NSLayoutConstraint.activate([
            search.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 12), search.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -12),
            search.topAnchor.constraint(equalTo: root.safeAreaLayoutGuide.topAnchor, constant: 9),
            scroll.leadingAnchor.constraint(equalTo: root.leadingAnchor), scroll.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            scroll.topAnchor.constraint(equalTo: search.bottomAnchor, constant: 9), scroll.bottomAnchor.constraint(equalTo: foot.topAnchor, constant: -9),
            foot.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 12), foot.bottomAnchor.constraint(equalTo: root.bottomAnchor, constant: -12)
        ])
        return root
    }

    private func makeDetail() -> NSView {
        let root = Canvas()
        detail.hasVerticalScroller = true; detail.drawsBackground = false
        let topLine = NSBox(); topLine.boxType = .separator
        let bottomLine = NSBox(); bottomLine.boxType = .separator
        status.lineBreakMode = .byTruncatingTail
        status.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        for v in [header, topLine, detail, bottomLine, status] { v.translatesAutoresizingMaskIntoConstraints = false; root.addSubview(v) }
        NSLayoutConstraint.activate([
            header.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 22), header.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -22),
            header.topAnchor.constraint(equalTo: root.safeAreaLayoutGuide.topAnchor, constant: 16),
            topLine.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 13), topLine.leadingAnchor.constraint(equalTo: root.leadingAnchor), topLine.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            detail.topAnchor.constraint(equalTo: topLine.bottomAnchor), detail.leadingAnchor.constraint(equalTo: root.leadingAnchor), detail.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            detail.bottomAnchor.constraint(equalTo: bottomLine.topAnchor), bottomLine.leadingAnchor.constraint(equalTo: root.leadingAnchor), bottomLine.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            status.topAnchor.constraint(equalTo: bottomLine.bottomAnchor, constant: 5), status.bottomAnchor.constraint(equalTo: root.bottomAnchor, constant: -6),
            status.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 17), status.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -17)
        ])
        return root
    }

    private func reloadSidebar() {
        reloadingSidebar = true; defer { reloadingSidebar = false }
        items = catalog.compactMap { group, pages in
            let filtered = pages.filter { !searching || $0.controls.contains(where: state.matches) }
            guard !filtered.isEmpty else { return nil }
            return Item(group, children: filtered.map { Item($0.sidebarTitle, page: $0) })
        }
        tree.reloadData(); for group in items { tree.expandItem(group) }
        if searching { tree.deselectAll(nil) }
        else if let item = items.flatMap(\.children).first(where: { $0.page?.id == selected.id }) {
            tree.selectRowIndexes(IndexSet(integer: tree.row(forItem: item)), byExtendingSelection: false)
        }
    }

    private func showPage() {
        context?.reset()
        let fresh = DemoContext { [weak self] event in self?.status.stringValue = event }
        context = fresh
        let specs = (searching ? pages.flatMap(\.controls) : selected.controls).filter(state.matches)
        let top = pageHeading(searching ? "Search Results" : selected.title, specs)
        header.subviews.forEach { $0.removeFromSuperview() }; pin(top, in: header)
        let list = cardList(specs, context: fresh); currentList = list
        let document = FlippedView(); document.translatesAutoresizingMaskIntoConstraints = false
        detail.documentView = document; pin(list, in: document, inset: 18)
        document.widthAnchor.constraint(equalTo: detail.contentView.widthAnchor).isActive = true
        fresh.configure(list, state: state)
        detail.layoutSubtreeIfNeeded(); fresh.afterLayout.forEach { $0() }
        detail.contentView.scroll(to: .zero); detail.reflectScrolledClipView(detail.contentView)
    }

    func controlTextDidChange(_ obj: Notification) {
        state.query = search.stringValue; reloadSidebar(); showPage()
    }
    func outlineView(_ outlineView: NSOutlineView, numberOfChildrenOfItem item: Any?) -> Int { ((item as? Item)?.children ?? items).count }
    func outlineView(_ outlineView: NSOutlineView, isItemExpandable item: Any) -> Bool { !((item as? Item)?.children.isEmpty ?? true) }
    func outlineView(_ outlineView: NSOutlineView, child index: Int, ofItem item: Any?) -> Any { ((item as? Item)?.children ?? items)[index] }
    func outlineView(_ outlineView: NSOutlineView, isGroupItem item: Any) -> Bool { (item as? Item)?.page == nil }
    func outlineView(_ outlineView: NSOutlineView, shouldSelectItem item: Any) -> Bool { (item as? Item)?.page != nil }
    func outlineView(_ outlineView: NSOutlineView, viewFor tableColumn: NSTableColumn?, item: Any) -> NSView? {
        guard let item = item as? Item else { return nil }
        let caption = label(item.title, size: item.page == nil ? 11 : 12, weight: item.page == nil ? .semibold : .regular)
        if item.page != nil { caption.lineBreakMode = .byTruncatingTail; caption.toolTip = item.page?.title }
        return caption
    }
    func outlineViewSelectionDidChange(_ notification: Notification) {
        guard !reloadingSidebar, let item = tree.item(atRow: tree.selectedRow) as? Item, let page = item.page else { return }
        selected = page
        if searching { search.stringValue = ""; state.query = ""; reloadSidebar() }
        showPage()
    }

    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] { [.toggleSidebar, .flexibleSpace] + toolbarIDs }
    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] { [.toggleSidebar, .flexibleSpace] + toolbarIDs }
    func toolbar(_ toolbar: NSToolbar, itemForItemIdentifier id: NSToolbarItem.Identifier, willBeInsertedIntoToolbar flag: Bool) -> NSToolbarItem? {
        let item = NSToolbarItem(itemIdentifier: id)
        let view: NSControl
        switch id.rawValue {
        case "appearance", "direction":
            let s = NSSegmentedControl(labels: id.rawValue == "appearance" ? ["System", "Light", "Dark"] : ["LTR", "RTL"],
                                       trackingMode: .selectOne, target: self, action: id.rawValue == "appearance" ? #selector(setAppearance(_:)) : #selector(setDirection(_:)))
            s.selectedSegment = id.rawValue == "direction" && state.rtl ? 1 : 0; view = s
        case "size", "filter":
            let pop = NSPopUpButton(frame: .zero, pullsDown: false)
            if id.rawValue == "size" {
                pop.addItems(withTitles: ["Size: Mini", "Size: Small", "Size: Regular", "Size: Large"])
                if #available(macOS 26, *) { pop.addItem(withTitle: "Size: Extra Large") }
                pop.selectItem(at: 2); pop.action = #selector(setSize(_:))
            } else {
                pop.addItems(withTitles: ["All controls", "Lawh: Yes", "Lawh: No", "New in 26"]); pop.action = #selector(setFilter(_:))
            }
            pop.target = self; view = pop
        case "disabled": view = NSButton(checkboxWithTitle: "Disabled", target: self, action: #selector(setDisabled(_:)))
        case "inactive": view = NSButton(title: "Simulate Inactive", target: self, action: #selector(simulateInactive))
        default: return nil
        }
        item.label = id.rawValue.capitalized; view.toolTip = item.label; item.view = view
        return item
    }

    @objc private func setAppearance(_ sender: NSSegmentedControl) {
        window.appearance = [nil, NSAppearance(named: .aqua), NSAppearance(named: .darkAqua)][sender.selectedSegment]
        updateSystem()
    }
    @objc private func setDirection(_ sender: NSSegmentedControl) {
        state.rtl = sender.selectedSegment == 1
        if let currentList { context?.configure(currentList, state: state) }
    }
    @objc private func setSize(_ sender: NSPopUpButton) {
        let index = sender.indexOfSelectedItem
        if #available(macOS 26, *), index == 4 { state.size = .extraLarge }
        else { state.size = [.mini, .small, .regular, .large][max(0, min(3, index))] }
        if let currentList { context?.configure(currentList, state: state) }
    }
    @objc private func setDisabled(_ sender: NSButton) {
        state.disabled = sender.state == .on
        if let currentList { context?.configure(currentList, state: state) }
    }
    @objc private func setFilter(_ sender: NSPopUpButton) { state.filter = sender.indexOfSelectedItem; reloadSidebar(); showPage() }
    @objc private func focusFirst() {
        func focus(_ view: NSView) -> Bool {
            if view.acceptsFirstResponder, view is NSControl || view is NSTextView, window.makeFirstResponder(view) { return true }
            return view.subviews.contains(where: focus)
        }
        _ = currentList.map(focus)
    }
    @objc private func simulateInactive() {
        if inactive?.isVisible == true { inactive?.close(); window.makeKey(); return }
        let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 230, height: 78), styleMask: [.titled, .closable, .utilityWindow], backing: .buffered, defer: false)
        panel.isReleasedWhenClosed = false; panel.title = "Inactive Window Preview"; panel.becomesKeyOnlyIfNeeded = false
        let close = NSButton(title: "Restore Focus", target: self, action: #selector(simulateInactive))
        pin(stack([label("The showcase is not key.", size: 12), close], .vertical, spacing: 5), in: panel.contentView!, inset: 12)
        panel.setFrameOrigin(NSPoint(x: window.frame.maxX - 255, y: window.frame.minY + 40))
        inactive = panel; panel.makeKeyAndOrderFront(nil)
    }
    @objc private func updateSystem() {
        contrast.stringValue = "Increased contrast: \(NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast ? "On" : "Off")"
        window?.effectiveAppearance.performAsCurrentDrawingAppearance { accent.layer?.backgroundColor = NSColor.controlAccentColor.cgColor }
    }
    @objc private func openAppearance() { openSettings("com.apple.Appearance-Settings.extension") }
    @objc private func openContrast() { openSettings("com.apple.Accessibility-Settings.extension?Display") }
    private func openSettings(_ target: String) {
        if let url = URL(string: "x-apple.systempreferences:\(target)") { NSWorkspace.shared.open(url) }
    }
}

let args = Array(CommandLine.arguments.dropFirst())
if args == ["--help"] {
    print("Usage: appkit-showcase [--locale ar | --snapshot <directory>]")
} else if args.count == 2, args[0] == "--snapshot" {
    _ = NSApplication.shared
    do {
        try checkOffscreenColorPanelReset()
        try Showcase().checkOffscreenLayout()
        try snapshots(to: URL(fileURLWithPath: args[1], isDirectory: true))
    }
    catch { fputs("appkit-showcase: \(error.localizedDescription)\n", stderr); exit(1) }
} else if args.isEmpty || args == ["--locale", "ar"] {
    if !args.isEmpty {
        UserDefaults.standard.set(true, forKey: "NSForceRightToLeftWritingDirection")
        UserDefaults.standard.set(["ar"], forKey: "AppleLanguages")
    }
    let app = NSApplication.shared; app.setActivationPolicy(.regular)
    let delegate = Showcase(); app.delegate = delegate
    withExtendedLifetime(delegate) { app.run() }
} else {
    fputs("Usage: appkit-showcase [--locale ar | --snapshot <directory>]\n", stderr); exit(2)
}
