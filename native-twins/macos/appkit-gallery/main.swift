// The AppKit twin of Lawh's controls gallery (demo/gallery, src/demos/gallery/gallery.byn): the same controls, sizes
// and texts, built the plain AppKit way (NSStackView, NSTextField, NSTextView, NSTableView, NSSplitView…). Flags:
// shared/twin.swift. Build: native-twins/macos/build.sh.
import AppKit

final class Flipped: NSView { override var isFlipped: Bool { true } }

/// The files of the two grids: by day in a table with group rows, and as icons.
final class Files: NSObject, NSTableViewDataSource, NSTableViewDelegate, NSCollectionViewDataSource {
    static let icon = NSUserInterfaceItemIdentifier("file")
    let c: Catalog
    /// A group row's title, or a file's name and kind.
    let rows: [[String]]
    let names: [String]

    init(_ c: Catalog) {
        self.c = c
        names = ["grid-file-report", "grid-file-notes", "grid-file-picture", "grid-file-archive"].map { c.t($0) }
        let kind = c.t("grid-detail")
        rows = [[c.t("grid-group-today")], [names[0], kind], [names[1], kind],
                [c.t("grid-group-yesterday")], [names[2], kind], [names[3], kind]]
    }

    func numberOfRows(in tableView: NSTableView) -> Int { rows.count }
    func tableView(_ tableView: NSTableView, isGroupRow row: Int) -> Bool { rows[row].count == 1 }
    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        guard let column = tableColumn else { return NSTextField(labelWithString: rows[row][0]) }
        return NSTextField(labelWithString: rows[row][column.identifier.rawValue == "name" ? 0 : 1])
    }

    func collectionView(_ view: NSCollectionView, numberOfItemsInSection section: Int) -> Int { names.count }
    func collectionView(_ view: NSCollectionView, itemForRepresentedObjectAt at: IndexPath) -> NSCollectionViewItem {
        let item = view.makeItem(withIdentifier: Files.icon, for: at)
        item.textField?.stringValue = names[at.item]
        return item
    }
}

/// An icon with the file's name under it.
final class FileItem: NSCollectionViewItem {
    override func loadView() {
        let picture = NSImageView(image: checkerboard())
        picture.setAccessibilityElement(false)
        let name = NSTextField(labelWithString: "")
        let stack = NSStackView(views: [picture, name])
        stack.orientation = .vertical
        textField = name
        view = stack
    }
}

/// The list's 20 rows, "Row N", and the buttons' action: the status bar shows the last event.
final class Gallery: NSObject, NSTableViewDataSource, NSTableViewDelegate {
    let c: Catalog
    let status: NSTextField
    let files: Files
    var probes: [String: NSView] = [:]

    init(_ c: Catalog) {
        self.c = c
        files = Files(c)
        status = NSTextField(labelWithString: c.t("status-ready"))
    }

