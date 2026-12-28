import AppKit

func label(_ text: String, size: CGFloat = 13, weight: NSFont.Weight = .regular,
           color: NSColor = .labelColor) -> NSTextField {
    let view = NSTextField(labelWithString: text)
    view.font = .systemFont(ofSize: size, weight: weight)
    view.textColor = color
    return view
}

func stack(_ views: [NSView], _ axis: NSUserInterfaceLayoutOrientation = .horizontal,
           spacing: CGFloat = 10, alignment: NSLayoutConstraint.Attribute? = nil) -> NSStackView {
    let view = NSStackView(views: views)
    view.orientation = axis
    // A row of samples aligns the captions, not the centers of the demos beneath them.
    view.alignment = alignment ?? (axis == .vertical ? .leading
        : views.allSatisfy { $0 is CaptionedSample } ? .firstBaseline : .centerY)
    view.spacing = spacing
    return view
}

@discardableResult func sized<T: NSView>(_ view: T, _ width: CGFloat? = nil, _ height: CGFloat? = nil) -> T {
    if let width { view.widthAnchor.constraint(equalToConstant: width).isActive = true }
    if let height { view.heightAnchor.constraint(equalToConstant: height).isActive = true }
    return view
}

func pin(_ view: NSView, in parent: NSView, inset: CGFloat = 0) {
    view.translatesAutoresizingMaskIntoConstraints = false
    parent.addSubview(view)
    NSLayoutConstraint.activate([
        view.leadingAnchor.constraint(equalTo: parent.leadingAnchor, constant: inset),
        view.trailingAnchor.constraint(equalTo: parent.trailingAnchor, constant: -inset),
        view.topAnchor.constraint(equalTo: parent.topAnchor, constant: inset),
        view.bottomAnchor.constraint(equalTo: parent.bottomAnchor, constant: -inset)
    ])
}

final class CaptionedSample: NSStackView {
    let caption: NSTextField

    init(_ name: String, demo: NSView) {
        caption = label(name, size: 11, weight: .medium, color: .secondaryLabelColor)
        super.init(frame: .zero)
        orientation = .vertical; alignment = .leading; spacing = 4
        addArrangedSubview(caption); addArrangedSubview(demo)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override var firstBaselineOffsetFromTop: CGFloat { caption.firstBaselineOffsetFromTop }
}

func sample(_ name: String, _ view: NSView) -> CaptionedSample {
    CaptionedSample(name, demo: view)
}

func card(_ spec: ControlSpec, context: DemoContext) -> NSView {
    let box = NSBox()
    box.titlePosition = .noTitle
    box.contentViewMargins = .zero
    let name = label(spec.title, size: 15, weight: .semibold)
    let type = label(spec.api, size: 11, color: .secondaryLabelColor)
    type.font = .monospacedSystemFont(ofSize: 11, weight: .medium)
    let badge = label(spec.lawh.text, size: 11, weight: .semibold, color: spec.lawh.color)
    let spacer = NSView()
    spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
    let heading = stack([name, spacer, badge], alignment: .firstBaseline)
    var meta: [NSView] = [type]
    if spec.new { meta.append(label("New in 26", size: 11, weight: .semibold, color: .controlAccentColor)) }
    let note = NSTextField(wrappingLabelWithString: spec.note)
    note.font = .systemFont(ofSize: 12)
    note.textColor = .secondaryLabelColor
    let demo = spec.make(context)
    let body = stack([heading, stack(meta, alignment: .firstBaseline), note, demo], .vertical, spacing: 7)
    body.setCustomSpacing(12, after: note)
    pin(body, in: box.contentView!, inset: 14)
    for view in [heading, note] { view.widthAnchor.constraint(equalTo: body.widthAnchor).isActive = true }
    demo.widthAnchor.constraint(lessThanOrEqualTo: body.widthAnchor).isActive = true
    return box
}
