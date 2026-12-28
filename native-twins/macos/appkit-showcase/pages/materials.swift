import AppKit

final class ColorBackdrop: NSView {
    override func draw(_ dirtyRect: NSRect) {
        let clip = NSBezierPath(roundedRect: bounds, xRadius: 12, yRadius: 12)
        clip.addClip()
        NSGradient(colors: [.systemIndigo, .systemTeal, .systemOrange, .systemPink])?.draw(in: bounds, angle: 19)
        for (x, y, radius) in [(0.12, 0.2, 65.0), (0.49, 0.84, 58.0), (0.84, 0.35, 80.0)] {
            let r = CGRect(x: bounds.width * x - radius, y: bounds.height * y - radius, width: 2 * radius, height: 2 * radius)
            NSColor.white.withAlphaComponent(0.28).setFill(); NSBezierPath(ovalIn: r).fill()
        }
    }
}

func overBackdrop(_ content: NSView, height: CGFloat) -> NSView {
    let root = sized(ColorBackdrop(), 540, height)
    content.translatesAutoresizingMaskIntoConstraints = false; root.addSubview(content)
    NSLayoutConstraint.activate([content.centerXAnchor.constraint(equalTo: root.centerXAnchor), content.centerYAnchor.constraint(equalTo: root.centerYAnchor)])
    return root
}

@available(macOS 26, *)
func glass(_ text: String, style: NSGlassEffectView.Style = .regular, tint: NSColor? = nil) -> NSGlassEffectView {
    let surface = NSGlassEffectView(); surface.style = style; surface.tintColor = tint; surface.cornerRadius = 22
    let content = NSView(); let text = label(text, size: 13, weight: .semibold)
    text.translatesAutoresizingMaskIntoConstraints = false; content.addSubview(text)
    NSLayoutConstraint.activate([text.centerXAnchor.constraint(equalTo: content.centerXAnchor), text.centerYAnchor.constraint(equalTo: content.centerYAnchor)])
    surface.contentView = content
    return sized(surface, 130, 48)
}

// Unordered windows have no WindowServer glass backdrop. Keep the examples identifiable in PNGs.
private func glassPreview(_ title: String, tint: NSColor = .white) -> NSView {
    let view = pane(title, tint: tint, textColor: .black); view.fillColor = tint.withAlphaComponent(title == "Clear" ? 0.16 : 0.40)
    view.cornerRadius = 22
    return sized(view, 130, 48)
}

let materialsPage = Page("materials", "Materials, Vibrancy & Liquid Glass", [
    ControlSpec("Liquid Glass View", "NSGlassEffectView", "Place lightweight floating chrome above content. Compare regular, clear, and tinted glass.", new: true) { c in
        if #available(macOS 26, *) {
            let surfaces = [glass("Regular"), glass("Clear", style: .clear), glass("Tinted", tint: .systemPurple.withAlphaComponent(0.38))]
            if c.isSnapshot {
                return sample("Static preview · live glass needs a window backdrop",
                              overBackdrop(stack([glassPreview("Regular"), glassPreview("Clear"), glassPreview("Tinted", tint: .systemPurple)], spacing: 16), height: 105))
            }
            return overBackdrop(stack(surfaces, spacing: 16), height: 105)
        }
        return label("Liquid Glass requires macOS 26 or later.")
    },
    ControlSpec("Glass Effect Container", "NSGlassEffectContainerView", "Group glass surfaces so nearby shapes merge as they move.", new: true) { c in
        if #available(macOS 26, *) {
            let group = NSGlassEffectContainerView(); group.spacing = 30
            let content = NSView(); let first: NSView = c.isSnapshot ? glassPreview("Leading") : glass("Leading")
            let second: NSView = c.isSnapshot ? glassPreview("Trailing") : glass("Trailing")
            for v in [first, second] { v.translatesAutoresizingMaskIntoConstraints = false; content.addSubview(v) }
            let offset = second.leadingAnchor.constraint(equalTo: first.trailingAnchor, constant: 12)
            NSLayoutConstraint.activate([first.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 18),
                                         first.centerYAnchor.constraint(equalTo: content.centerYAnchor),
                                         second.centerYAnchor.constraint(equalTo: content.centerYAnchor), offset])
            if !c.isSnapshot { group.contentView = content }
            let s = NSSlider(value: 12, minValue: -15, maxValue: 75, target: nil, action: nil); s.isContinuous = true
            let control = c.wire(s, "Glass spacing") { offset.constant = $0.doubleValue }
            let backdrop = overBackdrop(sized(c.isSnapshot ? content : group, 385, 78), height: 100)
            return stack([c.isSnapshot ? sample("Static preview", backdrop) : backdrop,
                          sample("Move the surfaces closer or farther apart", sized(control, 275))], .vertical)
        }
        return label("Liquid Glass requires macOS 26 or later.")
    },
    ControlSpec("Visual Effect View", "NSVisualEffectView", "Use semantic translucent materials for structural surfaces; compare within-window and behind-window blending.") { c in
        let entries: [(String, NSVisualEffectView.Material)] = [("Sidebar", .sidebar), ("Header", .headerView), ("Menu", .menu),
            ("Popover", .popover), ("HUD", .hudWindow), ("Under window", .underWindowBackground), ("Content", .contentBackground)]
        func material(_ name: String, _ kind: NSVisualEffectView.Material, _ mode: NSVisualEffectView.BlendingMode) -> NSView {
            let view = NSVisualEffectView(); view.material = kind; view.blendingMode = mode; view.state = .active
            view.wantsLayer = true; view.layer?.cornerRadius = 8; view.layer?.masksToBounds = true
            let text = label(name, size: 12, weight: .semibold)
            text.translatesAutoresizingMaskIntoConstraints = false; view.addSubview(text)
            NSLayoutConstraint.activate([text.centerXAnchor.constraint(equalTo: view.centerXAnchor), text.centerYAnchor.constraint(equalTo: view.centerYAnchor)])
            return sized(view, 119, 39)
        }
        let views = entries.map { material($0.0, $0.1, .withinWindow) }
        let grid = stack([stack(Array(views[0...3])), stack(Array(views[4...6]))], .vertical, spacing: 9)
        let mode: NSVisualEffectView.BlendingMode = c.isSnapshot ? .withinWindow : .behindWindow
        return stack([sample("Within window · blends with demo artwork", overBackdrop(grid, height: 111)),
                      sample("Behind window · blends with the desktop in the live app", overBackdrop(stack([material("Sidebar", .sidebar, mode), material("HUD", .hudWindow, mode)]), height: 65))], .vertical)
    }
])