    func numberOfRows(in tableView: NSTableView) -> Int { 20 }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        NSTextField(labelWithString: c.t("list-row", ["number": String(row + 1)]))
    }

    @objc func pressed(_ sender: Any?) { status.stringValue = c.t("status-event", ["event": "press"]) }

    func button(_ key: String) -> NSButton { word(c.t(key)) }

    func word(_ title: String) -> NSButton {
        let b = NSButton(title: title, target: self, action: #selector(pressed(_:)))
        b.bezelStyle = .rounded
        return b
    }

    func sheetButton() -> NSButton {
        let b = button("open-sheet")
        b.action = #selector(openSheet(_:))
        return b
    }

    /// A sheet of the window: a field, Cancel and the default button.
    @objc func openSheet(_ sender: NSButton) {
        guard let window = sender.window else { return }
        let field = NSTextField(string: "hello")
        field.setAccessibilityLabel(c.t("sheet-name"))
        field.widthAnchor.constraint(equalToConstant: 380).isActive = true
        let cancel = NSButton(title: kitWords[c.rtl ? "ar" : "en"]!["cancel"]!, target: self, action: #selector(closeSheet(_:)))
        cancel.keyEquivalent = "\u{1b}"
        let ok = NSButton(title: c.t("sheet-accept"), target: self, action: #selector(closeSheet(_:)))
        ok.keyEquivalent = "\r"
        let row = NSStackView(views: [cancel, ok])
        let body = NSStackView(views: [label("sheet-name"), field, row])
        body.orientation = .vertical
        body.alignment = .leading
        body.edgeInsets = NSEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
        row.trailingAnchor.constraint(equalTo: field.trailingAnchor).isActive = true
        body.userInterfaceLayoutDirection = c.rtl ? .rightToLeft : .leftToRight
        let sheet = NSWindow(contentRect: .zero, styleMask: [.titled], backing: .buffered, defer: false)
        sheet.contentView = body
        sheet.initialFirstResponder = field
        window.beginSheet(sheet)
    }

    func popoverButton() -> NSButton {
        let b = button("open-popover")
        b.action = #selector(openPopover(_:))
        return b
    }

    /// A popover at its button: a switch and a slider.
    var moreInside: NSView?

    @objc func turnMore(_ sender: NSButton) { moreInside?.isHidden = sender.state == .off }

    @objc func openPopover(_ sender: NSButton) {
        let toggle = NSSwitch()
        toggle.state = .on
        toggle.setAccessibilityLabel(c.t("toggle-preview"))
        let zoom = NSSlider(value: 0.5, minValue: 0, maxValue: 1, target: self, action: #selector(pressed(_:)))
        zoom.setAccessibilityLabel(c.t("zoom-name"))
        zoom.widthAnchor.constraint(equalToConstant: 200).isActive = true
        let body = NSStackView(views: [toggle, zoom])
        body.orientation = .vertical
        body.alignment = .leading
        body.edgeInsets = NSEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        body.userInterfaceLayoutDirection = c.rtl ? .rightToLeft : .leftToRight
        let holder = NSViewController()
        holder.view = body
        let popover = NSPopover()
        popover.behavior = .transient
        popover.contentViewController = holder
        popover.show(relativeTo: sender.bounds, of: sender, preferredEdge: .maxY)
        pressed(sender)
    }

    @objc func closeSheet(_ sender: NSButton) {
        guard let sheet = sender.window else { return }
        sheet.sheetParent?.endSheet(sheet)
        pressed(sender)
    }

    func label(_ key: String) -> NSTextField { NSTextField(labelWithString: c.t(key)) }

    func column(_ heading: String, _ views: [NSView]) -> NSStackView {
        let s = NSStackView(views: [label(heading)] + views)
        s.orientation = .vertical
        s.alignment = .leading
        s.spacing = 8
        return s
    }

    func fill(_ v: NSView, in s: NSStackView) {
        v.leadingAnchor.constraint(equalTo: s.leadingAnchor, constant: s.edgeInsets.left).isActive = true
        v.trailingAnchor.constraint(equalTo: s.trailingAnchor, constant: -s.edgeInsets.right).isActive = true
    }

    func build() -> NSView {
        let header = NSStackView(views: [label("heading"), button("switch-english"), button("switch-arabic"),
                                         button("switch-pseudo-long"), button("switch-pseudo-rtl")])
        header.spacing = 8

        let sample = NSTextField(wrappingLabelWithString: c.t("sample-label"))
        sample.preferredMaxLayoutWidth = 0
        let field = NSTextField(string: "hello")
        field.setAccessibilityLabel(c.t("field-name"))
        let search = NSSearchField()
        search.setAccessibilityLabel(c.t("search-files"))
        let areaScroll = NSTextView.scrollableTextView()
        let area = areaScroll.documentView as! NSTextView
        area.string = "line one\nline two"
        area.font = NSFont.systemFont(ofSize: NSFont.systemFontSize)
        area.setAccessibilityLabel(c.t("area-notes"))
        areaScroll.borderType = .bezelBorder
        areaScroll.heightAnchor.constraint(equalToConstant: 70).isActive = true
        let text = column("section-text", [sample, field, search, areaScroll])

        let wrap = NSButton(checkboxWithTitle: c.t("checkbox-wrap"), target: self, action: #selector(pressed(_:)))
        let choices = column("section-choices", [button("button-press"), wrap, word(kitWords[c.rtl ? "ar" : "en"]!["undo"]!)])

        let square = NSImageView(image: NSImage(size: NSSize(width: 16, height: 16), flipped: false) { r in
            NSColor.labelColor.setFill(); NSRect(x: 2, y: 2, width: 12, height: 12).fill(); return true })
        square.setAccessibilityLabel(c.t("icon-name"))
        let picture = NSImageView(image: checkerboard())
        picture.setAccessibilityLabel(c.t("image-name"))
        let canvas = NSView()
        canvas.wantsLayer = true
        canvas.layer!.backgroundColor = canvasFill.cgColor
        canvas.layer!.borderColor = canvasBorder.cgColor
        canvas.layer!.borderWidth = 1
        canvas.setAccessibilityElement(true)
        canvas.setAccessibilityRole(.image)
        canvas.setAccessibilityLabel(c.t("canvas-name"))
        canvas.widthAnchor.constraint(equalToConstant: 64).isActive = true
        canvas.heightAnchor.constraint(equalToConstant: 32).isActive = true
        let pictures = NSStackView(views: [square, picture, canvas])
        pictures.spacing = 8
        let media = column("section-media", [pictures])

        let table = NSTableView()
        table.addTableColumn(NSTableColumn(identifier: .init("row")))
        table.headerView = nil
        table.rowHeight = 20
        table.dataSource = self
        table.delegate = self
        table.setAccessibilityLabel(c.t("list-name"))
        let list = NSScrollView()
        list.documentView = table
        list.hasVerticalScroller = true
        list.heightAnchor.constraint(equalToConstant: 130).isActive = true
        let split = NSSplitView()
        split.isVertical = true
        split.dividerStyle = .thin
        split.addArrangedSubview(label("pane-first"))
        split.addArrangedSubview(label("pane-second"))
        split.heightAnchor.constraint(equalToConstant: 60).isActive = true
        let collections = column("section-collections", [list, split])

        let byDay = NSTableView()
        for (id, title, width) in [("name", "grid-name", 180.0), ("kind", "grid-kind", 120.0)] {
            let column = NSTableColumn(identifier: .init(id))
            column.title = c.t(title)
            column.width = width
            byDay.addTableColumn(column)
        }
        byDay.rowHeight = 22
        byDay.dataSource = files
        byDay.delegate = files
        byDay.setAccessibilityLabel(c.t("grouped-grid-name"))
        let byDayScroll = NSScrollView()
        byDayScroll.documentView = byDay
        byDayScroll.hasVerticalScroller = true
        byDayScroll.heightAnchor.constraint(equalToConstant: 160).isActive = true
        let flow = NSCollectionViewFlowLayout()
        flow.itemSize = NSSize(width: 100, height: 60)
        let icons = NSCollectionView()
        icons.collectionViewLayout = flow
        icons.register(FileItem.self, forItemWithIdentifier: Files.icon)
        icons.dataSource = files
        icons.setAccessibilityLabel(c.t("icon-grid-name"))
        let iconScroll = NSScrollView()
        iconScroll.documentView = icons
        iconScroll.hasVerticalScroller = true
        iconScroll.heightAnchor.constraint(equalToConstant: 160).isActive = true
        let grids = column("section-grids", [byDayScroll, iconScroll])

        let progress = NSProgressIndicator()
        progress.setAccessibilityLabel(c.t("progress-name"))
        progress.isIndeterminate = false
        progress.doubleValue = 0
        progress.widthAnchor.constraint(equalToConstant: 200).isActive = true
        let spinner = NSProgressIndicator()
        spinner.style = .spinning
        spinner.setAccessibilityLabel(c.t("spinner-name"))
        spinner.controlSize = .small
        spinner.startAnimation(nil)
        let bar = NSScroller()
        bar.widthAnchor.constraint(equalToConstant: 200).isActive = true
        bar.knobProportion = 0.3
        bar.isEnabled = true
        let feedback = column("section-feedback", [progress, spinner, bar])

        let edit = NSPopUpButton(frame: .zero, pullsDown: true)
        // A pull-down button shows its first item as its title.
        edit.addItems(withTitles: [c.t("open-menu"), c.t("open-menu")])
        edit.target = self
        edit.action = #selector(pressed(_:))
        let tip = button("open-tip"), dialog = button("open-dialog"), sheet = sheetButton(), popover = popoverButton()
        let overlays = column("section-overlays", [edit, tip, dialog, sheet, popover])

        let preview = NSSwitch()
        preview.state = .on
        preview.setAccessibilityLabel(c.t("toggle-preview"))
        let previewLine = NSStackView(views: [NSTextField(labelWithString: c.t("toggle-preview")), preview])
        let theme = NSSegmentedControl(labels: ["theme-light", "theme-dark", "theme-auto"].map { c.t($0) }, trackingMode: .selectOne,
                                       target: self, action: #selector(pressed(_:)))
        theme.selectedSegment = 0
        theme.segmentDistribution = .fillEqually
        theme.setAccessibilityLabel(c.t("theme-name"))
        let style = NSSegmentedControl(labels: ["style-bold", "style-italic", "style-underline"].map { c.t($0) }, trackingMode: .selectAny,
                                       target: self, action: #selector(pressed(_:)))
        style.segmentDistribution = .fillEqually
        style.setAccessibilityLabel(c.t("style-name"))
        let papers = ["page-letter", "page-a4"].map { NSButton(radioButtonWithTitle: c.t($0), target: self, action: #selector(pressed(_:))) }
        papers[0].state = .on
        let paper = NSStackView(views: papers)
        paper.orientation = .vertical
        paper.alignment = .leading
        paper.setAccessibilityElement(true)
        paper.setAccessibilityRole(.radioGroup)
        paper.setAccessibilityLabel(c.t("page-name"))
        let panes = NSTabView()
        for key in ["pane-general", "pane-advanced"] {
            let item = NSTabViewItem(identifier: key)
            item.label = c.t(key)
            panes.addTabViewItem(item)
        }
        panes.setAccessibilityLabel(c.t("pane-name"))
        panes.widthAnchor.constraint(equalToConstant: 240).isActive = true
        panes.heightAnchor.constraint(equalToConstant: 60).isActive = true
        let popupSize = NSPopUpButton(frame: .zero, pullsDown: false)
        popupSize.addItems(withTitles: ["size-small", "size-medium", "size-large"].map { c.t($0) })
        popupSize.target = self
        popupSize.action = #selector(pressed(_:))
        popupSize.setAccessibilityLabel(c.t("size-name"))
        // AppKit has no closable tab outside its window tabs; a tab view has the same roles.
        let documents = NSTabView()
        for key in ["document-report", "document-budget", "document-notes"] {
            let item = NSTabViewItem(identifier: key)
            item.label = c.t(key)
            documents.addTabViewItem(item)
        }
        documents.setAccessibilityLabel(c.t("documents-name"))
        documents.widthAnchor.constraint(equalToConstant: 320).isActive = true
        documents.heightAnchor.constraint(equalToConstant: 60).isActive = true
        let zoom = NSSlider(value: 0.5, minValue: 0, maxValue: 1, target: self, action: #selector(pressed(_:)))
        zoom.numberOfTickMarks = 5
        zoom.setAccessibilityLabel(c.t("zoom-name"))
        zoom.widthAnchor.constraint(equalToConstant: 200).isActive = true
        let copies = NSTextField(string: "1")
        let whole = NumberFormatter()
        whole.minimum = 1
        whole.maximum = 99
        copies.formatter = whole
        copies.integerValue = 1
        copies.widthAnchor.constraint(equalToConstant: 48).isActive = true
        copies.setAccessibilityLabel(c.t("copies-name"))
        let copiesArrows = NSStepper()
        copiesArrows.minValue = 1
        copiesArrows.maxValue = 99
        copiesArrows.integerValue = 1
        copiesArrows.setAccessibilityLabel(c.t("copies-name"))
        copiesArrows.target = copies
        copiesArrows.action = #selector(NSTextField.takeIntegerValueFrom(_:))
        let copiesLine = NSStackView(views: [copies, copiesArrows])
        copiesLine.spacing = 4
        let font = NSComboBox()
        font.addItems(withObjectValues: ["Courier", "Menlo", "Monaco"])
        font.stringValue = "Menlo"
        font.setAccessibilityLabel(c.t("font-name"))
        let disk = NSLevelIndicator()
        disk.levelIndicatorStyle = .continuousCapacity
        disk.maxValue = 100
        disk.warningValue = 70
        disk.criticalValue = 90
        disk.doubleValue = 80
        disk.setAccessibilityLabel(c.t("disk-name"))
        disk.widthAnchor.constraint(equalToConstant: 200).isActive = true
        let hiddenFiles = NSButton(checkboxWithTitle: c.t("hidden-files"), target: nil, action: nil)
        let triangle = NSButton(title: "", target: self, action: #selector(turnMore(_:)))
        triangle.setButtonType(.pushOnPushOff)
        triangle.bezelStyle = .disclosure
        triangle.state = .on
        triangle.setAccessibilityLabel(c.t("more-options"))
        let moreLine = NSStackView(views: [triangle, label("more-options")])
        moreLine.spacing = 4
        let inside = NSStackView(views: [hiddenFiles])
        inside.edgeInsets = NSEdgeInsets(top: 0, left: 20, bottom: 0, right: 0)
        moreInside = inside
        let day = NSDatePicker()
        day.datePickerStyle = .clockAndCalendar
        day.datePickerElements = .yearMonthDay
        day.dateValue = DateComponents(calendar: Calendar(identifier: .gregorian), year: 2026, month: 12, day: 24).date!
        day.setAccessibilityLabel(c.t("day-name"))
        let due = NSDatePicker()
        due.datePickerStyle = .textFieldAndStepper
        due.datePickerElements = .yearMonthDay
        due.dateValue = day.dateValue
        due.setAccessibilityLabel(c.t("due-name"))
        let alarm = NSDatePicker()
        alarm.datePickerStyle = .textFieldAndStepper
        alarm.datePickerElements = .hourMinute
        alarm.dateValue = Calendar.current.date(bySettingHour: 17, minute: 41, second: 0, of: day.dateValue)!
        alarm.setAccessibilityLabel(c.t("alarm-name"))
        let options = column("section-options", [previewLine, theme, style, paper, panes, popupSize, documents, zoom, copiesLine, font, disk, day, due, alarm, moreLine, inside])

        let sections = NSStackView(views: [text, choices, media, collections, grids, feedback, overlays, options])
        sections.orientation = .vertical
        sections.alignment = .leading
        sections.spacing = 24
        sections.edgeInsets = NSEdgeInsets(top: 0, left: 12, bottom: 12, right: 12)
        for s in [text, collections] { fill(s, in: sections) }
        for v in [sample, field, search, areaScroll] { fill(v, in: text) }
        for v in [list, split] { fill(v, in: collections) }
        sections.translatesAutoresizingMaskIntoConstraints = false
        let doc = Flipped()
        doc.translatesAutoresizingMaskIntoConstraints = false
        doc.addSubview(sections)
        let scroll = NSScrollView()
        scroll.documentView = doc
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = false
        NSLayoutConstraint.activate([
            sections.topAnchor.constraint(equalTo: doc.topAnchor), sections.bottomAnchor.constraint(equalTo: doc.bottomAnchor),
            sections.leadingAnchor.constraint(equalTo: doc.leadingAnchor),
            sections.trailingAnchor.constraint(equalTo: doc.trailingAnchor),
            doc.widthAnchor.constraint(equalTo: scroll.contentView.widthAnchor),
            doc.topAnchor.constraint(equalTo: scroll.contentView.topAnchor),
        ])

        let statusBar = NSStackView(views: [status])
        statusBar.edgeInsets = NSEdgeInsets(top: 2, left: 12, bottom: 2, right: 12)

        let page = NSStackView(views: [header, scroll, statusBar])
        page.orientation = .vertical
        page.alignment = .leading
        page.spacing = 8
        page.edgeInsets = NSEdgeInsets(top: 12, left: 0, bottom: 0, right: 0)
        header.edgeInsets = NSEdgeInsets(top: 0, left: 12, bottom: 0, right: 12)
        for v in [scroll, statusBar] { fill(v, in: page) }
        page.userInterfaceLayoutDirection = c.rtl ? .rightToLeft : .leftToRight
        probes = ["heading": header.arrangedSubviews[0], "sample-label": sample,
                  "switch-english": header.arrangedSubviews[1], "switch-arabic": header.arrangedSubviews[2],
                  "switch-pseudo-long": header.arrangedSubviews[3], "switch-pseudo-rtl": header.arrangedSubviews[4],
                  "command-undo": choices.arrangedSubviews[3],
                  "pane-first": split.arrangedSubviews[0], "pane-second": split.arrangedSubviews[1],
                  "field-name": field, "field-window": field, "field-free": field, "search-files": search, "area-notes": areaScroll,
                  "button-press": choices.arrangedSubviews[1], "checkbox-wrap": wrap,
                  "icon-name": square, "image-name": picture, "canvas-name": canvas,
                  "list": list, "split": split, "grouped-grid": byDayScroll, "icon-grid": iconScroll,
                  "progress": progress, "spinner": spinner, "scroll-bar": bar,
                  "toggle-preview": preview, "theme": theme, "style": style, "page": paper, "panes": panes,
                  "popup-size": popupSize, "documents": documents, "zoom": zoom, "copies": copiesLine, "font": font, "disk": disk,
                  "day": day, "due": due, "alarm": alarm, "more": moreLine, "hidden-files": hiddenFiles,
                  "open-menu": edit, "open-tip": tip, "open-dialog": dialog, "open-sheet": sheet, "open-popover": popover,
                  "status-text": status]
        return page
    }
}

if CommandLine.arguments.dropFirst().first == "--look-probe" {
    runLookProbe(Array(CommandLine.arguments.dropFirst(2)))
}
let options = TwinOptions.parse(CommandLine.arguments)
let catalog = Catalog(options)
let gallery = Gallery(catalog)
let host = TwinHost(options, title: catalog.t("window-title"), content: gallery.build())
host.run()
