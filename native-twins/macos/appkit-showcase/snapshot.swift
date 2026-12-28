import AppKit

struct SnapshotError: LocalizedError {
    let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}

func checkOffscreenColorPanelReset() throws {
    let context = DemoContext(isSnapshot: true)
    let panel = NSColorPanel.shared
    let original = panel.color
    defer { context.reset(); panel.color = original }
    panel.color = .white
    var changes = 0
    context.bindColorPanel(panel) { _ in changes += 1 }
    panel.color = .red
    guard changes == 1 else { throw SnapshotError("shared color panel did not deliver its action") }
    context.reset()
    // This used to send an action to the released target. The panel is never ordered.
    panel.color = .blue
    guard changes == 1 else { throw SnapshotError("shared color panel kept its action after reset") }
}

// Check the actual layout in both the live shell and the image-only page.
func checkControlAlignment(in view: NSView) throws {
    if let row = view as? NSStackView, row.orientation == .horizontal {
        let samples = row.arrangedSubviews.compactMap { $0 as? CaptionedSample }
        let baselines = samples.map { sample in
            let caption = sample.caption
            let rect = row.convert(caption.alignmentRect(forFrame: caption.frame), from: sample)
            return row.isFlipped ? rect.minY + caption.firstBaselineOffsetFromTop
                                 : rect.maxY - caption.firstBaselineOffsetFromTop
        }
        if let first = baselines.first, baselines.contains(where: { abs($0 - first) > 0.5 }) {
            throw SnapshotError("misaligned captions: \(samples.map { $0.caption.stringValue })")
        }
    }
    if let picker = view as? NSDatePicker, picker.datePickerStyle != .clockAndCalendar {
        let native = NSDatePicker()
        native.datePickerStyle = picker.datePickerStyle; native.datePickerElements = picker.datePickerElements
        native.dateValue = picker.dateValue; native.controlSize = picker.controlSize
        let size = native.intrinsicContentSize
        let rect = picker.alignmentRect(forFrame: picker.frame)
        guard rect.width >= size.width + 8, abs(rect.height - size.height) <= 0.5 else {
            throw SnapshotError("date picker needs horizontal padding at native height: \(rect.size), native \(size)")
        }
    }
    for child in view.subviews { try checkControlAlignment(in: child) }
}

// The window is never ordered, activated, moved to a display, or read by a screen capture API.
func snapshots(to directory: URL) throws {
    let width: CGFloat = 900, inset: CGFloat = 20
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    var written = Set<String>()
    for (name, appearance) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
        let output = directory.appendingPathComponent(name, isDirectory: true)
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        for page in pages {
            try autoreleasepool {
                let context = DemoContext(isSnapshot: true); defer { context.reset() }
                let root = Canvas(frame: NSRect(x: 0, y: 0, width: width, height: 640))
                let window = NSWindow(contentRect: root.frame, styleMask: [.borderless], backing: .buffered, defer: false)
                window.isReleasedWhenClosed = false; window.contentView = root
                // Layer-backed scroll views and rulers can be blank in an unordered window
                // unless the ancestor is layer-backed and the layer tree is flushed before caching.
                root.wantsLayer = true
                window.appearance = NSAppearance(named: appearance)
                var outcome: Result<Void, Error> = .success(())
                window.effectiveAppearance.performAsCurrentDrawingAppearance {
                    outcome = Result {
                        let cards = cardList(page.controls, context: context)
                        let content = stack([pageHeading(page.title, page.controls), cards], .vertical, spacing: 15)
                        for v in content.arrangedSubviews { v.widthAnchor.constraint(equalTo: content.widthAnchor).isActive = true }
                        sized(content, width - 2 * inset)
                        context.configure(cards, state: ShowcaseState())
                        let height = ceil(content.fittingSize.height + 2 * inset)
                        window.setContentSize(NSSize(width: width, height: height))
                        pin(content, in: root, inset: inset)
                        root.layoutSubtreeIfNeeded(); context.afterLayout.forEach { $0() }
                        try checkControlAlignment(in: cards)
                        let bg = NSColor.windowBackgroundColor
                        root.layer?.backgroundColor = bg.cgColor
                        // Flush on-demand view layout for collections, field cells, and hosting views.
                        root.displayIfNeeded()
                        guard cards.arrangedSubviews.count == page.controls.count, !page.controls.isEmpty,
                              cards.arrangedSubviews.allSatisfy({ $0.frame.height >= 62 && $0.frame.width >= 600 }),
                              root.bounds.height > 180, root.bounds.width == width,
                              root.bounds.contains(root.convert(cards.bounds, from: cards)) else {
                            throw SnapshotError("invalid card layout for \(name)/\(page.id): \(root.bounds), expected height \(height); cards \(cards.arrangedSubviews.map(\.frame))")
                        }
                        guard let bitmap = root.bitmapImageRepForCachingDisplay(in: root.bounds) else {
                            throw SnapshotError("could not allocate bitmap for \(name)/\(page.id)")
                        }
                        guard let graphics = NSGraphicsContext(bitmapImageRep: bitmap) else {
                            throw SnapshotError("could not make context")
                        }
                        root.layer?.layoutIfNeeded()
                        CATransaction.flush()
                        func redraw(_ layer: CALayer) {
                            layer.displayIfNeeded(); layer.sublayers?.forEach(redraw)
                        }
                        if let layer = root.layer { redraw(layer) }
                        // Ask AppKit to capture its view drawing, not the layer tree's approximation.
                        root.cacheDisplay(in: root.bounds, to: bitmap)
                        // Some native materials clear alpha while drawing. Fill those holes only, without touching content.
                        graphics.cgContext.setBlendMode(.destinationOver)
                        graphics.cgContext.setFillColor(bg.cgColor)
                        graphics.cgContext.fill(root.bounds)
                        let corner = bitmap.colorAt(x: 5, y: 5)?.usingColorSpace(.deviceRGB)
                        let brightness = corner?.redComponent ?? -1
                        guard let corner, corner.alphaComponent == 1, name == "light" ? brightness > 0.8 : (0...0.25).contains(brightness) else {
                            throw SnapshotError("missing \(name) appearance for \(page.id)")
                        }
                        guard let data = bitmap.representation(using: .png, properties: [:]), data.count > 4_096 else {
                            throw SnapshotError("empty bitmap for \(name)/\(page.id)")
                        }
                        try data.write(to: output.appendingPathComponent("\(page.id).png"), options: .atomic)
                        guard written.insert("\(name)/\(page.id)").inserted else { throw SnapshotError("duplicate page: \(page.id)") }
                    }
                }
                try outcome.get()
            }
        }
    }
    guard written.count == 20 else { throw SnapshotError("expected 20 snapshots, wrote \(written.count)") }
    print("Wrote \(written.count) snapshots to \(directory.path)")
}
