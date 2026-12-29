import AppKit
import UniformTypeIdentifiers

func launchRow(_ c: DemoContext, _ choices: [String], _ run: @escaping (Int, NSButton, NSTextField) -> Void) -> NSView {
    let result = label("Ready · no action yet", size: 11, color: .secondaryLabelColor)
    let buttons = choices.enumerated().map { index, title in
        c.button(title) { run(index, $0, result) }
    }
    return stack([stack(buttons), result], .vertical, spacing: 5)
}

let overlaysPage = Page("overlays", "Popovers, Sheets, Alerts & Panels", [
    ControlSpec("Popover", "NSPopover", "Anchor a small inspector to a control. Compare outside-click dismissal.", .partial("overlay.byn · anchored overlays")) { c in
        launchRow(c, ["Transient ↓", "Semitransient →", "Application-defined ↑"]) { index, sender, result in
            let popover = c.retain(NSPopover()); popover.behavior = [.transient, .semitransient, .applicationDefined][index]
            let controller = NSViewController(); let root = NSView(frame: NSRect(x: 0, y: 0, width: 220, height: 100)); controller.view = root
            let close = c.button("Close") { [weak popover] _ in popover?.close(); result.stringValue = "Popover closed" }
            let content = stack([label(sender.title), close], .vertical)
            pin(content, in: root, inset: 14); popover.contentViewController = controller
            popover.show(relativeTo: sender.bounds, of: sender, preferredEdge: [.maxY, .maxX, .minY][index]); result.stringValue = "Showing \(sender.title)"
        }
    },
    ControlSpec("Sheet", "NSWindow.beginSheet", "Keep a modal workflow attached to the document that opened it.", .partial("overlay.byn · modal, not native sheet")) { c in
        launchRow(c, ["Show Sheet…"]) { _, sender, result in
            guard let window = sender.window else { return }
            let sheet = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 345, height: 115), styleMask: [.titled], backing: .buffered, defer: false)
            sheet.isReleasedWhenClosed = false
            let close = c.button("Done") { [weak window, weak sheet] _ in if let window, let sheet { window.endSheet(sheet, returnCode: .OK) } }
            pin(stack([label("A document-modal sheet"), close], .vertical), in: sheet.contentView!, inset: 20)
            window.beginSheet(sheet) { response in
                result.stringValue = response == .OK ? "Sheet accepted" : "Sheet dismissed"
                sheet.close()
            }
        }
    },
    ControlSpec("Alert", "NSAlert", "Interrupt for a significant confirmation or an error, not routine updates.", .partial("overlay.byn · modal dialog, not native alert")) { c in
        launchRow(c, ["Informational…", "Warning…", "Critical…"]) { index, sender, result in
            let alert = NSAlert(); alert.alertStyle = [.informational, .warning, .critical][index]
            alert.messageText = ["Export completed", "Replace the existing file?", "Delete this example?"][index]
            alert.informativeText = "This is a showcase alert. No files will be changed."
            alert.showsSuppressionButton = true; alert.accessoryView = label("Example document: Report.txt")
            let action = alert.addButton(withTitle: ["OK", "Replace", "Delete"][index]); action.hasDestructiveAction = index == 2
            alert.addButton(withTitle: "Cancel")
            if let window = sender.window {
                alert.beginSheetModal(for: window) { response in
                    result.stringValue = "\(response == .alertFirstButtonReturn ? "Confirmed" : "Canceled") · suppression \(alert.suppressionButton?.state == .on ? "on" : "off")"
                }
            }
        }
    },
    ControlSpec("Open / Save Panel", "NSOpenPanel / NSSavePanel", "Use the standard file picker and save workflow. This demo does not write files.") { c in
        launchRow(c, ["Open File…", "Choose Folder…", "Save As…"]) { index, sender, result in
            let panel: NSSavePanel
            if index == 2 {
                panel = NSSavePanel(); panel.nameFieldStringValue = "Example.txt"; panel.allowedContentTypes = [.plainText]
            } else {
                let open = NSOpenPanel(); open.canChooseDirectories = index == 1; open.canChooseFiles = index == 0
                if index == 0 { open.allowedContentTypes = [.image, .plainText] }; panel = open
            }
            let accessory = label("Showcase only · no files are modified", size: 11)
            accessory.frame = NSRect(x: 0, y: 0, width: 300, height: 22); panel.accessoryView = accessory
            if let window = sender.window {
                panel.beginSheetModal(for: window) { response in
                    result.stringValue = response == .OK ? "Selected: \(panel.url?.lastPathComponent ?? "item")" : "Canceled"
                }
            }
        }
    },
    ControlSpec("Color Panel", "NSColorPanel", "Expose the shared system color picker for detailed color selection.") { c in
        launchRow(c, ["Show Colors…"]) { _, _, result in
            let panel = NSColorPanel.shared; panel.showsAlpha = true
            c.bindColorPanel(panel) { panel in
                guard let color = panel.color.usingColorSpace(.sRGB) else { return }
                result.stringValue = String(format: "RGB %.2f / %.2f / %.2f · alpha %.2f", color.redComponent, color.greenComponent, color.blueComponent, color.alphaComponent)
            }
            panel.orderFront(nil)
            result.stringValue = "Color panel opened"
        }
    },
    ControlSpec("Font Panel", "NSFontPanel", "Expose the shared system typography picker for editable content.") { c in
        let preview = NSTextView(frame: .zero); preview.string = "Select this line, then pick a font."
        preview.font = .systemFont(ofSize: 13); preview.isRichText = true; preview.usesFontPanel = true
        preview.delegate = c.retain(TextEvents(c.update))
        return stack([launchRow(c, ["Show Fonts…"]) { _, sender, result in
            // Font actions follow the responder chain; no page-owned target is installed.
            sender.window?.makeFirstResponder(preview)
            preview.selectAll(nil); NSFontManager.shared.orderFrontFontPanel(nil)
            result.stringValue = "Font panel opened · changes apply to the sample"
        }, sized(preview, 365, 40)], .vertical)
    }
])
