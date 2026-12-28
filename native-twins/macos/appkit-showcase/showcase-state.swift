import AppKit

struct ShowcaseState {
    var size: NSControl.ControlSize = .regular
    var disabled = false
    var rtl = false
    var filter = 0
    var query = ""

    func matches(_ spec: ControlSpec) -> Bool {
        if filter == 1, !spec.lawh.hasEquivalent { return false }
        if filter == 2, !spec.lawh.missing { return false }
        if filter == 3, !spec.new { return false }
        let text = [spec.title, spec.api, spec.note, spec.lawh.text].joined(separator: " ")
        return query.split(whereSeparator: \.isWhitespace).allSatisfy {
            switch $0.lowercased() {
            case "lawh:yes": return spec.lawh.hasEquivalent
            case "lawh:no": return spec.lawh.missing
            case "lawh:partial": return !spec.lawh.hasEquivalent && !spec.lawh.missing
            case "new:26": return spec.new
            default: return text.localizedCaseInsensitiveContains(String($0))
            }
        }
    }
}

final class Action: NSObject {
    let run: (Any) -> Void
    init(_ run: @escaping (Any) -> Void) { self.run = run }
    @objc func invokeDemoAction(_ sender: Any) { run(sender) }
}

final class DemoContext {
    private var objects: [AnyObject] = []
    private var colorPanel: NSColorPanel?
    var update: (String) -> Void
    let isSnapshot: Bool
    var afterLayout: [() -> Void] = []
    var updateHosted: [(ShowcaseState) -> Void] = []
    init(isSnapshot: Bool = false, _ update: @escaping (String) -> Void = { _ in }) {
        self.isSnapshot = isSnapshot; self.update = update
    }

    func reset() {
        // The shared panel can stay open after navigation and does not retain its target.
        colorPanel?.setTarget(nil)
        colorPanel?.setAction(nil)
        colorPanel = nil
        for object in objects {
            if let popover = object as? NSPopover { popover.close() }
            if let window = object as? NSWindow { window.close() }
        }
        afterLayout.removeAll(); updateHosted.removeAll(); objects.removeAll()
    }

    func bindColorPanel(_ panel: NSColorPanel, onChange: @escaping (NSColorPanel) -> Void) {
        let action = retain(Action { sender in
            if let panel = sender as? NSColorPanel { onChange(panel) }
        })
        panel.setTarget(action)
        panel.setAction(#selector(Action.invokeDemoAction(_:)))
        colorPanel = panel
    }

    func retain<T: AnyObject>(_ object: T) -> T { objects.append(object); return object }

    func wire<T: NSControl>(_ control: T, _ title: String, _ action: ((T) -> Void)? = nil) -> T {
        let binding = retain(Action { [weak self] sender in
            guard let sender = sender as? T else { return }
            let value: String
            switch sender {
            case let button as NSButton:
                value = switch button.state { case .on: "on"; case .mixed: "mixed"; default: "action" }
            case let toggle as NSSwitch: value = toggle.state == .on ? "on" : "off"
            case let segment as NSSegmentedControl:
                value = (0..<segment.segmentCount).filter { segment.isSelected(forSegment: $0) }
                    .map { segment.label(forSegment: $0) ?? String($0 + 1) }.joined(separator: ", ")
            case is NSSecureTextField: value = "edited"
            default: value = sender.stringValue
            }
            self?.update("\(title) → \(value.isEmpty ? "action" : value)")
            action?(sender)
        })
        control.target = binding; control.action = #selector(Action.invokeDemoAction(_:))
        control.setAccessibilityLabel(title)
        return control
    }

    func button(_ title: String, log: String? = nil, _ action: ((NSButton) -> Void)? = nil) -> NSButton {
        wire(NSButton(title: title, target: nil, action: nil), log ?? title, action)
    }

    func menu(_ title: String, _ entries: [String]) -> NSMenu {
        let menu = NSMenu(title: title)
        menu.autoenablesItems = false
        for name in entries {
            let item = NSMenuItem(title: name, action: #selector(Action.invokeDemoAction(_:)), keyEquivalent: "")
            item.target = retain(Action { [weak self] _ in self?.update("\(title) → \(name)") })
            menu.addItem(item)
        }
        return menu
    }

    func configure(_ view: NSView, state: ShowcaseState) {
        updateHosted.forEach { $0(state) }
        apply(state, to: view)
    }

    private func apply(_ state: ShowcaseState, to view: NSView) {
        view.userInterfaceLayoutDirection = state.rtl ? .rightToLeft : .leftToRight
        if let control = view as? NSControl {
            control.controlSize = state.size
            control.isEnabled = !state.disabled
        }
        if let indicator = view as? NSProgressIndicator { indicator.controlSize = state.size }
        if let text = view as? NSTextView { text.isEditable = !state.disabled; text.isSelectable = !state.disabled }
        if let collection = view as? NSCollectionView { collection.isSelectable = !state.disabled }
        for child in view.subviews { apply(state, to: child) }
    }
}
