import AppKit
import SwiftUI

private final class HostedState: ObservableObject {
    @Published var settings = ShowcaseState()
    var size: ControlSize {
        if #available(macOS 26, *), settings.size == .extraLarge { return .extraLarge }
        switch settings.size {
        case .mini: return .mini
        case .small: return .small
        case .large: return .large
        default: return .regular
        }
    }
}

private struct HostedContent<Content: View>: View {
    @ObservedObject var state: HostedState
    let content: Content
    var body: some View {
        content.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .disabled(state.settings.disabled)
            .controlSize(state.size)
            .environment(\.layoutDirection, state.settings.rtl ? .rightToLeft : .leftToRight)
    }
}

func hosted<Content: View>(_ context: DemoContext, _ view: Content, width: CGFloat = 540, height: CGFloat) -> NSView {
    let state = HostedState()
    context.updateHosted.append { [weak state] in state?.settings = $0 }
    return sized(NSHostingView(rootView: HostedContent(state: state, content: view)), width, height)
}

let swiftUIPage = Page("swiftui", "SwiftUI-Only Reference", [
    ControlSpec("Gauge", "SwiftUI.Gauge", "Represent progression relative to a range; these styles have no exact AppKit counterpart.", .partial("progress.byn · range, not gauge")) { c in
        if #available(macOS 13, *) {
            return hosted(c, HStack(spacing: 28) {
                Gauge(value: 0.64) { Text("Circle") } currentValueLabel: { Text("64%") }.gaugeStyle(.accessoryCircular)
                Gauge(value: 0.64) { Text("Accessory linear") }.gaugeStyle(.accessoryLinear).frame(width: 133)
                Gauge(value: 0.64) { Text("Linear capacity") }.gaugeStyle(.linearCapacity).frame(width: 150)
            }, height: 70)
        }
        return label("Available on macOS 13 and later.")
    },
    ControlSpec("Content Unavailable View", "SwiftUI.ContentUnavailableView", "Explain why content is unavailable and how to continue.") { c in
        if #available(macOS 14, *) {
            return hosted(c, HStack(spacing: 0) {
                ContentUnavailableView("No Documents", systemImage: "doc", description: Text("Create a document to begin."))
                ContentUnavailableView.search(text: "map")
            }, height: 200)
        }
        return label("Available on macOS 14 and later.")
    },
    ControlSpec("Share Link", "SwiftUI.ShareLink", "Open the standard sharing destinations for a typed item.") { c in
        if #available(macOS 13, *) {
            return hosted(c, ShareLink(item: "An example from the AppKit Showcase"), height: 34)
        }
        return label("Available on macOS 13 and later.")
    },
    ControlSpec("Labeled Content", "SwiftUI.LabeledContent", "Lay out a label and its associated value together in a form.") { c in
        if #available(macOS 13, *) {
            return hosted(c, Form { LabeledContent("Version", value: "26.0"); LabeledContent("Owner", value: "Design team") }.formStyle(.grouped), width: 410, height: 115)
        }
        return label("Available on macOS 13 and later.")
    },
    ControlSpec("Mesh Gradient", "SwiftUI.MeshGradient", "Blend multiple colors across a two-dimensional mesh for an expressive background.") { c in
        if #available(macOS 15, *) {
            return hosted(c, MeshGradient(width: 3, height: 3, points: [[0,0], [0.5,0], [1,0], [0,0.5], [0.44,0.58], [1,0.5], [0,1], [0.5,1], [1,1]],
                                       colors: [.indigo, .mint, .cyan, .pink, .purple, .orange, .blue, .green, .yellow]).clipShape(.rect(cornerRadius: 12)), height: 94)
        }
        return label("Available on macOS 15 and later.")
    },
    ControlSpec("Glass Effect Container", "SwiftUI.GlassEffectContainer", "Apply and group glass effects around related SwiftUI elements.", new: true) { c in
        if #available(macOS 26, *) {
            return overBackdrop(hosted(c, GlassEffectContainer(spacing: 20) {
                HStack(spacing: 12) {
                    if c.isSnapshot {
                        Label("Favorite", systemImage: "star").padding(11).background(.white.opacity(0.42), in: .capsule)
                        Text("Clear").padding(11).background(.white.opacity(0.22), in: .capsule)
                    } else {
                        Button { c.update("SwiftUI Glass → Favorite") } label: { Label("Favorite", systemImage: "star") }
                            .buttonStyle(.plain).padding(11).glassEffect(.regular.interactive())
                        Text("Clear").padding(11).glassEffect(.clear)
                    }
                }.frame(maxWidth: .infinity)
            }, height: 74), height: 92)
        }
        return label("Liquid Glass requires macOS 26 or later.")
    }
])
