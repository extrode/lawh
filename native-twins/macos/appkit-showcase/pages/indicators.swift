import AppKit

let indicatorsPage = Page("indicators", "Sliders, Steppers & Indicators", [
    ControlSpec("Slider", "NSSlider", "Adjust a continuous range, or add tick marks for discrete values.") { c in
        func slider(_ title: String, length: CGFloat? = nil, vertical: Bool = false, ticks: Int = 0, circular: Bool = false) -> NSView {
            let s = NSSlider(value: 0.65, minValue: 0, maxValue: 1, target: nil, action: nil)
            s.isVertical = vertical
            if circular { s.sliderType = .circular }
            s.numberOfTickMarks = ticks; s.allowsTickMarkValuesOnly = ticks > 0; s.isContinuous = true
            return sample(title, sized(c.wire(s, "Slider · \(title)"), vertical ? nil : length, vertical ? length : nil))
        }
        return stack([stack([slider("Linear", length: 200), slider("Discrete", length: 200, ticks: 6)], spacing: 20),
                      stack([slider("Vertical", length: 92, vertical: true), slider("Circular", circular: true)], spacing: 24)], .vertical)
    },
    ControlSpec("Stepper", "NSStepper", "Increment or decrement a precise value without typing.") { c in
        let step = NSStepper(); step.minValue = 0; step.maxValue = 100; step.integerValue = 42
        let text = NSTextField(string: "42"); let format = NumberFormatter()
        format.minimum = 0; format.maximum = 100; format.allowsFloats = false; text.formatter = format
        return stack([sized(c.wire(text, "Numeric value") { step.integerValue = $0.integerValue }, 74),
                      c.wire(step, "Stepper") { text.integerValue = $0.integerValue }])
    },
    ControlSpec("Progress Bar", "NSProgressIndicator", "Show completion when measurable, or ongoing work when duration is unknown.", .yes("progress.byn")) { _ in
        stack([false, true].map { indeterminate in
            let p = NSProgressIndicator(); p.style = .bar; p.isIndeterminate = indeterminate
            p.doubleValue = 64; if indeterminate { p.startAnimation(nil) }
            return sample(indeterminate ? "Indeterminate" : "Determinate · 64%", sized(p, 230))
        }, spacing: 22)
    },
    ControlSpec("Spinner", "NSProgressIndicator", "Indicate activity where there is little space.", .yes("progress.byn")) { _ in
        let view = NSProgressIndicator(); view.style = .spinning; view.startAnimation(nil)
        return sample("Indeterminate · Size is set in the toolbar", view)
    },
    ControlSpec("Level Indicator", "NSLevelIndicator", "Show capacity, rating, or relevance. Thresholds distinguish warning and critical levels.") { c in
        let variants: [(String, NSLevelIndicator.Style, Double)] = [("Continuous capacity", .continuousCapacity, 3), ("Discrete capacity", .discreteCapacity, 5), ("Rating", .rating, 4), ("Relevancy", .relevancy, 2)]
        let demos = variants.map { title, style, value in
            let control = NSLevelIndicator(); control.levelIndicatorStyle = style; control.maxValue = 5
            control.warningValue = 3; control.criticalValue = 4; control.doubleValue = value; control.isEditable = style == .rating
            return sample(title, sized(c.wire(control, title), 195))
        }
        return stack([stack(Array(demos[0...1]), spacing: 24), stack(Array(demos[2...3]), spacing: 24)], .vertical)
    },
    ControlSpec("Scroller", "NSScroller", "Show the viewport position and size. Overlay scrollers normally fade when idle.", .yes("scroll.byn")) { c in
        func scroller(_ overlay: Bool) -> NSView {
            let document = FlippedView(frame: NSRect(x: 0, y: 0, width: 200, height: 215))
            for (index, title) in ["Mercury", "Venus", "Earth", "Mars", "Jupiter", "Saturn", "Uranus", "Neptune"].enumerated() {
                let text = label(title); text.frame = NSRect(x: 10, y: 7 + 24 * index, width: 170, height: 18); document.addSubview(text)
            }
            let view = viewport(document, width: 210, height: 84)
            view.scrollerStyle = overlay ? .overlay : .legacy
            return sample(overlay ? "Overlay" : "Legacy", stack([view, c.button("Flash scroller") { _ in view.flashScrollers() }], .vertical, spacing: 5))
        }
        return stack([scroller(false), scroller(true)], spacing: 20)
    },
    ControlSpec("Status / Badge", "NSTextField / NSMenuItemBadge", "Attach a compact status or count to related content.", .partial("status.byn · status bar, not badge")) { c in
        let pill = label("  12 new  ", size: 11, weight: .semibold, color: .white)
        pill.wantsLayer = true; pill.layer?.backgroundColor = NSColor.systemBlue.cgColor; pill.layer?.cornerRadius = 7
        let menu = NSPopUpButton(frame: .zero, pullsDown: true)
        menu.menu = c.menu("Inbox", ["Inbox menu", "Updates", "Alerts"])
        if #available(macOS 14, *) {
            menu.item(at: 1)?.badge = .newItems(count: 12); menu.item(at: 2)?.badge = .alerts(count: 2)
        }
        return stack([sample("Inline status", pill), sample("Menu item badge", menu)], spacing: 24)
    }
])
