import AppKit

// An unordered window supplies appearance and a field editor without activating or displaying the app.
private final class ProbeWindow: NSWindow {
    var active = true
    override var isKeyWindow: Bool { active }
    override var isMainWindow: Bool { active }
}

private final class ProbePlate: NSView {
    weak var ring: NSView?
    override var isFlipped: Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        NSColor.windowBackgroundColor.setFill()
        dirtyRect.fill()
        // AppKit normally installs the focus ring in a window overlay after it orders the window on-screen.
        // Ask AppKit to paint that same mask and effect into the plate instead.
        if let view = ring, let context = NSGraphicsContext.current?.cgContext {
            let frame = convert(view.bounds, from: view)
            NSGraphicsContext.saveGraphicsState()
            context.translateBy(x: frame.minX, y: view.isFlipped ? frame.minY : frame.maxY)
            if !view.isFlipped { context.scaleBy(x: 1, y: -1) }
            NSFocusRingPlacement.only.set()
            if let cell = (view as? NSControl)?.cell {
                cell.drawFocusRingMask(withFrame: view.bounds, in: view)
            } else {
                view.drawFocusRingMask()
            }
            NSGraphicsContext.restoreGraphicsState()
        }
    }
}

private func descendants(_ view: NSView) -> [NSView] {
    [view] + view.subviews.flatMap(descendants)
}

