// The SwiftUI twin of Lawh's controls gallery (demo/gallery, src/demos/gallery/gallery.byn): the same controls, sizes
// and texts in SwiftUI views, hosted in an NSWindow (NSHostingView) so the shared flags and scripted run of
// shared/twin.swift apply as they do to the AppKit twin. SwiftUI has no stand-alone scroll bar; that control is
// missing here, and the AX comparison shows it. Build: native-twins/macos/build.sh.
import AppKit
import SwiftUI

final class Model: ObservableObject {
    @Published var status: String
    @Published var name = "hello"
    @Published var notes = "line one\nline two"
    @Published var wrap = false
    @Published var preview = true
    @Published var zoom = 0.5
    @Published var more = true
    @Published var hiddenFiles = false
    @Published var copies = 1
    @Published var day = DateComponents(calendar: Calendar(identifier: .gregorian), year: 2026, month: 12, day: 24).date!
    @Published var alarm = Calendar.current.date(bySettingHour: 17, minute: 41, second: 0, of: Date())!
    @Published var theme = "theme-light"
    @Published var bold = false
    @Published var italic = false
    @Published var underline = false
    @Published var paper = "page-letter"
    @Published var sheet = false
    @Published var popover = false
    @Published var newName = "hello"
    init(_ ready: String) { status = ready }
}

/// A file of the two grids, by the message of its name.
struct FileRow: Identifiable { let id: String }
let files = ["grid-file-report", "grid-file-notes", "grid-file-picture", "grid-file-archive"].map { FileRow(id: $0) }

/// AppKit's search field: SwiftUI has one only in a toolbar or sidebar (`searchable`).
struct SearchField: NSViewRepresentable {
    let name: String
    func makeNSView(context: Context) -> NSSearchField {
        let field = NSSearchField()
        field.setAccessibilityLabel(name)
        return field
    }
    func updateNSView(_ field: NSSearchField, context: Context) { field.setAccessibilityLabel(name) }
}

/// AppKit's combo box: SwiftUI has none.
struct ComboBox: NSViewRepresentable {
    let name: String
    let items: [String]
    func makeNSView(context: Context) -> NSComboBox {
        let box = NSComboBox()
        box.addItems(withObjectValues: items)
        box.stringValue = "Menlo"
        box.setAccessibilityLabel(name)
        return box
    }
    func updateNSView(_ box: NSComboBox, context: Context) { box.setAccessibilityLabel(name) }
}

struct GalleryView: View {
    let c: Catalog
    @ObservedObject var m: Model

    func press() { m.status = c.t("status-event", ["event": "press"]) }

