import AppKit

final class TableDemo: NSObject, NSTableViewDataSource, NSTableViewDelegate {
    var data = [("Aster", "Flower"), ("Birch", "Tree"), ("Clover", "Plant"), ("Dahlia", "Flower"), ("Elm", "Tree")]
    let log: (String) -> Void
    init(_ log: @escaping (String) -> Void) { self.log = log }
    func numberOfRows(in tableView: NSTableView) -> Int { data.count }
    func tableView(_ tableView: NSTableView, viewFor column: NSTableColumn?, row: Int) -> NSView? {
        label(column?.identifier.rawValue == "Name" ? data[row].0 : data[row].1)
    }
    func tableViewSelectionDidChange(_ notification: Notification) {
        if let table = notification.object as? NSTableView, data.indices.contains(table.selectedRow) {
            log("Table → \(data[table.selectedRow].0)")
        }
    }
    func tableView(_ tableView: NSTableView, sortDescriptorsDidChange oldDescriptors: [NSSortDescriptor]) {
        guard let sort = tableView.sortDescriptors.first else { return }
        data.sort {
            let pair = sort.key == "Name" ? ($0.0, $1.0) : ($0.1, $1.1)
            let order = pair.0.localizedStandardCompare(pair.1)
            return sort.ascending ? order == .orderedAscending : order == .orderedDescending
        }
        tableView.reloadData(); log("Table → sorted by \(sort.key ?? "column")")
    }
    func tableView(_ tableView: NSTableView, rowActionsForRow row: Int, edge: NSTableView.RowActionEdge) -> [NSTableViewRowAction] {
        guard edge == .trailing else { return [] }
        return [NSTableViewRowAction(style: .destructive, title: "Remove") { [weak self, weak tableView] _, row in
            guard let self, self.data.indices.contains(row) else { return }
            self.log("Table → removed \(self.data.remove(at: row).0)"); tableView?.reloadData()
        }]
    }
}

final class OutlineNode: NSObject {
    let title: String
    let children: [OutlineNode]
    init(_ title: String, _ children: [OutlineNode] = []) { self.title = title; self.children = children }
}

final class OutlineDemo: NSObject, NSOutlineViewDataSource, NSOutlineViewDelegate {
    let root = OutlineNode("Root", [OutlineNode("Places", [OutlineNode("Europe", [OutlineNode("France"), OutlineNode("Italy")]), OutlineNode("Asia")]),
                                     OutlineNode("Favorites", [OutlineNode("Home"), OutlineNode("Library")])])
    let log: (String) -> Void
    init(_ log: @escaping (String) -> Void) { self.log = log }
    func outlineView(_ outlineView: NSOutlineView, numberOfChildrenOfItem item: Any?) -> Int { ((item as? OutlineNode) ?? root).children.count }
    func outlineView(_ outlineView: NSOutlineView, isItemExpandable item: Any) -> Bool { !(item as? OutlineNode ?? root).children.isEmpty }
    func outlineView(_ outlineView: NSOutlineView, child index: Int, ofItem item: Any?) -> Any { ((item as? OutlineNode) ?? root).children[index] }
    func outlineView(_ outlineView: NSOutlineView, isGroupItem item: Any) -> Bool { root.children.contains { $0 === item as? OutlineNode } }
    func outlineView(_ outlineView: NSOutlineView, viewFor tableColumn: NSTableColumn?, item: Any) -> NSView? { label((item as? OutlineNode)?.title ?? "") }
    func outlineViewSelectionDidChange(_ notification: Notification) {
        guard let view = notification.object as? NSOutlineView, let node = view.item(atRow: view.selectedRow) as? OutlineNode else { return }
        log("Outline → \(node.title)")
    }
}

final class BrowserDemo: NSObject, NSBrowserDelegate {
    let root = OutlineNode("Root", [OutlineNode("Projects", [OutlineNode("Design", [OutlineNode("Drafts"), OutlineNode("Final")]), OutlineNode("Research")]),
                                     OutlineNode("Library", [OutlineNode("Fonts"), OutlineNode("Images")]), OutlineNode("Archive")])
    func rootItem(for browser: NSBrowser) -> Any? { root }
    func browser(_ browser: NSBrowser, numberOfChildrenOfItem item: Any?) -> Int { ((item as? OutlineNode) ?? root).children.count }
    func browser(_ browser: NSBrowser, child index: Int, ofItem item: Any?) -> Any { ((item as? OutlineNode) ?? root).children[index] }
    func browser(_ browser: NSBrowser, isLeafItem item: Any?) -> Bool { ((item as? OutlineNode) ?? root).children.isEmpty }
    func browser(_ browser: NSBrowser, objectValueForItem item: Any?) -> Any? { (item as? OutlineNode)?.title }
}

