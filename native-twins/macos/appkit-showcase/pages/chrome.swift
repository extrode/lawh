import AppKit

final class ExampleToolbar: NSObject, NSToolbarDelegate {
    let c: DemoContext
    init(_ c: DemoContext) { self.c = c }
    let ids = ["primary", "group", "menu", "search"].map(NSToolbarItem.Identifier.init(rawValue:))
    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] { ids + [.flexibleSpace] }
    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] { Array(ids.prefix(3)) + [.flexibleSpace, ids[3]] }
    func toolbar(_ toolbar: NSToolbar, itemForItemIdentifier id: NSToolbarItem.Identifier, willBeInsertedIntoToolbar flag: Bool) -> NSToolbarItem? {
        switch id.rawValue {
        case "search":
            let item = NSSearchToolbarItem(itemIdentifier: id); item.label = "Search"
            item.searchField.placeholderString = "Search sample"
            _ = c.wire(item.searchField, "Toolbar search"); return item
        case "menu":
            let item = NSMenuToolbarItem(itemIdentifier: id); item.label = "Actions"
            item.image = NSImage(systemSymbolName: "ellipsis.circle", accessibilityDescription: "Actions")
            item.menu = c.menu("Toolbar actions", ["Duplicate", "Rename…"]); return item
        case "group":
            let binding = c.retain(Action { [weak c] sender in
                if let group = sender as? NSToolbarItemGroup { c?.update("Toolbar view → \(group.selectedIndex == 0 ? "List" : "Grid")") }
            })
            let item = NSToolbarItemGroup(itemIdentifier: id, titles: ["List", "Grid"], selectionMode: .selectOne,
                                          labels: ["List", "Grid"], target: binding, action: #selector(Action.invokeDemoAction(_:)))
            item.label = "View"; item.selectedIndex = 0; return item
        default:
            let item = NSToolbarItem(itemIdentifier: id); item.label = "Done"
            item.image = NSImage(systemSymbolName: "checkmark", accessibilityDescription: "Done")
            let binding = c.retain(Action { [weak c] _ in c?.update("Toolbar → Done") })
            item.target = binding; item.action = #selector(Action.invokeDemoAction(_:))
            if #available(macOS 26, *) { item.style = .prominent }
            return item
        }
    }
}

func exampleWindow(_ title: String, parent: NSWindow?) -> NSWindow {
    let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 565, height: 230),
                     styleMask: [.titled, .closable, .resizable, .miniaturizable], backing: .buffered, defer: false)
    w.isReleasedWhenClosed = false; w.title = title; w.appearance = parent?.appearance
    w.center()
    return w
}

