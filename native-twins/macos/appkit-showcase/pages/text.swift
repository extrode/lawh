import AppKit

final class TextEvents: NSObject, NSTextFieldDelegate, NSTextViewDelegate, NSTokenFieldDelegate {
    let log: (String) -> Void
    init(_ log: @escaping (String) -> Void) { self.log = log }
    func controlTextDidChange(_ obj: Notification) {
        if let field = obj.object as? NSTextField {
            log(field is NSSecureTextField ? "Secure field → edited" : "\(type(of: field)) → \(field.stringValue)")
        }
    }
    func textDidChange(_ notification: Notification) { log("NSTextView → edited") }
    func tokenField(_ tokenField: NSTokenField, hasMenuForRepresentedObject representedObject: Any) -> Bool { true }
    func tokenField(_ tokenField: NSTokenField, menuForRepresentedObject representedObject: Any) -> NSMenu? {
        let menu = NSMenu()
        let item = NSMenuItem(title: "Tag: \(representedObject)", action: nil, keyEquivalent: "")
        menu.addItem(item); return menu
    }
}

func textFieldEvents<T: NSTextField>(_ text: T, _ c: DemoContext) -> T {
    text.delegate = c.retain(TextEvents(c.update))
    return text
}

let textPage = Page("text", "Text & Search", [
    ControlSpec("Label", "NSTextField", "Present read-only content with a hierarchy of emphasis.", .yes("ui.byn · label")) { _ in
        let selectable = label("Selectable: order #4815"); selectable.isSelectable = true
        let wrapping = NSTextField(wrappingLabelWithString: "This label wraps onto another line when the available width runs out.")
        return stack([label("Primary label"), label("Secondary label", color: .secondaryLabelColor),
                      label("Tertiary label", color: .tertiaryLabelColor), selectable, sized(wrapping, 215)], .vertical, spacing: 4)
    },
    ControlSpec("Text Field", "NSTextField", "Edit a single line of text; use a formatter for structured values.", .yes("field.byn")) { c in
        let square = NSTextField(string: "Editable text"); square.bezelStyle = .squareBezel
        let round = NSTextField(); round.bezelStyle = .roundedBezel; round.isBezeled = true; round.placeholderString = "Name"
        let number = NSTextField(string: "42"); let format = NumberFormatter(); format.numberStyle = .decimal
        format.allowsFloats = false; number.formatter = format
        let invalid = NSTextField(string: "name@")
        let error = label("Enter a complete email address", size: 11, color: .systemRed)
        invalid.delegate = c.retain(TextEvents { message in
            error.stringValue = invalid.stringValue.isEmpty || invalid.stringValue.range(of: #".+@.+\..+"#, options: .regularExpression) != nil
                ? " " : "Enter a complete email address"
            c.update(message)
        })
        let clear = c.button("Clear") { [weak invalid, weak error] _ in invalid?.stringValue = ""; error?.stringValue = " " }
        return stack([
            stack([sample("Square", sized(textFieldEvents(square, c), 145)), sample("Rounded / placeholder", sized(textFieldEvents(round, c), 145)),
                   sample("Integer formatter", sized(textFieldEvents(number, c), 115))]),
            sample("Validation", stack([sized(invalid, 145), clear, error], alignment: .firstBaseline))
        ], .vertical)
    },
    ControlSpec("Secure Text Field", "NSSecureTextField", "Mask passwords and other secrets as they are entered.") { c in
        let secure = NSSecureTextField(string: "example"); secure.placeholderString = "Password"
        return sized(textFieldEvents(secure, c), 230)
    },
    ControlSpec("Search Field", "NSSearchField", "Filter content as the user types; provide a clear button and recents.") { c in
        let search = NSSearchField(string: "mountains"); search.sendsSearchStringImmediately = true
        search.recentSearches = ["rivers", "forests", "coast"]
        let menu = NSMenu(); let recent = NSMenuItem(title: "Recent Searches", action: nil, keyEquivalent: "")
        recent.tag = NSSearchField.recentsTitleMenuItemTag; menu.addItem(recent)
        let placeholder = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        placeholder.tag = NSSearchField.recentsMenuItemTag; menu.addItem(placeholder)
        let clear = NSMenuItem(title: "Clear Recent Searches", action: nil, keyEquivalent: "")
        clear.tag = NSSearchField.clearRecentsMenuItemTag; menu.addItem(clear)
        search.searchMenuTemplate = menu
        let result = label("Live query: mountains", size: 11, color: .secondaryLabelColor)
        _ = c.wire(search, "Search field") { result.stringValue = "Live query: \($0.stringValue)" }
        return stack([sized(search, 245), result], .vertical, spacing: 5)
    },
    ControlSpec("Token Field", "NSTokenField", "Enter individual tags or recipients as discrete values. Click a token for its menu.") { c in
        let token = NSTokenField(); token.objectValue = ["AppKit", "Lawh", "macOS"]
        token.tokenizingCharacterSet = CharacterSet(charactersIn: ",;")
        return sized(textFieldEvents(token, c), 330)
    },
    ControlSpec("Text View", "NSTextView", "Edit multiple lines or rich text. Use ⌘F in either editor to see the find bar.", .partial("area.byn / textview.byn · plain text with app styling")) { c in
        func editor(_ rich: Bool) -> NSView {
            let scroll = NSTextView.scrollableTextView(); scroll.borderType = .bezelBorder
            scroll.clipsToBounds = true; scroll.contentView.clipsToBounds = true
            let text = scroll.documentView as! NSTextView
            text.isRichText = rich; text.usesFindBar = true; text.isIncrementalSearchingEnabled = true
            text.textContainerInset = NSSize(width: 8, height: 6)
            text.font = .systemFont(ofSize: 13)
            text.string = rich ? "Rich text editor\nEnglish and العربية share this line.\nمرحبا بالعالم — macOS 26" : "Plain text editor\nClick to edit this text.\nLonger documents scroll."
            text.delegate = c.retain(TextEvents(c.update))
            if rich {
                text.textStorage?.addAttribute(.font, value: NSFont.boldSystemFont(ofSize: 15), range: NSRange(location: 0, length: 16))
                scroll.hasHorizontalRuler = true; scroll.rulersVisible = true; text.usesRuler = true
            }
            return sample(rich ? "Rich text / ruler / bidi" : "Plain text", sized(scroll, 270, 125))
        }
        return stack([editor(false), editor(true)], spacing: 16)
    }
])