final class Tile: NSCollectionViewItem {
    private let glyph = NSImageView()
    private let caption = label("", size: 10)
    override func loadView() {
        view = NSView(); view.wantsLayer = true; view.layer?.cornerRadius = 9
        glyph.imageScaling = .scaleProportionallyDown
        let column = stack([sized(glyph, 24, 24), caption], .vertical, spacing: 4); column.alignment = .centerX
        column.translatesAutoresizingMaskIntoConstraints = false; view.addSubview(column)
        NSLayoutConstraint.activate([column.centerXAnchor.constraint(equalTo: view.centerXAnchor), column.centerYAnchor.constraint(equalTo: view.centerYAnchor)])
    }
    func show(_ name: String, icon: String) {
        _ = view; glyph.image = NSImage(systemSymbolName: icon, accessibilityDescription: name)
        glyph.contentTintColor = .controlAccentColor; caption.stringValue = name; paint()
    }
    override var isSelected: Bool { didSet { paint() } }
    private func paint() { view.layer?.backgroundColor = (isSelected ? NSColor.controlAccentColor.withAlphaComponent(0.26) : NSColor.labelColor.withAlphaComponent(0.08)).cgColor }
}

final class CollectionDemo: NSObject, NSCollectionViewDataSource, NSCollectionViewDelegate {
    let entries = [("Files", "folder"), ("Images", "photo"), ("Music", "music.note"), ("Clips", "film"), ("Devices", "desktopcomputer"), ("Cloud", "cloud")]
    let log: (String) -> Void
    init(_ log: @escaping (String) -> Void) { self.log = log }
    func collectionView(_ collectionView: NSCollectionView, numberOfItemsInSection section: Int) -> Int { entries.count }
    func collectionView(_ collectionView: NSCollectionView, itemForRepresentedObjectAt indexPath: IndexPath) -> NSCollectionViewItem {
        let tile = collectionView.makeItem(withIdentifier: .init("tile"), for: indexPath) as! Tile
        let e = entries[indexPath.item]; tile.show(e.0, icon: e.1); return tile
    }
    func collectionView(_ collectionView: NSCollectionView, didSelectItemsAt indexPaths: Set<IndexPath>) {
        if let first = indexPaths.first { log("Collection → \(entries[first.item].0)") }
    }
}

func viewport(_ document: NSView, width: CGFloat, height: CGFloat, horizontal: Bool = false) -> NSScrollView {
    let scroll = NSScrollView(); scroll.borderType = .bezelBorder
    scroll.automaticallyAdjustsContentInsets = false; scroll.clipsToBounds = true
    scroll.contentView.clipsToBounds = true
    scroll.hasVerticalScroller = true; scroll.hasHorizontalScroller = horizontal
    scroll.documentView = document
    return sized(scroll, width, height)
}