    func section<V: View>(_ key: String, @ViewBuilder _ body: () -> V) -> some View {
        VStack(alignment: .leading, spacing: 8) { Text(c.t(key)); body() }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(c.t("heading"))
                ForEach(["switch-english", "switch-arabic", "switch-pseudo-long", "switch-pseudo-rtl"], id: \.self) { k in
                    Button(c.t(k), action: press)
                }
            }
            .padding(.horizontal, 12)
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    section("section-text") {
                        Text(c.t("sample-label")).fixedSize(horizontal: false, vertical: true)
                        TextField(c.t("field-name"), text: $m.name).accessibilityLabel(c.t("field-name"))
                        SearchField(name: c.t("search-files"))
                        TextEditor(text: $m.notes).frame(height: 70).border(Color.secondary)
                            .accessibilityLabel(c.t("area-notes"))
                    }
                    section("section-choices") {
                        Button(c.t("button-press"), action: press)
                        Toggle(c.t("checkbox-wrap"), isOn: $m.wrap).toggleStyle(.checkbox)
                        Button(kitWords[c.rtl ? "ar" : "en"]!["undo"]!, action: press)
                    }
                    section("section-media") {
                        HStack(spacing: 8) {
                            Rectangle().fill(Color.primary).frame(width: 12, height: 12).padding(2)
                                .accessibilityElement().accessibilityAddTraits(.isImage).accessibilityLabel(c.t("icon-name"))
                            Image(nsImage: checkerboard()).accessibilityLabel(c.t("image-name"))
                            Rectangle().fill(Color(nsColor: canvasFill)).border(Color(nsColor: canvasBorder))
                                .frame(width: 64, height: 32)
                                .accessibilityElement().accessibilityAddTraits(.isImage).accessibilityLabel(c.t("canvas-name"))
                        }
                    }
                    section("section-collections") {
                        List(1...20, id: \.self) { n in Text(c.t("list-row", ["number": String(n)])) }
                            .frame(height: 130).accessibilityLabel(c.t("list-name"))
                        HSplitView { Text(c.t("pane-first")).frame(maxWidth: .infinity); Text(c.t("pane-second")).frame(maxWidth: .infinity) }
                            .frame(height: 60)
                    }
                    section("section-grids") {
                        Table(of: FileRow.self) {
                            TableColumn(c.t("grid-name")) { Text(c.t($0.id)) }.width(180)
                            TableColumn(c.t("grid-kind")) { _ in Text(c.t("grid-detail")) }.width(120)
                        } rows: {
                            Section(c.t("grid-group-today")) { TableRow(files[0]); TableRow(files[1]) }
                            Section(c.t("grid-group-yesterday")) { TableRow(files[2]); TableRow(files[3]) }
                        }
                        .frame(height: 160).accessibilityLabel(c.t("grouped-grid-name"))
                        ScrollView {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))]) {
                                ForEach(files) { file in
                                    VStack { Image(nsImage: checkerboard()).accessibilityHidden(true); Text(c.t(file.id)) }
                                }
                            }
                        }
                        .frame(height: 160).accessibilityElement(children: .contain).accessibilityLabel(c.t("icon-grid-name"))
                    }
                    section("section-feedback") {
                        ProgressView(value: 0.0).frame(width: 200).accessibilityLabel(c.t("progress-name"))
                        ProgressView().controlSize(.small).accessibilityLabel(c.t("spinner-name"))
                    }
                    section("section-overlays") {
                        Menu(c.t("open-menu")) { Button(c.t("open-menu"), action: press) }.fixedSize()
                        Button(c.t("open-tip"), action: press)
                        Button(c.t("open-dialog"), action: press)
                        Button(c.t("open-sheet")) { m.sheet = true }
                        Button(c.t("open-popover")) { m.popover = true }.popover(isPresented: $m.popover, arrowEdge: .bottom) {
                            VStack(alignment: .leading, spacing: 8) {
                                Toggle(c.t("toggle-preview"), isOn: $m.preview).toggleStyle(.switch)
                                Slider(value: $m.zoom, in: 0...1).frame(width: 200).accessibilityLabel(c.t("zoom-name"))
                            }.padding(12)
                        }
                    }
                    section("section-options") {
                        Toggle(c.t("toggle-preview"), isOn: $m.preview).toggleStyle(.switch)
                        Picker(c.t("theme-name"), selection: $m.theme) {
                            ForEach(["theme-light", "theme-dark", "theme-auto"], id: \.self) { Text(c.t($0)).tag($0) }
                        }.pickerStyle(.segmented).labelsHidden().fixedSize()
                        ControlGroup {
                            Toggle(c.t("style-bold"), isOn: $m.bold)
                            Toggle(c.t("style-italic"), isOn: $m.italic)
                            Toggle(c.t("style-underline"), isOn: $m.underline)
                        }.accessibilityLabel(c.t("style-name")).fixedSize()
                        Picker(c.t("page-name"), selection: $m.paper) {
                            ForEach(["page-letter", "page-a4"], id: \.self) { Text(c.t($0)).tag($0) }
                        }.pickerStyle(.radioGroup).labelsHidden()
                        TabView {
                            Text("").tabItem { Text(c.t("pane-general")) }
                            Text("").tabItem { Text(c.t("pane-advanced")) }
                        }.frame(width: 240, height: 60).accessibilityLabel(c.t("pane-name"))
                        TabView {
                            Text("").tabItem { Text(c.t("document-report")) }
                            Text("").tabItem { Text(c.t("document-budget")) }
                            Text("").tabItem { Text(c.t("document-notes")) }
                        }.frame(width: 320, height: 60).accessibilityLabel(c.t("documents-name"))
                        Slider(value: $m.zoom, in: 0...1).frame(width: 200).accessibilityLabel(c.t("zoom-name"))
                        HStack(spacing: 4) {
                            TextField(c.t("copies-name"), value: $m.copies, format: .number).labelsHidden().frame(width: 48)
                                .accessibilityLabel(c.t("copies-name"))
                            Stepper(c.t("copies-name"), value: $m.copies, in: 1...99).labelsHidden()
                        }
                        ComboBox(name: c.t("font-name"), items: ["Courier", "Menlo", "Monaco"]).fixedSize()
                        Gauge(value: 0.8) { Text(c.t("disk-name")) }.gaugeStyle(.accessoryLinearCapacity).tint(.yellow)
                            .labelsHidden().frame(width: 200)
                        DatePicker(c.t("day-name"), selection: $m.day, displayedComponents: .date).datePickerStyle(.graphical).labelsHidden()
                        DatePicker(c.t("due-name"), selection: $m.day, displayedComponents: .date).datePickerStyle(.field).labelsHidden()
                        DatePicker(c.t("alarm-name"), selection: $m.alarm, displayedComponents: .hourAndMinute).datePickerStyle(.field).labelsHidden()
                        DisclosureGroup(c.t("more-options"), isExpanded: $m.more) {
                            Toggle(c.t("hidden-files"), isOn: $m.hiddenFiles)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.bottom, 12)
            }
            Text(m.status).padding(.horizontal, 12).padding(.vertical, 2)
        }
        .padding(.top, 12)
        .sheet(isPresented: $m.sheet) {
            VStack(alignment: .leading, spacing: 8) {
                Text(c.t("sheet-name"))
                TextField(c.t("sheet-name"), text: $m.newName).frame(width: 380).accessibilityLabel(c.t("sheet-name"))
                HStack {
                    Spacer()
                    Button(kitWords[c.rtl ? "ar" : "en"]!["cancel"]!) { m.sheet = false; press() }.keyboardShortcut(.cancelAction)
                    Button(c.t("sheet-accept")) { m.sheet = false; press() }.keyboardShortcut(.defaultAction)
                }
            }
            .padding(20)
            .environment(\.layoutDirection, c.rtl ? .rightToLeft : .leftToRight)
        }
        .environment(\.layoutDirection, c.rtl ? .rightToLeft : .leftToRight)
    }
}

let options = TwinOptions.parse(CommandLine.arguments)
let catalog = Catalog(options)
let model = Model(catalog.t("status-ready"))
let view = NSHostingView(rootView: GalleryView(c: catalog, m: model))
let host = TwinHost(options, title: catalog.t("window-title"), content: view)
host.run()
