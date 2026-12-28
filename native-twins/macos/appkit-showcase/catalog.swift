import AppKit

// These are owner-facing capability comparisons, not claims that Lawh uses AppKit widgets.
enum Coverage {
    case yes(String), partial(String), no
    var text: String {
        switch self {
        case .yes(let file): return "Lawh: Yes · \(file)"
        case .partial(let file): return "Lawh: Partial · \(file)"
        case .no: return "Lawh: No"
        }
    }
    var color: NSColor {
        switch self {
        case .yes: return .systemGreen
        case .partial: return .systemOrange
        case .no: return .secondaryLabelColor
        }
    }
    var hasEquivalent: Bool { if case .yes = self { return true }; return false }
    var missing: Bool { if case .no = self { return true }; return false }
}

struct ControlSpec {
    let title: String
    let api: String
    let note: String
    let lawh: Coverage
    let new: Bool
    let make: (DemoContext) -> NSView
    init(_ title: String, _ api: String, _ note: String, _ lawh: Coverage = .no,
         new: Bool = false, _ make: @escaping (DemoContext) -> NSView) {
        self.title = title; self.api = api; self.note = note; self.lawh = lawh; self.new = new; self.make = make
    }
}

struct Page {
    let id: String
    let title: String
    let controls: [ControlSpec]
    var sidebarTitle: String {
        switch id {
        case "indicators": return "Sliders & Indicators"
        case "collections": return "Lists, Tables & Trees"
        case "chrome": return "Window Chrome & Menus"
        case "overlays": return "Popovers & Dialogs"
        case "materials": return "Materials & Liquid Glass"
        case "swiftui": return "SwiftUI Reference"
        default: return title
        }
    }
    init(_ id: String, _ title: String, _ controls: [ControlSpec]) {
        self.id = id; self.title = title; self.controls = controls
    }
}

let catalog: [(String, [Page])] = [
    ("Inputs & Actions", [buttonsPage, pickersPage, textPage, indicatorsPage]),
    ("Data & Layout", [collectionsPage, layoutPage]),
    ("Chrome & Overlays", [chromePage, overlaysPage, materialsPage, swiftUIPage])
]

let pages = catalog.flatMap(\.1)