let collectionsPage = Page("collections", "Lists, Tables, Outlines & Browsers", [
    ControlSpec("Table View", "NSTableView", "Compare sortable columns, alternating rows, and trailing swipe actions on a trackpad.", .partial("grid.byn / list.byn · no row actions")) { c in
        func table(_ title: String, _ style: NSTableView.Style) -> NSView {
            let t = NSTableView(frame: NSRect(x: 0, y: 0, width: 267, height: 140)); t.style = style;
            t.backgroundColor = .controlBackgroundColor; t.usesAlternatingRowBackgroundColors = style != .sourceList
            t.rowSizeStyle = .small; t.columnAutoresizingStyle = .uniformColumnAutoresizingStyle
            let model = c.retain(TableDemo(c.update)); t.dataSource = model; t.delegate = model
            for key in ["Name", "Kind"] {
                let column = NSTableColumn(identifier: .init(key)); column.title = key; column.width = 123
                column.sortDescriptorPrototype = NSSortDescriptor(key: key, ascending: true)
                t.addTableColumn(column)
            }
            let scroll = viewport(t, width: 267, height: 151)
            t.reloadData(); t.selectRowIndexes(IndexSet(integer: 1), byExtendingSelection: false)
            scroll.automaticallyAdjustsContentInsets = true
            scroll.scrollerStyle = .legacy
            c.afterLayout.append { t.scrollRowToVisible(0) }
            return sample(title, scroll)
        }
        return stack([stack([table("Inset", .inset), table("Full width", .fullWidth)]),
                      stack([table("Plain", .plain), table("Source list", .sourceList)])], .vertical)
    },
    ControlSpec("Outline View", "NSOutlineView", "Browse a nested hierarchy with collapsible branches and section headings.", .partial("grid.byn · grouped rows / disclosure")) { c in
        let t = NSOutlineView(frame: NSRect(x: 0, y: 0, width: 350, height: 152)); t.style = .inset; t.headerView = nil
        t.backgroundColor = .controlBackgroundColor
        let model = c.retain(OutlineDemo(c.update)); t.delegate = model; t.dataSource = model
        let col = NSTableColumn(identifier: .init("tree")); col.width = 320; t.addTableColumn(col); t.outlineTableColumn = col
        t.reloadData(); t.expandItem(model.root.children[0]); t.expandItem(model.root.children[1])
        return viewport(t, width: 350, height: 181)
    },
    ControlSpec("Collection View", "NSCollectionView", "Arrange visual items in an icon grid or a compositional layout.") { c in
        func collection(_ composition: Bool) -> NSView {
            let view = NSCollectionView(); view.backgroundColors = [.controlBackgroundColor]; view.isSelectable = true
            if composition {
                let size = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .absolute(62))
                let item = NSCollectionLayoutItem(layoutSize: size)
                item.contentInsets = NSDirectionalEdgeInsets(top: 4, leading: 4, bottom: 4, trailing: 4)
                let group = NSCollectionLayoutGroup.horizontal(layoutSize: size, subitem: item, count: 3)
                let layout = NSCollectionLayoutSection(group: group)
                layout.contentInsets = NSDirectionalEdgeInsets(top: 4, leading: 4, bottom: 4, trailing: 4)
                view.collectionViewLayout = NSCollectionViewCompositionalLayout(section: layout)
            } else {
                let grid = NSCollectionViewGridLayout(); grid.maximumNumberOfColumns = 3
                grid.minimumItemSize = NSSize(width: 72, height: 52); grid.maximumItemSize = NSSize(width: 84, height: 58)
                grid.minimumInteritemSpacing = 5; grid.minimumLineSpacing = 5
                grid.margins = NSEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)
                view.collectionViewLayout = grid
            }
            view.register(Tile.self, forItemWithIdentifier: .init("tile"))
            let model = c.retain(CollectionDemo(c.update)); view.dataSource = model; view.delegate = model
            let scroll = viewport(view, width: 267, height: 146)
            view.reloadData()
            return sample(composition ? "Compositional layout" : "Grid layout", scroll)
        }
        return stack([collection(false), collection(true)])
    },
    ControlSpec("Column Browser", "NSBrowser", "Drill down through multiple columns, as in Finder.") { c in
        let browser = NSBrowser(frame: NSRect(x: 0, y: 0, width: 544, height: 148))
        browser.minColumnWidth = 145; browser.maxVisibleColumns = 3
        browser.delegate = c.retain(BrowserDemo()); browser.takesTitleFromPreviousColumn = true
        browser.setTitle("Locations", ofColumn: 0)
        _ = c.wire(browser, "Browser") { c.update("Browser → \($0.path())") }
        browser.loadColumnZero(); _ = browser.setPath("/Projects/Design/Drafts")
        browser.isTitled = false
        return sized(browser, 544, 148)
    },
    ControlSpec("Image View", "NSImageView", "Present an image or symbol without introducing an editing surface.", .yes("image.byn / icon.byn")) { _ in
        let gradient = NSImage(size: NSSize(width: 62, height: 48), flipped: false) { rect in
            NSGradient(starting: .systemTeal, ending: .systemPurple)?.draw(in: rect, angle: 38); return true
        }
        var views = [("None", NSImageView.FrameStyle.none), ("Photo", .photo), ("Gray bezel", .grayBezel), ("Groove", .groove)].map { title, style in
            let view = NSImageView(image: gradient); view.imageFrameStyle = style; view.imageScaling = .scaleProportionallyDown
            return sample(title, sized(view, 80, 62))
        }
        if #available(macOS 12, *) {
            for (name, config) in [("Hierarchical", NSImage.SymbolConfiguration(hierarchicalColor: .systemBlue)),
                                   ("Palette", NSImage.SymbolConfiguration(paletteColors: [.systemOrange, .systemPurple]))] {
                let image = NSImage(systemSymbolName: "cloud.sun.fill", accessibilityDescription: name)?
                    .withSymbolConfiguration(NSImage.SymbolConfiguration(pointSize: 31, weight: .medium).applying(config))
                let view = NSImageView(); view.image = image
                views.append(sample(name, sized(view, 72, 62)))
            }
        }
        return stack(views, spacing: 12)
    }
])