let chromePage = Page("chrome", "Window Chrome, Toolbars & Menus", [
    ControlSpec("Toolbar", "NSToolbar", "Put primary actions and navigation at window level. Each style opens its own sample window.") { c in
        stack([launchRow(c, ["Unified…", "Unified Compact…", "Expanded…", "Preference…"]) { index, sender, result in
            let w = c.retain(exampleWindow("Toolbar · \(sender.title.dropLast())", parent: sender.window))
            let toolbar = NSToolbar(identifier: "example-toolbar"); let delegate = c.retain(ExampleToolbar(c))
            toolbar.delegate = delegate; toolbar.displayMode = .iconAndLabel
            w.toolbar = toolbar; w.toolbarStyle = [.unified, .unifiedCompact, .expanded, .preference][index]
            pin(pane("Search field · menu item · item group · Done"), in: w.contentView!, inset: 14)
            w.makeKeyAndOrderFront(nil); result.stringValue = "Opened \(sender.title.dropLast()) toolbar"
        }, label("Done uses the prominent item style on macOS 26 and later.", size: 11, color: .secondaryLabelColor)], .vertical)
    },
    ControlSpec("Titlebar Accessory", "NSTitlebarAccessoryViewController", "Keep document context visible at the bottom or trailing edge of the title bar.") { c in
        launchRow(c, ["Bottom Banner…", "Trailing Accessory…"]) { index, sender, result in
            let w = c.retain(exampleWindow("Titlebar accessory", parent: sender.window))
            let vc = NSTitlebarAccessoryViewController()
            let view = pane(index == 0 ? "Document context banner" : "Saved", tint: .systemGreen)
            view.frame = NSRect(x: 0, y: 0, width: index == 0 ? 525 : 95, height: 30)
            vc.view = view; vc.layoutAttribute = index == 0 ? .bottom : .trailing
            w.addTitlebarAccessoryViewController(vc)
            w.makeKeyAndOrderFront(nil); result.stringValue = "Showing \(sender.title.dropLast())"
        }
    },
    ControlSpec("Window Tabs", "NSWindow", "Group multiple documents together using the system window tab strip.") { c in
        launchRow(c, ["Open Tabbed Windows…"]) { _, sender, result in
            let first = c.retain(exampleWindow("Document A", parent: sender.window))
            let second = c.retain(exampleWindow("Document B", parent: sender.window))
            first.tabbingMode = .preferred; second.tabbingMode = .preferred
            pin(pane("Document A"), in: first.contentView!, inset: 14)
            pin(pane("Document B", tint: .systemPurple), in: second.contentView!, inset: 14)
            first.addTabbedWindow(second, ordered: .above)
            first.makeKeyAndOrderFront(nil); result.stringValue = "Opened two documents in one window"
        }
    },
    ControlSpec("Menu Bar & Context Menu", "NSMenu / NSMenuItem", "Organize app commands and expose contextual shortcuts alongside content.", .yes("menu-bar.byn / submenu.byn")) { c in
        let menu = c.menu("Example", ["Favorite", "Rename…"])
        menu.items[0].image = NSImage(systemSymbolName: "star", accessibilityDescription: "Favorite")
        menu.items[0].keyEquivalent = "d"
        let submenu = c.menu("Arrange", ["By Name", "By Date"])
        let parent = NSMenuItem(title: "Arrange", action: nil, keyEquivalent: ""); parent.submenu = submenu
        menu.addItem(.separator()); menu.addItem(parent)
        if #available(macOS 14, *) {
            menu.insertItem(.sectionHeader(title: "Commands"), at: 0)
            menu.item(withTitle: "Favorite")?.badge = .init(count: 3)
            let tags = NSMenuItem(title: "Tags", action: nil, keyEquivalent: "")
            let palette = NSMenu(title: "Tags"); palette.presentationStyle = .palette; palette.selectionMode = .selectOne
            let action = c.retain(Action { [weak c] sender in
                if let item = sender as? NSMenuItem { c?.update("Palette → \(item.title)") }
            })
            for (name, color) in [("Red", NSColor.systemRed), ("Yellow", .systemYellow), ("Green", .systemGreen)] {
                let item = NSMenuItem(title: name, action: #selector(Action.invokeDemoAction(_:)), keyEquivalent: "")
                item.target = action
                item.image = NSImage(systemSymbolName: "circle.fill", accessibilityDescription: name)?
                    .withSymbolConfiguration(.init(paletteColors: [color]))
                palette.addItem(item)
            }
            tags.submenu = palette
            menu.addItem(tags)
        }
        let button = c.button("Open Context Menu") { sender in menu.popUp(positioning: nil, at: NSPoint(x: 0, y: sender.bounds.height), in: sender) }
        button.menu = menu
        return stack([button, label("Also right-click the button; see the app menu for standard commands.", size: 11, color: .secondaryLabelColor)], .vertical, spacing: 5)
    },
    ControlSpec("Tooltip", "NSView.toolTip", "Explain an icon-only control after a short hover.", .yes("tooltip.byn")) { c in
        let button = c.button("", log: "Favorite"); button.image = NSImage(systemSymbolName: "star", accessibilityDescription: "Favorite")
        button.toolTip = "Add to Favorites"
        return stack([button, label("Hover over the star", size: 12, color: .secondaryLabelColor)])
    }
])
