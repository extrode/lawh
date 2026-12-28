import AppKit

// AppKit's intrinsic width for the segmented text styles can clip the last glyph.
// Leave extra horizontal room without overriding the native height or drawing the text ourselves.
final class ShowcaseDatePicker: NSDatePicker {
    override var intrinsicContentSize: NSSize {
        var size = super.intrinsicContentSize
        if datePickerStyle != .clockAndCalendar { size.width += ceil(font?.pointSize ?? NSFont.systemFontSize) }
        return size
    }
}

let pickersPage = Page("pickers", "Selection & Pickers", [
    ControlSpec("Pop-Up Button", "NSPopUpButton", "Choose one value from a list when space is limited.") { c in
        let b = NSPopUpButton(frame: .zero, pullsDown: false)
        b.addItems(withTitles: ["Automatic", "Daily", "Weekly", "Monthly", "Never"]); b.selectItem(at: 2)
        return c.wire(b, "Pop-up") { c.update("Pop-up → \($0.titleOfSelectedItem ?? "")") }
    },
    ControlSpec("Pull-Down Button", "NSPopUpButton", "Reveal a menu of commands rather than storing a selected value.", .partial("submenu.byn · anchored menus")) { c in
        let text = NSPopUpButton(frame: .zero, pullsDown: true)
        text.menu = c.menu("Actions", ["Actions", "Duplicate", "Rename", "Export…"])
        let icon = NSPopUpButton(frame: .zero, pullsDown: true)
        icon.menu = c.menu("More", ["More", "Copy", "Move", "Archive"])
        icon.item(at: 0)?.image = NSImage(systemSymbolName: "ellipsis.circle", accessibilityDescription: "More")
        return stack([text, icon])
    },
    ControlSpec("Combo Box", "NSComboBox", "Suggest common values without preventing custom input.") { c in
        let combo = NSComboBox(); combo.addItems(withObjectValues: ["Amber", "Azure", "Coral", "Indigo", "Jade"])
        combo.completes = true; combo.stringValue = "Azure"
        return sized(c.wire(combo, "Combo box"), 205)
    },
    ControlSpec("Combo Button", "NSComboButton", "Offer a primary command alongside related alternatives.") { c in
        if #available(macOS 13, *) {
            return stack([false, true].map { unified in
                let b = NSComboButton(title: "Export", image: NSImage(systemSymbolName: "arrow.up.doc", accessibilityDescription: nil) ?? NSImage(),
                                      menu: c.menu("Export", ["Export as PDF", "Export as PNG"]), target: nil, action: nil)
                b.style = unified ? .unified : .split
                return sample(unified ? "Unified" : "Split", c.wire(b, "Export"))
            })
        }
        return label("Available on macOS 13 and later.")
    },
    ControlSpec("Date Picker", "NSDatePicker", "Enter a precise date or time, or browse a calendar.") { c in
        func picker(_ style: NSDatePicker.Style, _ elements: NSDatePicker.ElementFlags) -> NSDatePicker {
            let view = ShowcaseDatePicker(); view.datePickerStyle = style; view.datePickerElements = elements
            view.dateValue = Date(timeIntervalSince1970: 1_802_650_500)
            return c.wire(view, "Date picker") { c.update("Date picker → \($0.dateValue.formatted())") }
        }
        return stack([
            stack([sample("Text field and stepper", picker(.textFieldAndStepper, .yearMonthDay)),
                   sample("Time field", picker(.textField, .hourMinuteSecond))], spacing: 20),
            stack([sample("Calendar", picker(.clockAndCalendar, .yearMonthDay)),
                   sample("Clock", picker(.clockAndCalendar, .hourMinuteSecond))], spacing: 20)
        ], .vertical)
    },
    ControlSpec("Color Well", "NSColorWell", "Choose a color, optionally exposing the full system color panel.") { c in
        stack(["Default", "Minimal", "Expanded"].enumerated().compactMap { index, title -> NSView? in
            if #unavailable(macOS 13), index > 0 { return nil }
            let well = NSColorWell(); well.color = [.systemBlue, .systemOrange, .systemPurple][index]
            if #available(macOS 13, *) { well.colorWellStyle = [.default, .minimal, .expanded][index] }
            return sample(title, sized(c.wire(well, "Color well · \(title)") { c.update("Color well → \($0.color)") }, index == 2 ? 92 : 58))
        }, spacing: 20)
    },
    ControlSpec("Path Control", "NSPathControl", "Show the location of an item and let users navigate its hierarchy.") { c in
        stack([false, true].map { pop in
            let path = NSPathControl(); path.pathStyle = pop ? .popUp : .standard
            path.url = URL(fileURLWithPath: "/System/Library/Fonts")
            return sample(pop ? "Pop-up" : "Standard breadcrumbs", sized(c.wire(path, "Path") {
                c.update("Path → \($0.clickedPathItem?.url?.path ?? $0.url?.path ?? "")")
            }, 360))
        }, .vertical)
    }
])
