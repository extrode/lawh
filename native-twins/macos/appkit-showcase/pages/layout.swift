import AppKit

func pane(_ title: String, tint: NSColor = .systemBlue, textColor: NSColor = .labelColor) -> NSBox {
    let view = NSBox(); view.boxType = .custom; view.borderWidth = 0
    view.fillColor = tint.withAlphaComponent(0.12)
    let text = label(title, size: 12, weight: .medium, color: textColor)
    text.translatesAutoresizingMaskIntoConstraints = false; view.addSubview(text)
    NSLayoutConstraint.activate([text.centerXAnchor.constraint(equalTo: view.centerXAnchor), text.centerYAnchor.constraint(equalTo: view.centerYAnchor)])
    return view
}

final class TabEvents: NSObject, NSTabViewDelegate {
    let log: (String) -> Void
    init(_ log: @escaping (String) -> Void) { self.log = log }
    func tabView(_ tabView: NSTabView, didSelect tabViewItem: NSTabViewItem?) {
        if let item = tabViewItem { log("Tab → \(item.label)") }
    }
}

let layoutPage = Page("layout", "Containers, Tabs & Splits", [
    ControlSpec("Tab View", "NSTabView", "Switch between peer views in a shared content area.", .yes("tab-bar.byn")) { c in
        func tabs(_ segmented: Bool) -> NSView {
            let view = NSTabView(); view.clipsToBounds = true; view.tabViewType = segmented || c.isSnapshot ? .noTabsBezelBorder : .topTabsBezelBorder
            for title in ["General", "Advanced"] {
                let item = NSTabViewItem(identifier: title); item.label = title
                item.view = pane("\(title) settings", tint: segmented ? .systemPurple : .systemBlue); view.addTabViewItem(item)
            }
            view.delegate = c.retain(TabEvents(c.update)); view.selectTabViewItem(at: 0)
            if segmented || c.isSnapshot {
                let segment = NSSegmentedControl(labels: ["General", "Advanced"], trackingMode: .selectOne, target: nil, action: nil)
                segment.selectedSegment = 0
                return sample(segmented ? "External segmented selector" : "Built-in top tabs · snapshot proxy", stack([c.wire(segment, "Tabs") {
                    view.selectTabViewItem(at: $0.selectedSegment)
                }, sized(view, 245, 86)], .vertical, spacing: 3))
            }
            return sample("Built-in top tabs", sized(view, 265, 114))
        }
        return stack([tabs(false), tabs(true)], spacing: 15)
    },
    ControlSpec("Split View", "NSSplitView / NSSplitViewController", "Resize adjacent panes, or collapse the sidebar or inspector.", .yes("split.byn")) { c in
        let row = NSSplitView(frame: NSRect(x: 0, y: 0, width: 260, height: 104)); row.isVertical = true; row.dividerStyle = .thin
        let column = NSSplitView(frame: NSRect(x: 0, y: 0, width: 260, height: 104)); column.dividerStyle = .paneSplitter
        for (split, first, second) in [(row, "Left", "Right"), (column, "Top", "Bottom")] {
            let one = pane(first), two = pane(second, tint: .systemPurple)
            one.frame.size = NSSize(width: 129, height: 50); two.frame.size = one.frame.size
            split.addArrangedSubview(one); split.addArrangedSubview(two); split.adjustSubviews()
        }
        let controller = c.retain(NSSplitViewController())
        let side = NSViewController(); side.view = pane("Sidebar")
        let center = NSViewController(); center.view = pane("Document", tint: .systemGreen)
        let inspector = NSViewController(); inspector.view = pane("Inspector", tint: .systemPurple)
        let s = c.isSnapshot ? NSSplitViewItem(viewController: side) : NSSplitViewItem(sidebarWithViewController: side); s.minimumThickness = 100; s.canCollapse = true
        let middle = NSSplitViewItem(viewController: center); middle.minimumThickness = 100
        let i = c.isSnapshot ? NSSplitViewItem(viewController: inspector) : NSSplitViewItem(inspectorWithViewController: inspector); i.minimumThickness = 110; i.canCollapse = true
        [s, middle, i].forEach(controller.addSplitViewItem)
        return stack([stack([sample("Vertical · Thin", sized(row, 260, 104)), sample("Horizontal · Pane splitter", sized(column, 260, 104))]),
                      sample("Collapsible sidebar and inspector", sized(controller.view, 530, 82)),
                      stack([c.button("Toggle sidebar") { _ in s.isCollapsed.toggle() }, c.button("Toggle inspector") { _ in i.isCollapsed.toggle() }])], .vertical)
    },
    ControlSpec("Box", "NSBox", "Group related controls or visually separate sections.") { _ in
        let box = NSBox(); box.title = "Primary box"; box.contentViewMargins = .zero
        pin(stack([label("Related content"), label("Another line")], .vertical, spacing: 6), in: box.contentView!, inset: 10)
        let h = NSBox(); h.boxType = .separator
        let v = NSBox(); v.boxType = .separator
        return stack([box, sample("Horizontal separator", sized(h, 150, 1)), sample("Vertical", sized(v, 1, 45))], spacing: 25)
    },
    ControlSpec("Stack View", "NSStackView", "Arrange views along one axis with consistent spacing and distribution.", .partial("ui.byn · row / column primitives")) { c in
        let row = stack([c.button("One"), c.button("Two"), c.button("Three")]); row.distribution = .fillEqually
        let column = stack([label("First"), label("Second"), label("Third")], .vertical, spacing: 5)
        return stack([sample("Horizontal / equal width", sized(row, 290)), sample("Vertical / leading", column)], spacing: 24)
    },
    ControlSpec("Scroll View", "NSScrollView", "Make a larger document navigable with rulers and a floating header.", .partial("scroll.byn · scrolling, not rulers")) { _ in
        let document = FlippedView(frame: NSRect(x: 0, y: 0, width: 750, height: 320))
        for index in 1...10 {
            let text = label("\(index)    A wider document · scroll right to show the whole line                                     → Edge")
            text.frame = NSRect(x: 14, y: 28 + CGFloat(index * 24), width: 705, height: 22); document.addSubview(text)
        }
        let scroll = viewport(document, width: 530, height: 143, horizontal: true)
        scroll.hasHorizontalRuler = true; scroll.hasVerticalRuler = true; scroll.rulersVisible = true
        let floating = pane("Floating header"); floating.frame = NSRect(x: 0, y: 0, width: 510, height: 24)
        scroll.addFloatingSubview(floating, for: .horizontal)
        return scroll
    }
])
