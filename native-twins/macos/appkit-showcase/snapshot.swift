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
                window.isReleasedWhenClosed = false; window.contentView = root; root.wantsLayer = true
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
                        graphics.cgContext.translateBy(x: 0, y: root.bounds.height)
                        graphics.cgContext.scaleBy(x: 1, y: -1)
                        root.layer?.render(in: graphics.cgContext)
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