func runLookProbe(_ args: [String]) -> Never {
    guard args.count == 5, let appearance = twinAppearance(args[2]), ["ltr", "rtl"].contains(args[3]) else {
        die("--look-probe takes control state light|dark|hc-light|hc-dark ltr|rtl output.png")
    }
    let (id, state, _, direction, path) = (args[0], args[1], args[2], args[3], args[4])
    let rtl = direction == "rtl"
    var options = TwinOptions()
    options.locale = rtl ? "ar" : "en"
    UserDefaults.standard.register(defaults: ["NSForceRightToLeftWritingDirection": rtl])
    let app = NSApplication.shared
    app.setActivationPolicy(.prohibited)
    app.appearance = appearance
    let gallery = Gallery(Catalog(options))
    let page = gallery.build()
    guard let view = gallery.probes[id] else { die("unknown look probe: \(id)") }
    page.frame.size = NSSize(width: 420, height: 240)
    let fitted = view.fittingSize
    view.removeFromSuperview()
    let plateHeight: CGFloat = id == "list" ? 480 : id == "due" ? 320 : 240
    let plate = ProbePlate(frame: NSRect(x: 0, y: 0, width: 420, height: plateHeight))
    let window = ProbeWindow(contentRect: plate.frame, styleMask: [.titled], backing: .buffered, defer: true)
    window.appearance = appearance
    window.contentView = plate
    plate.userInterfaceLayoutDirection = rtl ? .rightToLeft : .leftToRight
    let widths: [String: CGFloat] = ["field-name": 396, "field-window": 420, "field-free": 396, "search-files": 396, "area-notes": 396,
                                      "list": 396, "split": 396, "grouped-grid": 396, "icon-grid": 396,
                                      "sample-label": 396, "zoom": 200, "font": 160, "copies": 72]
    let heights: [String: CGFloat] = ["sample-label": 32, "list": 408, "split": 120, "scroll-bar": 80]
    let width = widths[id] ?? min(396, max(16, fitted.width))
    let height = heights[id] ?? min(192, max(16, fitted.height))
    let inset: CGFloat = id == "field-window" ? 0 : id == "popup-size" ? 40 : 12
    let topInset: CGFloat = id == "field-window" ? 0 : 12
    view.translatesAutoresizingMaskIntoConstraints = true
    plate.addSubview(view)
    view.frame = NSRect(x: rtl ? plate.bounds.width - width - inset : inset, y: topInset, width: width, height: height)
    // A lookup can be a composite (e.g. field + stepper); set each actual NSControl, not its container.
    let views = descendants(view)
    let controls = views.compactMap { $0 as? NSControl }
    for kid in views { kid.userInterfaceLayoutDirection = plate.userInterfaceLayoutDirection }
    for control in controls { control.cell?.userInterfaceLayoutDirection = plate.userInterfaceLayoutDirection }
    if id.hasPrefix("field-") || id == "search-files" || id == "font" || id == "copies" {
        (controls.first as? NSTextField)?.alignment = rtl ? .right : .left
    }
    if id == "area-notes", let editor = (view as? NSScrollView)?.documentView as? NSTextView {
        editor.alignment = rtl ? .right : .left
    }
    if state == "disabled" { controls.forEach { $0.isEnabled = false } }
    if state == "pressed" { controls.first?.cell?.isHighlighted = true }
    if let toggle = view as? NSSwitch { toggle.state = state == "selected" ? .on : .off }
    if id == "more" { (controls.first as? NSButton)?.state = state == "selected" ? .on : .off }
    plate.layoutSubtreeIfNeeded()
    if state == "selected" {
        if id == "page", controls.count >= 2 { (controls[0] as? NSButton)?.state = .off; (controls[1] as? NSButton)?.state = .on }
        if id != "more" && !(view is NSPopUpButton) { (view as? NSButton)?.state = .on }
        if let popup = view as? NSPopUpButton, !popup.pullsDown { popup.selectItem(at: 1) }
        (view as? NSSegmentedControl)?.setSelected(true, forSegment: 1)
        (view as? NSTabView)?.selectTabViewItem(at: 1)
        if let day = view as? NSDatePicker, id == "day" { day.dateValue.addTimeInterval(86400) }
        if let collection = views.compactMap({ $0 as? NSCollectionView }).first {
            collection.isSelectable = true
            collection.reloadData()
            if collection.numberOfSections > 0, collection.numberOfItems(inSection: 0) > 1 {
                collection.selectItems(at: [IndexPath(item: 1, section: 0)], scrollPosition: [])
            }
        }
        if let table = views.compactMap({ $0 as? NSTableView }).first {
            table.reloadData()
            if table.numberOfRows > 1 { table.selectRowIndexes(IndexSet(integer: 1), byExtendingSelection: false) }
        }
    }
    if let progress = view as? NSProgressIndicator, id == "progress" { progress.doubleValue = progress.maxValue * 0.6 }
    if id == "search-files" { (view as? NSSearchField)?.placeholderString = gallery.c.t("search-files") }
    if state == "focus" || state == "click-focus" || state == "inactive" {
        let responder = (view as? NSScrollView)?.documentView ?? controls.first ?? view
        window.makeFirstResponder(responder)
        if state != "inactive" {
            plate.ring = controls.first ?? view
            controls.first?.cell?.showsFirstResponder = true
        }
        if let editor = window.firstResponder as? NSTextView {
            editor.setSelectedRange(NSRange(location: editor.string.utf16.count, length: 0))
        }
    }
    if state == "inactive" {
        window.active = false
        NotificationCenter.default.post(name: NSWindow.didResignKeyNotification, object: window)
    }
    plate.layoutSubtreeIfNeeded()
    // Direct AppKit drawing into an in-process bitmap, never screen capture. No orderFront/show/activation/run loop.
    appearance.performAsCurrentDrawingAppearance {
        guard let rep = plate.bitmapImageRepForCachingDisplay(in: plate.bounds) else { die("cannot allocate look bitmap") }
        plate.cacheDisplay(in: plate.bounds, to: rep)
        guard let png = rep.representation(using: .png, properties: [:]) else { die("cannot encode look bitmap") }
        do { try png.write(to: URL(fileURLWithPath: path)) } catch { die("cannot write \(path): \(error)") }
        let scale = CGFloat(rep.pixelsWide) / plate.bounds.width
        let b = view.frame
        print("box \(Int(b.minX * scale)) \(Int(b.minY * scale)) \(Int(b.width * scale)) \(Int(b.height * scale))")
    }
    exit(0)
}
