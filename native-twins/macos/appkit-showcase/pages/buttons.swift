import AppKit

let buttonsPage = Page("buttons", "Buttons & Toggles", [
    ControlSpec("Push Button", "NSButton", "Run an immediate command. Default and destructive actions have distinct emphasis.", .yes("button.byn")) { c in
        func bezel(_ title: String, _ style: NSButton.BezelStyle) -> NSButton {
            let button = c.button(title, log: "NSButton · \(title)"); button.bezelStyle = style; return button
        }
        let primary = bezel("Default", .push); primary.keyEquivalent = "\r"
        let delete = bezel("Delete", .push); delete.hasDestructiveAction = true
        let tint = bezel("Tinted", .push); tint.bezelColor = .systemPurple
        var extras: [NSView] = [primary, delete, tint]
        if #available(macOS 26, *) { extras.append(bezel("Glass", c.isSnapshot ? .push : .glass)) }
        return stack([
            stack([bezel("Push", .push), bezel("Rounded", .rounded), bezel("Flexible", .flexiblePush),
                   bezel("Accessory", .accessoryBar), bezel("Action", .accessoryBarAction), bezel("12", .badge)], alignment: .firstBaseline),
            stack(extras, alignment: .firstBaseline),
            label("Use Size in the toolbar to compare Mini through Extra Large.", size: 11, color: .secondaryLabelColor)
        ], .vertical)
    },
    ControlSpec("Checkbox", "NSButton", "Use for independent options or a parent option with mixed children.", .partial("checkbox.byn · binary")) { c in
        stack([("Off", NSControl.StateValue.off), ("On", .on), ("Mixed", .mixed)].map { title, state in
            let btn = NSButton(checkboxWithTitle: title, target: nil, action: nil)
            btn.allowsMixedState = state == .mixed; btn.state = state
            return c.wire(btn, "Checkbox · \(title)")
        }, spacing: 22)
    },
    ControlSpec("Radio Group", "NSButton", "Choose exactly one option from a short, visible list.") { c in
        func group(_ names: [String], _ axis: NSUserInterfaceLayoutOrientation) -> NSView {
            let radios = names.map { NSButton(radioButtonWithTitle: $0, target: nil, action: nil) }
            radios.first?.state = .on
            for radio in radios {
                _ = c.wire(radio, "Radio · \(radio.title)") { clicked in
                    for case let other as NSButton in clicked.superview?.subviews ?? [] { other.state = other === clicked ? .on : .off }
                }
            }
            return stack(radios, axis, spacing: 5)
        }
        return stack([sample("Horizontal", group(["Day", "Week", "Month"], .horizontal)),
                      sample("Vertical", group(["Name", "Date", "Size"], .vertical))], spacing: 28)
    },
    ControlSpec("Switch", "NSSwitch", "Change a setting immediately without an Apply button.", .yes("toggle.byn")) { c in
        stack([false, true].map { on in
            let sw = NSSwitch(); sw.state = on ? .on : .off
            return sample(on ? "On" : "Off", c.wire(sw, "NSSwitch"))
        }, spacing: 24)
    },
    ControlSpec("Disclosure Triangle", "NSButton", "Expand a hierarchy or reveal additional information.", .partial("chevron.byn · mark; grid.byn · rows")) { c in
        stack([false, true].map { on in
            let button = c.button("", log: "Disclosure triangle"); button.setButtonType(.pushOnPushOff)
            button.bezelStyle = .disclosure; button.state = on ? .on : .off
            return sample(on ? "Expanded" : "Collapsed", button)
        }, spacing: 28)
    },
    ControlSpec("Disclosure Button", "NSButton", "Reveal a secondary detail area.") { c in
        let details = label("Secondary details are now visible.", size: 12, color: .secondaryLabelColor)
        details.isHidden = true
        let button = c.button("", log: "Disclosure button") { details.isHidden = $0.state != .on }
        button.setButtonType(.pushOnPushOff); button.bezelStyle = .pushDisclosure
        return stack([button, details])
    },
    ControlSpec("Help Button", "NSButton", "Open context-specific help.") { c in
        let button = c.button("", log: "Help") { sender in
            let popover = c.retain(NSPopover()); popover.behavior = .transient
            let vc = NSViewController(); vc.view = NSView(frame: NSRect(x: 0, y: 0, width: 248, height: 66))
            pin(label("A Help button explains its local context.", size: 12), in: vc.view, inset: 12)
            popover.contentViewController = vc; popover.show(relativeTo: sender.bounds, of: sender, preferredEdge: .maxX)
        }
        button.bezelStyle = .helpButton; return button
    },
    ControlSpec("Image / Icon Button", "NSButton", "Use a familiar symbol for a compact action and provide a tooltip.", .partial("button.byn / icon.byn")) { c in
        stack([("Recessed", NSButton.BezelStyle.recessed), ("Inline", .inline), ("Circular", .circular), ("Borderless", .push)].map { name, style in
            let button = c.button("", log: name); button.bezelStyle = style
            button.image = NSImage(systemSymbolName: "star", accessibilityDescription: "Favorite")
            button.isBordered = name != "Borderless"; button.toolTip = "Favorite"
            return sample(name, button)
        }, spacing: 26)
    },
    ControlSpec("Segmented Control", "NSSegmentedControl", "Switch between peer views or group related actions.") { c in
        func segment(_ name: String, _ style: NSSegmentedControl.Style, _ tracking: NSSegmentedControl.SwitchTracking) -> NSView {
            let s = NSSegmentedControl(labels: ["A", "B", "C"], trackingMode: tracking, target: nil, action: nil)
            s.segmentStyle = style
            if tracking != .momentary { s.setSelected(true, forSegment: 0) }
            if tracking == .selectAny { s.setSelected(true, forSegment: 2) }
            return sample(name, c.wire(s, "Segments · \(name)"))
        }
        return stack([
            stack([segment("Automatic · Select one", .automatic, .selectOne), segment("Rounded · Select any", .rounded, .selectAny),
                   segment("Textured rounded · Momentary", .texturedRounded, .momentary)], spacing: 20),
            stack([segment("Capsule", .capsule, .selectOne), segment("Separated", .separated, .selectOne)], spacing: 20)
        ], .vertical)
    }
])
