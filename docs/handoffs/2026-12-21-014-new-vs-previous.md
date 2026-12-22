# Plan 014: new code versus previous code

Base: `a35a6e1f` (the task-start merge). Code, tests, demos and golden changes in the working tree; untracked focused tests and the new golden are appended. The generated embedded-golden hex in `tests/ui-goldens-cases.test.byn` is omitted; regenerate it with `bash scripts/gen-goldens.sh ui-embed`.

```diff
diff --git a/docs/lessons/for-ai.md b/docs/lessons/for-ai.md
index e4bb3938..da5e1793 100644
--- a/docs/lessons/for-ai.md
+++ b/docs/lessons/for-ai.md
@@ -192,3 +192,6 @@ next agent doesn't hit it. Keep entries true; delete stale ones.
 - 2026-12-21 (plan 012 item 12, Bayān 0.5.7) A module-level `Rgba spRed => …` is BYN1012/BYN1005: a value needs a function (`Rgba spRed() => …`); a parameter is declared `i64 k`, never `k: i64` (BYN1043), though a call names it `k: x`. `pipeline.setRuns` overwrites every run's colour with the node's ink, so a label drawn in several colours calls `renderer.setRuns` itself and re-places when its ink changes (`UiText.spanPlaced`); a node's extra rects (`setRects`) must be declared as damage (`setDamage`) before they shrink, or the old bands stay on screen.
 
 - 2026-12-21 (plan 012 item 13, app stylesheet call, Bayān 0.5.7; unfinished, no code landed) What stops `kit.css` building a run-time `Sheet` inside `Compiler`: an import cycle is BYN2010 (`kit.css` ↔ `kit.ui.style`), so only `kit.css` can import `kit.ui.style`. A qualified struct literal (`style.Compound { … }`) does not parse, and an aliased import hides every unqualified name of that module; a name both modules export (`Compound`, `Step`, `Relation`) is solved by a type alias: `type StyleCompound = style.Compound` (the module's last path segment). A struct holding a `List` is implicitly unique: no copy (BYN2780), no move out of its field or of a list element (BYN2782); move whole lists with `.take()`, get owned elements with `removeLast()`. A `move` parameter is immutable (BYN2104). Anything derived from a `ref` to a local value is a borrow that cannot be returned (BYN3003): own the `ISheetSource` in the function that keeps the result (as `Ui.addStylesheet` would). A second `ref` or `move` parameter needs a particle (`through ref`, `to move`), and a particle may not be used twice. `bayan check <file>` on a scratch dir with a copy of `package.byn` and one-file modules probes syntax in ~2 s; `bayan test` takes 3.5 min and shows 20 errors at a time.
+- 2026-12-21 (plan 014): `local/lawh` is a library, so `$B build` is not the verification command; run `B=$(bash scripts/install-bayan.sh) && "$B" test` (and `bash scripts/l10n-check.sh` for generated catalogs).
+- 2026-12-21 (plan 014): icon geometry counts icon rows while `ICells`, selection and AX use model rows; map model → icon in painting damage, hit-testing, reveal, row rects and AX, and test those edges separately.
+- 2026-12-21 (plan 014): group text needs a per-row run independent of the display-column window; ordinary cell invalidation/reshape must not re-ask it on a horizontal scroll. A `GridGeometry` holding `edges` is unique, so copy it explicitly with `uiGridGeometryCopy` rather than `let geo = ui.grids[k].geo`.
diff --git a/docs/plans/2026-12-21-014-grid-group-headers-icon-view.md b/docs/plans/2026-12-21-014-grid-group-headers-icon-view.md
index b8e046cf..4f0f839f 100644
--- a/docs/plans/2026-12-21-014-grid-group-headers-icon-view.md
+++ b/docs/plans/2026-12-21-014-grid-group-headers-icon-view.md
@@ -34,7 +34,7 @@ Missing:
 ## Progress
 
 - [x] T1: Add icons mode to GridMode
-- [x] T2: Render group header rows (basic implementation with rowKind support in GridWindow)
+- [x] T2: Render basic group header rows (rowKind support in GridWindow; sticky overlay is a follow-up in `work/todo.md`)
 - [x] T2a: Fixed group header text to use model column 0 (R27)
 - [x] T2b: Fixed rowKinds preservation for cached rows
 - [x] T3: Icon view geometry (iconCellWidth, iconCellHeight, iconsPerRow, iconRow, iconColumn, iconRect, iconLabelRect)
@@ -43,14 +43,15 @@ Missing:
 - [x] T4: Icon view painting (basic implementation - icons arranged in grid, each model row as icon)
 - [x] T4a: Fixed ghost icons past modelRowCount
 - [x] T4b: Skip group headers in fills/grid lines in icon mode
-- [x] T5: GridOrder integration (existing infrastructure works)
+- [x] T5: GridOrder integration in table mode (group-aware icon layout is a follow-up in `work/todo.md`)
 - [x] T6: Public API (setGridMode, setIconSize, setIconSpacing, setIconLabelHeight)
 - [x] T6a: Fixed setGridMode to update state.mode
 - [x] T6b: Selection support for icon mode (treat .icons as row-based)
 - [x] T6c: Fixed uiGridReveal and uiGridRowRect for icon mode
 - [x] T6d: Fixed focusCell for icon mode
-- [ ] T7: Tests
-- [ ] T8: Demo updates
+- [x] T7: Tests — geometry, paint/damage, RTL, selection/rubber band, navigation/copy, AX; 2,791 tests pass
+- [x] T8: Demo updates — localized grouped and icon grids, UI tests and `gallery-grids` golden
+- [ ] T9: Icon image support through `ICells` and real images in the gallery (replacing the bordered placeholders)
 
 ## Tasks
 
diff --git a/src/demos/gallery/gallery.byn b/src/demos/gallery/gallery.byn
index ba2f9fd4..1d5787de 100644
--- a/src/demos/gallery/gallery.byn
+++ b/src/demos/gallery/gallery.byn
@@ -59,6 +59,8 @@ LocaleLoad stopPlan() uses alloc => LocaleLoad { generation: 0, languages: List<
 /// The gallery's controls and state; the list's rows are bound from here.
 public struct Gallery : IRows {
     NodeId status
+    NodeId groupedGrid
+    NodeId iconGrid
     NodeId progress
     NodeId openMenu
     NodeId openTip
@@ -130,6 +132,23 @@ public struct Gallery : IRows {
         let secondLabel = ui.label(Msg.paneSecond(), to: second)
         ui.table.setTestId(secondLabel, to: "pane-second") catch {}
 
+        let grids = Gallery.section(ref ui, for: "section-grids", as: Msg.sectionGrids(), to: content)
+        var groupedColumns = List<GridColumn>()
+        groupedColumns.append(GridColumn { title: Msg.gridName(), width: 180.0 })
+        groupedColumns.append(GridColumn { title: Msg.gridKind(), width: 120.0 })
+        let groupedGrid = ui.grid(to: grids, from: move groupedColumns, by: 22.0, as: GridMode.cells)
+        ui.table.setTestId(groupedGrid, to: "grouped-grid") catch {}
+        ui.setSize(groupedGrid, to: 360.0, by: 160.0)
+        var iconColumns = List<GridColumn>()
+        iconColumns.append(GridColumn { title: Msg.gridName(), width: 100.0 })
+        let iconGrid = ui.grid(to: grids, from: move iconColumns, by: 20.0, as: GridMode.icons)
+        ui.table.setTestId(iconGrid, to: "icon-grid") catch {}
+        ui.setIconSize(iconGrid, to: 48.0)
+        ui.setIconSpacing(iconGrid, to: 12.0, by: 10.0)
+        ui.setIconLabelHeight(iconGrid, to: 18.0)
+        ui.setGridHeader(iconGrid, shown: false)
+        ui.setSize(iconGrid, to: 360.0, by: 180.0)
+
         let feedback = Gallery.section(ref ui, for: "section-feedback", as: Msg.sectionFeedback(), to: content)
         let progress = ui.progress(to: feedback, value: 0.0)
         ui.table.setTestId(progress, to: "progress") catch {}
@@ -147,8 +166,8 @@ public struct Gallery : IRows {
         let status = control.statusBar(ref ui, to: ui.root, as: Msg.statusReady())
         let message = ui.table.firstChild(status) catch null
         ui.table.setTestId(message ?? status, to: "status-text") catch {}
-        return Gallery { status: status, progress: progress, openMenu: openMenu, openTip: openTip, openDialog: openDialog,
-                         closers: List<i64>() }
+        return Gallery { status: status, groupedGrid: groupedGrid, iconGrid: iconGrid, progress: progress,
+                         openMenu: openMenu, openTip: openTip, openDialog: openDialog, closers: List<i64>() }
     }
 
     /// A column of `heading` under `parent`, its test id `id`; returns the column.
@@ -278,6 +297,65 @@ public struct Gallery : IRows {
     }
 }
 
+/// The two grids' cells. Resolved strings are refreshed only when the locale generation changes; `text` may return
+/// these fields because `GridWindow` copies what it keeps.
+struct GalleryCells : ICells {
+    NodeId grouped
+    NodeId icons
+    i64 generation = -1
+    string today = ""
+    string yesterday = ""
+    string report = ""
+    string notes = ""
+    string picture = ""
+    string archive = ""
+    string detail = ""
+
+    void sync(ref this, ref Ui ui) uses alloc {
+        return if generation == ui.localeGeneration
+        generation = ui.localeGeneration
+        today = ui.catalogs.resolve(Msg.gridGroupToday(), for: ui.locale).text.copy()
+        yesterday = ui.catalogs.resolve(Msg.gridGroupYesterday(), for: ui.locale).text.copy()
+        report = ui.catalogs.resolve(Msg.gridFileReport(), for: ui.locale).text.copy()
+        notes = ui.catalogs.resolve(Msg.gridFileNotes(), for: ui.locale).text.copy()
+        picture = ui.catalogs.resolve(Msg.gridFilePicture(), for: ui.locale).text.copy()
+        archive = ui.catalogs.resolve(Msg.gridFileArchive(), for: ui.locale).text.copy()
+        detail = ui.catalogs.resolve(Msg.gridDetail(), for: ui.locale).text.copy()
+    }
+
+    public i64 rowCount(NodeId grid) {
+        return 6 if grid == grouped
+        return 4 if grid == icons
+        return 0
+    }
+
+    public i64 columnCount(NodeId grid) {
+        return 2 if grid == grouped
+        return 1 if grid == icons
+        return 0
+    }
+
+    public RowKind rowKind(NodeId grid, at i64 row) {
+        return RowKind.group if grid == grouped && (row == 0 || row == 3)
+        return RowKind.data
+    }
+
+    public string text(ref this, NodeId grid, at i64 row, for i64 col) uses alloc {
+        if grid == grouped && (row == 0 || row == 3) {
+            return col == 0 ? (row == 0 ? today : yesterday) : ""
+        }
+        return detail if col > 0
+        var file = row
+        if grid == grouped {
+            file = row <= 2 ? row - 1 : row - 2
+        }
+        return report if file == 0
+        return notes if file == 1
+        return picture if file == 2
+        return archive
+    }
+}
+
 /// Prints the catalog reports (a missing or broken catalog) on stderr.
 void report(ref Ui ui) uses alloc, console {
     for line in ui.catalogs.takeReports() {
@@ -298,6 +376,7 @@ public void run(ref Platform p, from GallerySource source) uses alloc, console,
     ui.setLocale(first.locale())
     report(ref ui)
     var g = Gallery.build(ref ui)
+    var cells = GalleryCells { grouped: g.groupedGrid, icons: g.iconGrid }
     let requests = Channel<LocaleLoad>.open(capacity: 8)
     let steps = Channel<i64>.open(capacity: 64)
     let results = Channel<Catalogs>.open(capacity: 8)
@@ -329,7 +408,8 @@ public void run(ref Platform p, from GallerySource source) uses alloc, console,
                 }
             }
             loop.frame()
-            control.uiFrame(ref ui, to: ref p, through: ref g)
+            cells.sync(ref ui)
+            control.uiFrame(ref ui, to: ref p, through: ref g, for: ref cells)
             g.wantTicks(ref ui, to: ref p)
         }
         ask.send(stopPlan()) catch {}
diff --git a/src/demos/gallery/l10n-gen.byn b/src/demos/gallery/l10n-gen.byn
index 98780c3f..ff31f33b 100644
--- a/src/demos/gallery/l10n-gen.byn
+++ b/src/demos/gallery/l10n-gen.byn
@@ -24,6 +24,8 @@ public struct Msg {
     public static Text sectionMedia() uses alloc => Text.message("section-media", as: List<Arg>())
     /// Heading of the section showing a list and a split view. Up to 24 characters.
     public static Text sectionCollections() uses alloc => Text.message("section-collections", as: List<Arg>())
+    /// Heading of the section showing grids with group headers and an icon view. Up to 24 characters.
+    public static Text sectionGrids() uses alloc => Text.message("section-grids", as: List<Arg>())
     /// Heading of the section showing a progress bar, a spinner and a scroll bar. Up to 24 characters.
     public static Text sectionFeedback() uses alloc => Text.message("section-feedback", as: List<Arg>())
     /// Heading of the section with buttons that open a menu, a tip and a dialog. Up to 24 characters.
@@ -54,6 +56,19 @@ public struct Msg {
     public static Text paneFirst() uses alloc => Text.message("pane-first", as: List<Arg>())
     /// Label in the second (end-side) pane of a split view. Up to 16 characters.
     public static Text paneSecond() uses alloc => Text.message("pane-second", as: List<Arg>())
+    /// Grid column titles. One word each.
+    public static Text gridName() uses alloc => Text.message("grid-name", as: List<Arg>())
+    public static Text gridKind() uses alloc => Text.message("grid-kind", as: List<Arg>())
+    /// Group headers in the grid demo. One word each.
+    public static Text gridGroupToday() uses alloc => Text.message("grid-group-today", as: List<Arg>())
+    public static Text gridGroupYesterday() uses alloc => Text.message("grid-group-yesterday", as: List<Arg>())
+    /// File names in the grid and icon demos.
+    public static Text gridFileReport() uses alloc => Text.message("grid-file-report", as: List<Arg>())
+    public static Text gridFileNotes() uses alloc => Text.message("grid-file-notes", as: List<Arg>())
+    public static Text gridFilePicture() uses alloc => Text.message("grid-file-picture", as: List<Arg>())
+    public static Text gridFileArchive() uses alloc => Text.message("grid-file-archive", as: List<Arg>())
+    /// The second column's kind for every file in the grid demo. One word.
+    public static Text gridDetail() uses alloc => Text.message("grid-detail", as: List<Arg>())
     /// Button that opens the edit menu below it. Up to 16 characters.
     public static Text openMenu() uses alloc => Text.message("open-menu", as: List<Arg>())
     /// Button that shows a tip beside it. Up to 16 characters.
@@ -73,5 +88,5 @@ public struct Msg {
         list.append(Arg.text("event", as: event))
         return Text.message("status-event", as: list.take())
     }
-    public static Catalog sourceCatalog() uses alloc => Catalog.load("## Window\n\n# Window title of the controls gallery demo. Shown in the title bar; up to 40 characters.\nwindow-title = Lawh — every control\n\n# Heading at the top of the gallery window. Up to 30 characters.\nheading = Every control\n\n## Language switch\n\n# Button that switches the gallery to English. Always the language's own name, in that language.\nswitch-english = English\n\n# Button that switches the gallery to Arabic. Always the language's own name, in that language.\nswitch-arabic = العربية\n\n# Button that switches the gallery to the long pseudo-language: accented text, bracketed and padded about 30% longer,\n# to find clipped or untranslated text. Up to 16 characters.\nswitch-pseudo-long = Pseudo (long)\n\n# Button that switches the gallery to the right-to-left pseudo-language: English reversed and the layout mirrored,\n# to find layout that does not mirror. Up to 16 characters.\nswitch-pseudo-rtl = Pseudo (RTL)\n\n## Section headings\n\n# Heading of the section showing a label, a text field and a text area. Up to 24 characters.\nsection-text = Text\n\n# Heading of the section showing buttons and a checkbox. Up to 24 characters.\nsection-choices = Buttons and choices\n\n# Heading of the section showing an icon, an image and a drawing. Up to 24 characters.\nsection-media = Pictures\n\n# Heading of the section showing a list and a split view. Up to 24 characters.\nsection-collections = Lists and panes\n\n# Heading of the section showing a progress bar, a spinner and a scroll bar. Up to 24 characters.\nsection-feedback = Progress\n\n# Heading of the section with buttons that open a menu, a tip and a dialog. Up to 24 characters.\nsection-overlays = Menus and dialogs\n\n## Controls\n\n# A sample paragraph that wraps when the window gets narrow. Any length; it should read naturally.\nsample-label = A label wraps when the window narrows, and mixed text such as مرحبا بالعالم keeps its order.\n\n# Accessibility name of a one-line text field for a person's name. One or two words.\nfield-name = Name\n\n# Accessibility name of a multi-line text field for notes. One or two words.\narea-notes = Notes\n\n# Button that does nothing but show it was pressed. Up to 16 characters.\nbutton-press = Press me\n\n# Checkbox label: an on/off setting for wrapping long lines. Up to 24 characters.\ncheckbox-wrap = Wrap long lines\n\n# Accessibility name of a small square icon. Not drawn; one or two words.\nicon-name = Square\n\n# Accessibility name of a small grey picture. Not drawn; one or two words.\nimage-name = Picture\n\n# Accessibility name of a drawing area. Not drawn; one or two words.\ncanvas-name = Drawing\n\n# One row of a sample list; $number is the row's number, starting at 1. Up to 16 characters.\nlist-row = Row { NUMBER($number) }\n\n# Label in the first (start-side) pane of a split view. Up to 16 characters.\npane-first = First pane\n\n# Label in the second (end-side) pane of a split view. Up to 16 characters.\npane-second = Second pane\n\n## Overlays\n\n# Button that opens the edit menu below it. Up to 16 characters.\nopen-menu = Edit menu\n\n# Button that shows a tip beside it. Up to 16 characters.\nopen-tip = Show a tip\n\n# A tip shown beside the button that opened it. One short sentence.\ntip-text = A tip sits beside the button it explains.\n\n# Button that opens a dialog. Up to 16 characters.\nopen-dialog = Open a dialog\n\n# The question in the dialog, answered with OK or Cancel. One short sentence.\ndialog-question = Discard the changes?\n\n## Status bar\n\n# Status bar text before anything happened. One or two words.\nstatus-ready = Ready\n\n# Status bar text after a control was used; $event is the control's event name (press, select, scroll, command). Up to\n# 40 characters.\nstatus-event = Last event: { $event }\n", for: "en", as: "src/demos/gallery/locales/en.ftl")
+    public static Catalog sourceCatalog() uses alloc => Catalog.load("## Window\n\n# Window title of the controls gallery demo. Shown in the title bar; up to 40 characters.\nwindow-title = Lawh — every control\n\n# Heading at the top of the gallery window. Up to 30 characters.\nheading = Every control\n\n## Language switch\n\n# Button that switches the gallery to English. Always the language's own name, in that language.\nswitch-english = English\n\n# Button that switches the gallery to Arabic. Always the language's own name, in that language.\nswitch-arabic = العربية\n\n# Button that switches the gallery to the long pseudo-language: accented text, bracketed and padded about 30% longer,\n# to find clipped or untranslated text. Up to 16 characters.\nswitch-pseudo-long = Pseudo (long)\n\n# Button that switches the gallery to the right-to-left pseudo-language: English reversed and the layout mirrored,\n# to find layout that does not mirror. Up to 16 characters.\nswitch-pseudo-rtl = Pseudo (RTL)\n\n## Section headings\n\n# Heading of the section showing a label, a text field and a text area. Up to 24 characters.\nsection-text = Text\n\n# Heading of the section showing buttons and a checkbox. Up to 24 characters.\nsection-choices = Buttons and choices\n\n# Heading of the section showing an icon, an image and a drawing. Up to 24 characters.\nsection-media = Pictures\n\n# Heading of the section showing a list and a split view. Up to 24 characters.\nsection-collections = Lists and panes\n\n# Heading of the section showing grids with group headers and an icon view. Up to 24 characters.\nsection-grids = Grids\n\n# Heading of the section showing a progress bar, a spinner and a scroll bar. Up to 24 characters.\nsection-feedback = Progress\n\n# Heading of the section with buttons that open a menu, a tip and a dialog. Up to 24 characters.\nsection-overlays = Menus and dialogs\n\n## Controls\n\n# A sample paragraph that wraps when the window gets narrow. Any length; it should read naturally.\nsample-label = A label wraps when the window narrows, and mixed text such as مرحبا بالعالم keeps its order.\n\n# Accessibility name of a one-line text field for a person's name. One or two words.\nfield-name = Name\n\n# Accessibility name of a multi-line text field for notes. One or two words.\narea-notes = Notes\n\n# Button that does nothing but show it was pressed. Up to 16 characters.\nbutton-press = Press me\n\n# Checkbox label: an on/off setting for wrapping long lines. Up to 24 characters.\ncheckbox-wrap = Wrap long lines\n\n# Accessibility name of a small square icon. Not drawn; one or two words.\nicon-name = Square\n\n# Accessibility name of a small grey picture. Not drawn; one or two words.\nimage-name = Picture\n\n# Accessibility name of a drawing area. Not drawn; one or two words.\ncanvas-name = Drawing\n\n# One row of a sample list; $number is the row's number, starting at 1. Up to 16 characters.\nlist-row = Row { NUMBER($number) }\n\n# Label in the first (start-side) pane of a split view. Up to 16 characters.\npane-first = First pane\n\n# Label in the second (end-side) pane of a split view. Up to 16 characters.\npane-second = Second pane\n\n# Grid column titles. One word each.\ngrid-name = Name\ngrid-kind = Kind\n\n# Group headers in the grid demo. One word each.\ngrid-group-today = Today\ngrid-group-yesterday = Yesterday\n\n# File names in the grid and icon demos.\ngrid-file-report = Report.pdf\ngrid-file-notes = Notes.txt\ngrid-file-picture = Picture.jpeg\ngrid-file-archive = Archive.zip\n\n# The second column's kind for every file in the grid demo. One word.\ngrid-detail = Document\n\n## Overlays\n\n# Button that opens the edit menu below it. Up to 16 characters.\nopen-menu = Edit menu\n\n# Button that shows a tip beside it. Up to 16 characters.\nopen-tip = Show a tip\n\n# A tip shown beside the button that opened it. One short sentence.\ntip-text = A tip sits beside the button it explains.\n\n# Button that opens a dialog. Up to 16 characters.\nopen-dialog = Open a dialog\n\n# The question in the dialog, answered with OK or Cancel. One short sentence.\ndialog-question = Discard the changes?\n\n## Status bar\n\n# Status bar text before anything happened. One or two words.\nstatus-ready = Ready\n\n# Status bar text after a control was used; $event is the control's event name (press, select, scroll, command). Up to\n# 40 characters.\nstatus-event = Last event: { $event }\n", for: "en", as: "src/demos/gallery/locales/en.ftl")
 }
diff --git a/src/demos/gallery/locales/ar.ftl b/src/demos/gallery/locales/ar.ftl
index f06ada7e..d515fdbd 100644
--- a/src/demos/gallery/locales/ar.ftl
+++ b/src/demos/gallery/locales/ar.ftl
@@ -8,6 +8,7 @@ section-text = النص
 section-choices = الأزرار والخيارات
 section-media = الصور
 section-collections = القوائم والألواح
+section-grids = الشبكات
 section-feedback = التقدّم
 section-overlays = القوائم والحوارات
 sample-label = يلتفّ النص حين تضيق النافذة، ويحفظ النص المختلط مثل Hello world ترتيبه.
@@ -21,6 +22,15 @@ canvas-name = رسم
 list-row = الصف { NUMBER($number) }
 pane-first = اللوح الأول
 pane-second = اللوح الثاني
+grid-name = الاسم
+grid-kind = النوع
+grid-group-today = اليوم
+grid-group-yesterday = الأمس
+grid-file-report = تقرير.pdf
+grid-file-notes = ملاحظات.txt
+grid-file-picture = صورة.jpeg
+grid-file-archive = أرشيف.zip
+grid-detail = مستند
 open-menu = قائمة التحرير
 open-tip = أظهر تلميحًا
 tip-text = يظهر التلميح بجانب الزر الذي يشرحه.
diff --git a/src/demos/gallery/locales/en.ftl b/src/demos/gallery/locales/en.ftl
index 346b6197..6a11168e 100644
--- a/src/demos/gallery/locales/en.ftl
+++ b/src/demos/gallery/locales/en.ftl
@@ -36,6 +36,9 @@ section-media = Pictures
 # Heading of the section showing a list and a split view. Up to 24 characters.
 section-collections = Lists and panes
 
+# Heading of the section showing grids with group headers and an icon view. Up to 24 characters.
+section-grids = Grids
+
 # Heading of the section showing a progress bar, a spinner and a scroll bar. Up to 24 characters.
 section-feedback = Progress
 
@@ -77,6 +80,23 @@ pane-first = First pane
 # Label in the second (end-side) pane of a split view. Up to 16 characters.
 pane-second = Second pane
 
+# Grid column titles. One word each.
+grid-name = Name
+grid-kind = Kind
+
+# Group headers in the grid demo. One word each.
+grid-group-today = Today
+grid-group-yesterday = Yesterday
+
+# File names in the grid and icon demos.
+grid-file-report = Report.pdf
+grid-file-notes = Notes.txt
+grid-file-picture = Picture.jpeg
+grid-file-archive = Archive.zip
+
+# The second column's kind for every file in the grid demo. One word.
+grid-detail = Document
+
 ## Overlays
 
 # Button that opens the edit menu below it. Up to 16 characters.
diff --git a/src/demos/goldens/goldens.byn b/src/demos/goldens/goldens.byn
index 31867d09..33090fdb 100644
--- a/src/demos/goldens/goldens.byn
+++ b/src/demos/goldens/goldens.byn
@@ -19,6 +19,7 @@ public struct UiGoldens {
         n.append("window-wide")
         n.append("window-narrow-accent")
         n.append("gallery-en")
+        n.append("gallery-grids")
         return n
     }
 
@@ -50,6 +51,11 @@ public struct UiGoldens {
             gallery.run(ref p, from: GallerySource { arabic: "" })
             return UiGoldens.last(p.calls.span, at: 900, by: 640)
         }
+        if name == "gallery-grids" {
+            var p = UiTest.fake("scroll:0x-780@450x300", at: 900.0, by: 640.0)
+            gallery.run(ref p, from: GallerySource { arabic: "" })
+            return UiGoldens.last(p.calls.span, at: 900, by: 640)
+        }
         panic($"UiGoldens: no golden `{name}`")
     }
 
diff --git a/src/kit/ui/control/grid-access.byn b/src/kit/ui/control/grid-access.byn
index f8308a51..0848c05a 100644
--- a/src/kit/ui/control/grid-access.byn
+++ b/src/kit/ui/control/grid-access.byn
@@ -45,6 +45,10 @@ void uiGridAccessOne(ref Ui ui, at i64 k, to ref List<AxNode> tree, for i64 at)
     let g = uiGridShape(ref ui, at: k)
     let cellsMode = ui.grids[k].mode == .cells
     let active = ui.grids[k].selection.active
+    if ui.grids[k].mode == .icons {
+        uiGridIconAccess(ref ui, at: k, to: ref tree, for: at, through: geo)
+        return
+    }
     tree[at].role = isTree ? Role.tree : Role.table
     tree[at].caps.place = AxPlace { index: 0, count: rows, level: 0 }
     tree[at].help = ""
@@ -88,6 +92,15 @@ void uiGridAccessOne(ref Ui ui, at i64 k, to ref List<AxNode> tree, for i64 at)
         held.append(r) if r >= kr
     }
     for r in held {
+        if ui.grids[k].window.holdsGroup(r) {
+            continue if n == 0
+            let top = geo.cell(r, at: 0)
+            tree.append(AxNode { id: id, key: uiGridAxKey(id.slot, at: r, for: -1), parent: parent, role: .group,
+                                 name: ui.grids[k].window.groupText(r).copy(), macRole: "AXGroup", testId: "",
+                                 frame: AxFrame { x: frame.x, y: frame.y + top.y, w: frame.w, h: top.h }, enabled: true, focused: false,
+                                 caps: AxCaps { place: AxPlace { index: r, count: rows, level: 0 } } })
+            continue
+        }
         continue if shown.length == 0 || !ui.grids[k].window.has(r, at: shown[0], for: ui.grids[k].order[shown[0]])
         let top = geo.cell(r, at: shown[0])
         var i64 level = 0
@@ -122,6 +135,47 @@ void uiGridAccessOne(ref Ui ui, at i64 k, to ref List<AxNode> tree, for i64 at)
     tree[at].focused = focused && !moved
 }
 
+/// Icon view's items, one AXCell per held model row. There are no table columns or header records in this mode.
+void uiGridIconAccess(ref Ui ui, at i64 k, to ref List<AxNode> tree, for i64 at, through GridGeometry geo) uses alloc {
+    let id = ui.grids[k].id
+    let frame = tree[at].frame
+    let focused = tree[at].focused
+    let rows = ui.grids[k].rowCount
+    let active = ui.grids[k].selection.active
+    tree[at].role = Role.table
+    tree[at].caps.place = AxPlace { index: 0, count: rows, level: 0 }
+    tree[at].help = ""
+    var moved = false
+    let rw = geo.rowWindow()
+    let per = geo.iconsPerRow()
+    for ir in rw.start..rw.end {
+        let start = ir * per
+        var end = start + per
+        end = rows if end > rows
+        for r in start..end {
+            continue if ui.grids[k].window.holdsGroup(r)
+            var d = i64(-1)
+            for candidate in 0..ui.grids[k].order.length {
+                if ui.grids[k].order[candidate] == 0 {
+                    d = candidate
+                    break
+                }
+            }
+            continue if d < 0 || !ui.grids[k].window.has(r, at: d, for: 0)
+            let icon = geo.iconRect(ir, at: geo.iconColumn(r))
+            let label = geo.iconLabelRect(ir, at: geo.iconColumn(r))
+            let itemFocus = focused && active.row == r
+            moved = moved || itemFocus
+            var caps = AxCaps { value: ui.grids[k].window.text(r, at: d).copy(), place: AxPlace { index: r, count: rows, level: 0 } }
+            caps.selected = GridSelect.rowSelected(ref ui.grids[k].selection, at: r)
+            tree.append(AxNode { id: id, key: uiGridAxKey(id.slot, at: r, for: -1), parent: i32(at), role: .cell,
+                                 name: "", testId: "", frame: AxFrame { x: frame.x + icon.x, y: frame.y + icon.y,
+                                 w: icon.w, h: icon.h + label.h }, enabled: true, focused: itemFocus, caps: caps })
+        }
+    }
+    tree[at].focused = focused && !moved
+}
+
 /// An assistive app's action (`EventKind.ax`) on a grid record (spec 017 R33), as NSTableView takes one: `select`
 /// and `focus` focus the grid and make the record's row (`.rows`) or cell (`.cells`) active and selected as a plain
 /// click does (posting `select`), and scroll to it; `show` (AXScrollToVisible) only scrolls to it. The scroll moves
@@ -140,6 +194,7 @@ bool uiGridAx(ref Ui ui, from PlatformEvent e, to ref Platform p) uses alloc {
     return false if k < 0 || row >= ui.grids[k].rowCount || row == uiGridAxHeaderRow || row == uiGridAxColumnRow
     let g = uiGridShape(ref ui, at: k)
     let cellsMode = ui.grids[k].mode == .cells
+    return false if e.key != "show" && ui.grids[k].window.holdsGroup(row)
     if e.key == "show" {
         ui.grids[k].reveal = GridCell { row: row, col: cellsMode && d >= 0 ? d : i64(-1) }
         ui.grids[k].dirty = true
diff --git a/src/kit/ui/control/grid-drag.byn b/src/kit/ui/control/grid-drag.byn
index 3ec4934f..2c0c9d4f 100644
--- a/src/kit/ui/control/grid-drag.byn
+++ b/src/kit/ui/control/grid-drag.byn
@@ -105,6 +105,29 @@ PlatformRect? uiGridTextBox(ref Ui ui, at i64 k, for i64 row, by i64 d) uses all
     let r = ui.grids[k].window.run(row, at: d)
     return null if r < 0 || !ui.grids[k].window.runs.entries[r].live
     let rtl = ui.grids[k].geo.rtl
+    if ui.grids[k].mode == .icons {
+        // Icon labels are centred below the image and middle-cut, not laid out as table cells.
+        let geo = uiGridGeometryCopy(ui.grids[k].geo)
+        let cell = GridPaint.pixels(geo.iconLabelRect(geo.iconRow(row), at: geo.iconColumn(row)), at: ui.grids[k].box)
+        let runWidth = ui.grids[k].window.runs.entries[r].width
+        let runCut = ui.grids[k].window.runs.entries[r].cut
+        let runRtl = ui.grids[k].window.runs.entries[r].rtl
+        let pad = ui.grids[k].look.padding
+        let avail = f64(cell.w) - 2.0 * pad
+        return null if avail <= 0.0
+        var atEnd = false
+        var centered = true
+        var width = runWidth
+        if runWidth > avail || runCut {
+            width = avail
+            atEnd = rtl != runRtl
+            centered = false
+        }
+        let atRight = atEnd != rtl
+        var left = atRight ? f64(cell.x + cell.w) - pad - width : f64(cell.x) + pad
+        left = f64(cell.x) + (f64(cell.w) - width) / 2.0 if centered
+        return PlatformRect { x: left, y: f64(cell.y), w: width, h: f64(cell.h) }
+    }
     var cell = GridPaint.pixels(ui.grids[k].geo.cell(row, at: d), at: ui.grids[k].box)
     if ui.grids[k].window.tree && d == ui.grids[k].window.treeColumn {
         let b = GridPaint.disclosureBox(cell, by: ui.grids[k].window.depth(row), as: ui.grids[k].look, through: ui.grids[k].geo)
@@ -140,8 +163,9 @@ PlatformRect? uiGridTextBox(ref Ui ui, at i64 k, for i64 row, by i64 d) uses all
 /// marquee. The grid drag is armed for the moves and the past-edge autoscroll (`uiGridDragStep`).
 void uiGridSweepStart(ref Ui ui, at i64 k, from PlatformEvent e, for i64 row, by bool marquee, to ref Platform p) uses alloc {
     let f = ui.pipeline.layout.factor
-    let x = e.x * f - f64(ui.grids[k].box.x)
+    var x = e.x * f - f64(ui.grids[k].box.x)
     let y = e.y * f - f64(ui.grids[k].box.y) - ui.grids[k].geo.headerHeight + ui.grids[k].geo.offsetBlock
+    x = ui.grids[k].geo.width - x if ui.grids[k].mode == .icons && ui.grids[k].geo.rtl
     if e.shift || e.cmd {
         ui.grids[k].sweepBase = uiGridSelectionCopy(ref ui.grids[k].selection)
     } else {
@@ -167,6 +191,10 @@ void uiGridSweepTo(ref Ui ui, at i64 k, by f64 x, as f64 y, to ref Platform p) u
     ui.grids[k].sweepX1 = x
     ui.grids[k].sweepY1 = y
     ui.grids[k].dirty = true if ui.grids[k].marquee
+    if ui.grids[k].mode == .icons {
+        uiGridIconSweepTo(ref ui, at: k, to: ref p)
+        return
+    }
     let rh = ui.grids[k].geo.rowHeight
     return if rh <= 0.0
     let g = uiGridShape(ref ui, at: k)
@@ -185,6 +213,60 @@ void uiGridSweepTo(ref Ui ui, at i64 k, by f64 x, as f64 y, to ref Platform p) u
     }
 }
 
+/// Icon view's rubber band: select every data item whose icon + label intersects the logical-content rectangle.
+/// Only visual rows in the marquee are visited, never the model's row count (R2, plan 014 T3).
+void uiGridIconSweepTo(ref Ui ui, at i64 k, to ref Platform p) uses alloc {
+    let geo = uiGridGeometryCopy(ui.grids[k].geo)
+    let per = geo.iconsPerRow()
+    let cw = geo.iconCellWidth()
+    let ch = geo.iconCellHeight()
+    return if per <= 0 || cw <= 0.0 || ch <= 0.0
+    let left = ui.grids[k].sweepX0 < ui.grids[k].sweepX1 ? ui.grids[k].sweepX0 : ui.grids[k].sweepX1
+    let right = ui.grids[k].sweepX0 < ui.grids[k].sweepX1 ? ui.grids[k].sweepX1 : ui.grids[k].sweepX0
+    let top = ui.grids[k].sweepY0 < ui.grids[k].sweepY1 ? ui.grids[k].sweepY0 : ui.grids[k].sweepY1
+    let bottom = ui.grids[k].sweepY0 < ui.grids[k].sweepY1 ? ui.grids[k].sweepY1 : ui.grids[k].sweepY0
+    var a = i64(top / ch)
+    var b = i64(bottom / ch) + 1
+    a = 0 if top < 0.0
+    b = 0 if bottom < 0.0
+    a = 0 if a < 0
+    b = geo.rowCount if b > geo.rowCount
+    let g = uiGridShape(ref ui, at: k)
+    var before = uiGridSelectionCopy(ref ui.grids[k].selection)
+    let base = uiGridSelectionCopy(ref ui.grids[k].sweepBase)
+    ui.grids[k].selection = move base
+    var first = i64(-1)
+    var last = i64(-1)
+    for ir in a..b {
+        for ic in 0..per {
+            let mr = ir * per + ic
+            continue if mr < 0 || mr >= g.rows || ui.grids[k].window.holdsGroup(mr)
+            let ix = f64(ic) * cw
+            let iy = f64(ir) * ch
+            continue if ix >= right || ix + geo.iconSize <= left || iy >= bottom || iy + geo.iconSize + geo.iconLabelHeight <= top
+            GridSelect.put(ref ui.grids[k].selection, at: GridRange { row0: mr, row1: mr + 1, col0: 0, col1: g.cols }, to: true, for: g)
+            first = mr if first < 0
+            last = mr
+        }
+    }
+    if first >= 0 {
+        ui.grids[k].selection.anchor = GridCell { row: first, col: 0 }
+        ui.grids[k].selection.active = GridCell { row: last, col: 0 }
+    }
+    GridSelect.settle(ref ui.grids[k].selection, for: g)
+    var changed = before.active.row != ui.grids[k].selection.active.row || before.anchor.row != ui.grids[k].selection.anchor.row
+        || before.bitset != ui.grids[k].selection.bitset || GridSelect.count(ref before, for: g) != GridSelect.count(ref ui.grids[k].selection, for: g)
+    changed = changed || !gridSameRanges(ref before.ranges, as: ref ui.grids[k].selection.ranges)
+    if before.bits.length != ui.grids[k].selection.bits.length {
+        changed = true
+    } else {
+        for i in 0..before.bits.length {
+            changed = true if before.bits[i] != ui.grids[k].selection.bits[i]
+        }
+    }
+    uiGridSelected(ref ui, at: k, to: ref p) if changed
+}
+
 /// The release of a grid drag: a sweep's marquee goes.
 void uiGridSweepEnd(ref Ui ui) {
     let k = ui.gridDrag
@@ -201,7 +283,7 @@ void uiGridMarquee(ref GridBandPaint bp, for GridBand band, through GridGeometry
     return if band != .body
     let body = GridPaint.pixels(geo.band(.body), at: box)
     let top = f64(box.y) + geo.headerHeight - geo.offsetBlock
-    let l = i32(m.x) + box.x
+    let l = geo.iconSize > 0.0 && geo.rtl ? box.x + i32(geo.width - m.x - m.w) : i32(m.x) + box.x
     let t = i32(top + m.y)
     let q = Rect { x: l, y: t, w: i32(m.w) + 1, h: i32(m.h) + 1 }.intersection(body)
     return if q.isEmpty
diff --git a/src/kit/ui/control/grid-geometry.byn b/src/kit/ui/control/grid-geometry.byn
index 7b71ce3e..b15f2882 100644
--- a/src/kit/ui/control/grid-geometry.byn
+++ b/src/kit/ui/control/grid-geometry.byn
@@ -100,18 +100,21 @@ public struct GridGeometry {
     /// The width of the gutter and the frozen columns (with the lead when any is frozen), the inline start of the
     /// scrolling area.
     public f64 frozenWidth() {
+        return 0.0 if iconSize > 0.0
         let k = frozenColumns < columns() ? frozenColumns : columns()
         return k > 0 ? gutter + lead + edges[k] : gutter
     }
 
     /// The content's width: the gutter, the columns and the lead before and after them.
     public f64 contentWidth() {
+        return width if iconSize > 0.0
         let n = columns()
         return gutter + (n > 0 ? edges[n] + 2.0 * lead : 0.0)
     }
 
     /// The height of the header and the frozen rows, the block start of the scrolling rows.
     public f64 frozenHeight() {
+        return 0.0 if iconSize > 0.0
         let k = frozenRows < rowCount ? frozenRows : rowCount
         return headerHeight + f64(k) * rowHeight
     }
@@ -170,7 +173,7 @@ public struct GridGeometry {
     /// The scrolling rows a frame draws (R2): the visible ones plus the overscan, from `uiListVisible` and
     /// `uiListStart`; frozen rows are never in it.
     public GridSpan rowWindow() {
-        let k = frozenRows < rowCount ? frozenRows : rowCount
+        let k = iconSize > 0.0 ? i64(0) : (frozenRows < rowCount ? frozenRows : rowCount)
         let rest = rowCount - k
         let viewport = height - frozenHeight()
         var length = uiListVisible(viewport, by: rowHeight) + 2 * uiListOverscan
@@ -304,7 +307,8 @@ public struct GridGeometry {
         if cellW <= 0.0 {
             return 1
         }
-        let perRow = i64((width - gutter) / cellW)
+        // The last icon needs no trailing horizontal spacing.
+        let perRow = i64((width - gutter + iconSpacingHorizontal) / cellW)
         return perRow > 0 ? perRow : 1
     }
 
@@ -334,7 +338,7 @@ public struct GridGeometry {
         let cellW = iconCellWidth()
         let cellH = iconCellHeight()
         let x = gutter + f64(colInRow) * cellW
-        let y = headerHeight + f64(row) * cellH - (row >= frozenRows ? offsetBlock : 0.0)
+        let y = headerHeight + f64(row) * cellH - offsetBlock
         return mirrored(GridBox { x: x, y: y, w: iconSize, h: iconSize })
     }
 
@@ -345,7 +349,7 @@ public struct GridGeometry {
         }
         let cellW = iconCellWidth()
         let x = gutter + f64(colInRow) * cellW
-        let y = headerHeight + f64(row) * iconCellHeight() + iconSize - (row >= frozenRows ? offsetBlock : 0.0)
+        let y = headerHeight + f64(row) * iconCellHeight() + iconSize - offsetBlock
         return mirrored(GridBox { x: x, y: y, w: iconSize, h: iconLabelHeight })
     }
 
@@ -368,6 +372,10 @@ public struct GridGeometry {
             return -1
         }
         let row = i64(ly / cellH)
+        // The gaps between icons are empty space, not part of the icon or its label.
+        let localX = lx - f64(colInRow) * cellW
+        let localY = ly - f64(row) * cellH
+        return -1 if localX >= iconSize || localY >= iconSize + iconLabelHeight
         let modelRow = row * perRow + colInRow
         return modelRow >= 0 && modelRow < modelRowCount ? modelRow : -1
     }
diff --git a/src/kit/ui/control/grid-input.byn b/src/kit/ui/control/grid-input.byn
index 58524a97..6e29230c 100644
--- a/src/kit/ui/control/grid-input.byn
+++ b/src/kit/ui/control/grid-input.byn
@@ -24,7 +24,7 @@ import kit.ui.run
 GridShape uiGridShape(ref Ui ui, at i64 k) {
     let page = uiListPage(ui.grids[k].geo.height - ui.grids[k].geo.frozenHeight(), by: ui.grids[k].geo.rowHeight)
     return GridShape { mode: ui.grids[k].mode, rows: ui.grids[k].rowCount, cols: ui.grids[k].order.length,
-                       rtl: ui.grids[k].geo.rtl, page: page }
+                       rtl: ui.grids[k].geo.rtl, page: page, iconsPerRow: ui.grids[k].geo.iconsPerRow() }
 }
 
 /// Grid `k`'s model column at display column `d`; -1 off the columns.
@@ -51,13 +51,32 @@ void uiGridSelected(ref Ui ui, at i64 k, to ref Platform p) uses alloc {
     let s = ui.grids[k].selection.active
     let a = ui.grids[k].selection.anchor
     ui.grids[k].dirty = true
+    ui.grids[k].groupNavDir = 1
+    ui.grids[k].groupNavShift = false
+    ui.grids[k].groupNavPending = true
+    ui.grids[k].groupNavPost = false
+    ui.grids[k].groupNavCursor = false
     ui.grids[k].reveal = GridCell { row: s.row, col: (ui.grids[k].mode == .rows || ui.grids[k].mode == .icons) ? i64(-1) : s.col }
     uiGridPost(ref ui, at: k, for: "select", to: ref p, by: f64(s.row), as: f64(a.row))
 }
 
+/// A navigation key has moved the selection but its `select` waits for the frame's group-row check (R27), so an
+/// offscreen header never posts as the active row.
+void uiGridNavigationMoved(ref Ui ui, at i64 k) {
+    let s = ui.grids[k].selection.active
+    ui.grids[k].dirty = true
+    ui.grids[k].groupNavDir = 1
+    ui.grids[k].groupNavShift = false
+    ui.grids[k].groupNavPending = true
+    ui.grids[k].groupNavPost = false
+    ui.grids[k].groupNavCursor = false
+    ui.grids[k].reveal = GridCell { row: s.row, col: (ui.grids[k].mode == .rows || ui.grids[k].mode == .icons) ? i64(-1) : s.col }
+}
+
 /// Posts `activate` for grid `k`'s cell at view row `row`, display column `d`.
 void uiGridActivate(ref Ui ui, at i64 k, for i64 row, by i64 d, to ref Platform p) uses alloc {
-    uiGridPost(ref ui, at: k, for: "activate", to: ref p, by: f64(row), as: f64(uiGridModel(ref ui, at: k, for: d)))
+    let display = ui.grids[k].mode == .icons ? uiGridDisplay(ref ui, at: k, for: 0) : d
+    uiGridPost(ref ui, at: k, for: "activate", to: ref p, by: f64(row), as: f64(uiGridModel(ref ui, at: k, for: display)))
 }
 
 /// A key or text event for focused grid `k` (R13, R15, R57): true when the grid used it. Keys that are not the grid's
@@ -80,7 +99,7 @@ bool uiGridKey(ref Ui ui, at i64 k, from PlatformEvent e, to ref Platform p) use
     }
     return false if e.kind != .key && key != "return"
     // A tree's → ← (⌥ for all below) in `.rows` mode wait for the frame's cells (R59); RTL swaps them (decision 012).
-    if (g.mode == .rows || g.mode == .icons) && ui.grids[k].window.tree && ui.grids[k].selection.active.row >= 0 {
+    if g.mode == .rows && ui.grids[k].window.tree && ui.grids[k].selection.active.row >= 0 {
         let alt = key.startsWith("alt-")
         var base = alt ? key[4..key.length] : key
         if base == "left" || base == "right" {
@@ -94,7 +113,10 @@ bool uiGridKey(ref Ui ui, at i64 k, from PlatformEvent e, to ref Platform p) use
             return false if t == ui.grids[k].selection.active.row
             ui.grids[k].selection.active = GridCell { row: t, col: 0 }
             ui.grids[k].selection.anchor = GridCell { row: t, col: 0 }
-            uiGridSelected(ref ui, at: k, to: ref p)
+            uiGridNavigationMoved(ref ui, at: k)
+            ui.grids[k].groupNavDir = gridNavDirection(key, for: g)
+            ui.grids[k].groupNavPost = true
+            ui.grids[k].groupNavCursor = true
             return true
         }
     }
@@ -110,10 +132,42 @@ bool uiGridKey(ref Ui ui, at i64 k, from PlatformEvent e, to ref Platform p) use
     } else if res.post == .contextMenu {
         uiGridPost(ref ui, at: k, for: "contextMenu", to: ref p, by: f64(a.row), as: f64(uiGridModel(ref ui, at: k, for: a.col)))
     }
-    uiGridSelected(ref ui, at: k, to: ref p) if res.changed
+    if res.changed {
+        if gridNavKey(key) {
+            uiGridNavigationMoved(ref ui, at: k)
+            ui.grids[k].groupNavDir = gridNavDirection(key, for: g)
+            ui.grids[k].groupNavShift = key.startsWith("shift-")
+            ui.grids[k].groupNavPost = true
+        } else {
+            uiGridSelected(ref ui, at: k, to: ref p)
+        }
+    }
     return true
 }
 
+/// Whether `key` moves the active row or cell and therefore needs the frame's group-row check before `select`.
+bool gridNavKey(string key) {
+    var base = key
+    base = base[6..base.length] if base.startsWith("shift-")
+    base = base[4..base.length] if base.startsWith("cmd-")
+    return base == "left" || base == "right" || base == "up" || base == "down" || base == "home" || base == "end"
+        || base == "pageup" || base == "pagedown"
+}
+
+/// The row direction of a navigation key, after RTL's inline-arrow swap; non-navigation keys default downward.
+i64 gridNavDirection(string key, for GridShape g) {
+    var base = key
+    base = base[6..base.length] if base.startsWith("shift-")
+    base = base[4..base.length] if base.startsWith("cmd-")
+    return -1 if base == "up" || base == "pageup" || base == "home"
+    return 1 if base == "down" || base == "pagedown" || base == "end"
+    if base == "left" || base == "right" {
+        let left = g.rtl ? base == "right" : base == "left"
+        return left ? i64(-1) : i64(1)
+    }
+    return 1
+}
+
 /// Whether `text` starts or extends a type-select prefix: printable, and not a lone space (R57 leaves Space to the
 /// app; a Space within 1 s of a non-empty prefix extends it, `uiGridKey`).
 bool uiGridFindText(string text) {
@@ -131,8 +185,19 @@ i64? uiGridCursorKey(string key, at i64 active, for GridShape g) {
     chord = "home" if key == "cmd-up"
     chord = "end" if key == "cmd-down"
     let moves = chord == "up" || chord == "down" || chord == "home" || chord == "end" || chord == "pageup"
-        || chord == "pagedown"
+        || chord == "pagedown" || (g.mode == .icons && (chord == "left" || chord == "right"))
     return null unless moves
+    if g.mode == .icons {
+        // The cursor path bypasses GridSelect.key's RTL inline-arrow swap.
+        if g.rtl {
+            if chord == "left" {
+                chord = "right"
+            } else if chord == "right" {
+                chord = "left"
+            }
+        }
+        return GridSelect.gridIconKey(chord, at: active, for: g)
+    }
     return uiListKey(chord, at: active, for: g.rows, by: g.page)
 }
 
@@ -140,7 +205,13 @@ i64? uiGridCursorKey(string key, at i64 active, for GridShape g) {
 GridHit uiGridHit(ref Ui ui, at i64 k, from f64 x, by f64 y) {
     let f = ui.pipeline.layout.factor
     let b = ui.grids[k].box
-    return ui.grids[k].geo.hit(x * f - f64(b.x), at: y * f - f64(b.y))
+    var h = ui.grids[k].geo.hit(x * f - f64(b.x), at: y * f - f64(b.y))
+    if ui.grids[k].mode == .icons && h.kind == .cell {
+        let d = uiGridDisplay(ref ui, at: k, for: 0)
+        h.kind = GridHitKind.none if d < 0
+        h.col = d
+    }
+    return h
 }
 
 /// A primary press in grid `k` (R11, R12, R18): on a cell a click, ⇧-click (extends), ⌘-click (toggles a row or adds a
@@ -166,6 +237,7 @@ void uiGridPress(ref Ui ui, at i64 k, from PlatformEvent e, to ref Platform p) u
         uiGridSelected(ref ui, at: k, to: ref p) if GridSelect.row(ref ui.grids[k].selection, at: h.row, by: how, for: g)
         return
     }
+    return if h.kind == .cell && ui.grids[k].window.holdsGroup(h.row)
     let clicks = ui.pressClicks(ui.grids[k].id, at: h.kind == .cell ? h.row : i64(-1), from: e)
     if h.kind != .cell {
         // empty space below the rows or past the columns: a marquee sweep (`.rows` mode)
@@ -219,6 +291,7 @@ void uiGridPress(ref Ui ui, at i64 k, from PlatformEvent e, to ref Platform p) u
 /// Whether press `e` on cell hit `h` of grid `k` falls on a tree row's triangle (R59): the disclosure box of a row
 /// that is not a leaf, in the first visible column.
 bool uiGridTriangle(ref Ui ui, at i64 k, from PlatformEvent e, by GridHit h) {
+    return false if ui.grids[k].mode == .icons
     return false if !ui.grids[k].window.tree || h.col != ui.grids[k].window.treeColumn
     return false unless ui.grids[k].window.holdsTree(h.row)
     return false if ui.grids[k].window.treeState(h.row) == .leaf
@@ -266,7 +339,9 @@ void uiGridDrag(ref Ui ui, at i64 k, from PlatformEvent e, to ref Platform p) us
         p.wakeIn(gridDragStepMs) if dir != 0
     }
     if ui.gridSweep {
-        let x = e.x * f - f64(ui.grids[k].box.x)
+        var x = e.x * f - f64(ui.grids[k].box.x)
+        // Sweep coordinates are logical content coordinates, including during the drag (not just its press).
+        x = ui.grids[k].geo.width - x if ui.grids[k].mode == .icons && ui.grids[k].geo.rtl
         let cy = y - ui.grids[k].geo.headerHeight + ui.grids[k].geo.offsetBlock
         uiGridSweepTo(ref ui, at: k, by: x, as: cy, to: ref p)
         return
@@ -300,15 +375,24 @@ void uiGridDragStep(ref Ui ui, at i64 k, by f64 now, to ref Platform p) uses all
     }
     let g = uiGridShape(ref ui, at: k)
     if ui.gridSweep {
-        // the sweep's end moves a row that way, clamped to the rows, and is revealed
+        // The sweep's end moves a visual row that way, clamped to the content, and is revealed. Icon geometry's
+        // rowCount is visual rows while g.rows is model rows; reveal expects a model row.
         let rh = ui.grids[k].geo.rowHeight
+        let icon = ui.grids[k].mode == .icons
+        let total = icon ? ui.grids[k].geo.rowCount : g.rows
+        return if rh <= 0.0 || total <= 0
         var y = ui.grids[k].sweepY1 + f64(ui.gridDragDir * n) * rh
-        let end = f64(g.rows) * rh - 1.0
+        let end = f64(total) * rh - 1.0
         y = 0.0 if y < 0.0
         y = end if y > end
-        return if y == ui.grids[k].sweepY1 || rh <= 0.0
+        return if y == ui.grids[k].sweepY1
         uiGridSweepTo(ref ui, at: k, by: ui.grids[k].sweepX1, as: y, to: ref p)
-        ui.grids[k].reveal = GridCell { row: i64(y / rh), col: -1 }
+        var row = i64(y / rh)
+        if icon {
+            row *= ui.grids[k].geo.iconsPerRow()
+            row = g.rows - 1 if row >= g.rows
+        }
+        ui.grids[k].reveal = GridCell { row: row, col: -1 }
         p.wakeIn(gridDragStepMs)
         return
     }
diff --git a/src/kit/ui/control/grid-paint.byn b/src/kit/ui/control/grid-paint.byn
index 34d12653..f508ce74 100644
--- a/src/kit/ui/control/grid-paint.byn
+++ b/src/kit/ui/control/grid-paint.byn
@@ -189,6 +189,27 @@ public struct GridPaint {
         var d = List<Rect>()
         return d if band == .header
         for c in window.entered {
+            if geo.iconSize > 0.0 {
+                continue if band != .body || window.holdsGroup(c.row)
+                let ir = geo.iconRow(c.row)
+                let rw = geo.rowWindow()
+                continue if ir < rw.start || ir >= rw.end
+                let ic = geo.iconColumn(c.row)
+                let icon = GridPaint.pixels(geo.iconRect(ir, at: ic), at: box)
+                let label = GridPaint.pixels(geo.iconLabelRect(ir, at: ic), at: box)
+                let r = Rect { x: icon.x, y: icon.y, w: icon.w, h: icon.h + label.h }.intersection(br)
+                d.append(r) unless r.isEmpty
+                continue
+            }
+            // A group has no ordinary cells and its text stays held when column 0 is scrolled out: damage its whole
+            // strip in every band that draws the row, independently of the entered cell's display column.
+            if window.holdsGroup(c.row) {
+                continue if !GridPaint.rowIn(geo, for: band, at: c.row)
+                let cell = GridPaint.pixels(geo.cell(c.row, at: 0), at: box)
+                let r = Rect { x: br.x, y: cell.y, w: br.w, h: cell.h }.intersection(br)
+                d.append(r) unless r.isEmpty
+                continue
+            }
             continue if !GridPaint.rowIn(geo, for: band, at: c.row) || !GridPaint.columnIn(geo, for: band, at: c.col)
             let r = GridPaint.pixels(geo.cell(c.row, at: c.col), at: box).intersection(br)
             d.append(r) unless r.isEmpty
@@ -302,7 +323,7 @@ struct GridPainter {
         let g = GridShape { mode: st.mode, rows: geo.rowCount, cols: n, rtl: geo.rtl }
         // Icon view: paint icons and labels in a grid (body band only)
         if st.mode == .icons && band == .body {
-            icons(w, from: r0, until: r1, through: geo, from: st, by: ref sel)
+            icons(w, from: r0, until: r1, through: geo, as: st, by: ref sel)
             return
         }
         // fills: alt rows, hover, selection
@@ -331,11 +352,9 @@ struct GridPainter {
         // `.rows` mode as Finder's list view: the selection an inset rounded rect per run of selected rows, and no grid
         // lines (the alternating rows part them; the header keeps its dividers)
         if st.mode == .rows {
-            selectionRuns(geo, from: r0, until: r1, by: ref sel, as: st)
+            selectionRuns(for: w, through: geo, from: r0, until: r1, by: ref sel, as: st)
         }
         // grid lines (`.cells` mode): each row's bottom, each column's end edge over the rows
-        let top = GridPaint.pixels(geo.cell(r0, at: 0), at: box).y
-        let last = GridPaint.pixels(geo.cell(r1 - 1, at: 0), at: box)
         let none = Rgba { r: 0, g: 0, b: 0, a: 0 }
         let modeLine = st.mode == .rows ? none : look.line
         let rowLine = look.rowLine ?? modeLine
@@ -352,12 +371,26 @@ struct GridPainter {
         for d in c0..c1 {
             break if colLine.a == 0
             continue if geo.columnWidth(d) <= 0.0
-            let c = GridPaint.pixels(geo.cell(r0, at: d), at: box)
-            add(Rect { x: geo.rtl ? c.x : c.x + c.w - 1, y: top, w: 1, h: last.y + last.h - top }, as: colLine)
+            // One prim per uninterrupted run of data rows; a group header spans all columns, so no line crosses it.
+            var r = r0
+            while r < r1 {
+                if w.holdsGroup(r) {
+                    r += 1
+                    continue
+                }
+                let start = r
+                r += 1
+                while r < r1 && !w.holdsGroup(r) {
+                    r += 1
+                }
+                let a = GridPaint.pixels(geo.cell(start, at: d), at: box)
+                let z = GridPaint.pixels(geo.cell(r - 1, at: d), at: box)
+                add(Rect { x: geo.rtl ? a.x : a.x + a.w - 1, y: a.y, w: 1, h: z.y + z.h - a.y }, as: colLine)
+            }
         }
         // the active ring, uncut: the band clips it
         let a = sel.active
-        if st.mode == .cells && st.focused && a.row >= r0 && a.row < r1 && a.col >= c0 && a.col < c1 {
+        if st.mode == .cells && st.focused && !w.holdsGroup(a.row) && a.row >= r0 && a.row < r1 && a.col >= c0 && a.col < c1 {
             let c = GridPaint.pixels(geo.cell(a.row, at: a.col), at: box)
             if !c.intersection(rect).isEmpty {
                 rects.append(RectPrim { rect: c, fill: GridPaint.clear(), radius: 0, borderWidth: look.ringWidth, border: look.ring })
@@ -365,7 +398,7 @@ struct GridPainter {
         }
         // the cursor look (`.rows` mode, focused): the active row's strip ringed while that row is not selected, so a
         // row cursor with nothing selected (or moved off the selection, R57) still shows (design language 5.11)
-        if st.mode == .rows && st.focused && a.row >= r0 && a.row < r1 && !GridSelect.rowSelected(ref sel, at: a.row) {
+        if st.mode == .rows && st.focused && !w.holdsGroup(a.row) && a.row >= r0 && a.row < r1 && !GridSelect.rowSelected(ref sel, at: a.row) {
             let c = stripOf(geo, at: a.row)
             if !c.isEmpty {
                 // inset and rounded as the selection is
@@ -467,21 +500,9 @@ struct GridPainter {
         // Paint group header background (::part(group))
         let groupLook = look.group ?? look.background
         add(stripRect, as: groupLook) if groupLook.a > 0
-        // Get the group text from model column 0 (R27)
-        // Find the display column index for model column 0
-        let modelCol0 = 0
-        var displayCol = -1
-        for i in 0..st.order.length {
-            if st.order[i] == modelCol0 {
-                displayCol = i
-                break
-            }
-        }
-        return if displayCol < 0
-        return unless w.has(r, at: displayCol, for: modelCol0)
-        let k = w.run(r, at: displayCol)
+        // The dedicated group run comes from model column 0 and remains held when that column is scrolled out (R27).
+        let k = w.groupRun(r)
         return if k < 0 || !w.runs.entries[k].live
-        // Paint the text centered across the strip
         let color = look.groupText ?? look.text
         let none = List<CellSpan>()
         text(w.runs.entries[k], at: stripRect, end: false, center: true, as: color, through: geo, from: st, by: none.span)
@@ -489,7 +510,7 @@ struct GridPainter {
 
     /// Paints icon view for icon rows `r0..<r1` (icon/gallery mode).
     /// In icon mode, view rows are icon rows, each containing multiple model rows displayed as icons.
-    void icons(ref this, GridWindow w, from i64 r0, until i64 r1, through GridGeometry geo, from GridPaintState st, by ref GridSelection sel) uses alloc {
+    void icons(ref this, GridWindow w, from i64 r0, until i64 r1, through GridGeometry geo, as GridPaintState st, by ref GridSelection sel) uses alloc {
         if geo.iconSize <= 0.0 {
             return
         }
@@ -507,38 +528,37 @@ struct GridPainter {
                 if mr >= geo.modelRowCount {
                     continue
                 }
-                // Get the icon rect and label rect in window coordinates
-                let iconBox = geo.iconRect(ir, at: iconCol)
-                let iconRect = GridPaint.pixels(iconBox, at: box)
-                let labelBox = geo.iconLabelRect(ir, at: iconCol)
-                let labelRect = GridPaint.pixels(labelBox, at: box)
-                // Paint icon background
+                continue if w.holdsGroup(mr)
+                let iconRect = GridPaint.pixels(geo.iconRect(ir, at: iconCol), at: box)
+                let labelRect = GridPaint.pixels(geo.iconLabelRect(ir, at: iconCol), at: box)
                 let isHover = mr == st.hoverRow
                 let isSelected = GridSelect.rowSelected(ref sel, at: mr)
+                // Selection and hover cover the icon and its label, so selected white text never sits on a white label.
+                let item = Rect { x: iconRect.x, y: iconRect.y, w: iconRect.w, h: iconRect.h + labelRect.h }
                 let bg = isSelected ? (st.focused ? look.selection : look.selectionUnfocused) : (isHover ? look.hover : look.background)
-                add(iconRect, as: bg) if bg.a > 0
-                // Paint icon border
+                add(item, as: bg) if bg.a > 0
+                // The image itself arrives with icon image support; for now the icon square is a bordered placeholder.
                 add(Rect { x: iconRect.x, y: iconRect.y, w: iconRect.w, h: 1 }, as: look.line) if look.line.a > 0
                 add(Rect { x: iconRect.x, y: iconRect.y + iconRect.h - 1, w: iconRect.w, h: 1 }, as: look.line) if look.line.a > 0
                 add(Rect { x: iconRect.x, y: iconRect.y, w: 1, h: iconRect.h }, as: look.line) if look.line.a > 0
                 add(Rect { x: iconRect.x + iconRect.w - 1, y: iconRect.y, w: 1, h: iconRect.h }, as: look.line) if look.line.a > 0
-                // Paint label text (from column 0)
-                if st.order.length == 0 {
-                    continue
+                if st.focused && sel.active.row == mr {
+                    rects.append(RectPrim { rect: item, fill: GridPaint.clear(), radius: 0, borderWidth: look.ringWidth, border: look.ring })
                 }
-                let d = 0
-                if !w.has(mr, at: d, for: st.order[d]) {
-                    continue
+                // The label always comes from model column 0, whose display column a reorder may move.
+                var d = i64(-1)
+                for candidate in 0..st.order.length {
+                    if st.order[candidate] == 0 {
+                        d = candidate
+                        break
+                    }
                 }
+                continue if d < 0 || !w.has(mr, at: d, for: 0)
                 let k = w.run(mr, at: d)
-                if k < 0 || !w.runs.entries[k].live {
-                    continue
-                }
-                let color = isSelected ? look.selectedText : look.text
+                continue if k < 0 || !w.runs.entries[k].live
+                let color = st.focused && isSelected ? look.selectedText : look.text
                 let none = List<CellSpan>()
-                // Center text in label rect, with truncation
-                let label = Rect { x: labelRect.x, y: labelRect.y, w: labelRect.w, h: labelRect.h }
-                text(w.runs.entries[k], at: label, end: false, center: true, as: color, through: geo, from: st, by: none.span, middle: true)
+                text(w.runs.entries[k], at: labelRect, end: false, center: true, as: color, through: geo, from: st, by: none.span, middle: true)
             }
         }
     }
@@ -664,18 +684,18 @@ struct GridPainter {
     /// The row's strip across the band, cut to it.
     /// The `.rows` selection over rows `r0..<r1`: each run of adjacent selected rows one rect, inset
     /// `look.selectionInset` from the content box's sides and rounded by `look.selectionRadius`.
-    void selectionRuns(ref this, GridGeometry geo, from i64 r0, until i64 r1, by ref GridSelection sel, as GridPaintState st) uses alloc {
+    void selectionRuns(ref this, for GridWindow w, through GridGeometry geo, from i64 r0, until i64 r1, by ref GridSelection sel, as GridPaintState st) uses alloc {
         let inset = i32(look.selectionInset * look.scale + 0.5)
         let radius = i32(look.selectionRadius * look.scale + 0.5)
         let fill = st.focused ? look.selection : look.selectionUnfocused
         var r = r0
         while r < r1 {
-            if !GridSelect.rowSelected(ref sel, at: r) {
+            if w.holdsGroup(r) || !GridSelect.rowSelected(ref sel, at: r) {
                 r += 1
                 continue
             }
             var e = r + 1
-            while e < r1 && GridSelect.rowSelected(ref sel, at: e) {
+            while e < r1 && !w.holdsGroup(e) && GridSelect.rowSelected(ref sel, at: e) {
                 e += 1
             }
             let a = GridPaint.pixels(geo.cell(r, at: 0), at: box)
diff --git a/src/kit/ui/control/grid-select.byn b/src/kit/ui/control/grid-select.byn
index a9743aa3..417236d5 100644
--- a/src/kit/ui/control/grid-select.byn
+++ b/src/kit/ui/control/grid-select.byn
@@ -11,6 +11,8 @@ public struct GridShape {
     public i64 cols = 0
     public bool rtl = false
     public i64 page = 1
+    /// Icon view: model rows in one visual row; arrows ↑ ↓ and pages move by this many rows.
+    public i64 iconsPerRow = 1
 }
 
 /// How a header or gutter was clicked: alone, with ⇧ (extends from the anchor) or with ⌘ (adds).
@@ -249,7 +251,22 @@ public struct GridSelect {
         }
         if base == "left" || base == "right" {
             let toward = base == "left" ? i64(-1) : 1
-            if g.mode == .rows || g.mode == .icons {
+            if g.mode == .icons {
+                return res if g.rows == 0
+                let from = s.active.row < 0 ? 0 : s.active.row
+                let per = g.iconsPerRow > 0 ? g.iconsPerRow : i64(1)
+                var row = from + toward
+                if cmd {
+                    let start = (from / per) * per
+                    row = toward < 0 ? start : start + per - 1
+                }
+                row = 0 if row < 0
+                row = g.rows - 1 if row >= g.rows
+                res.handled = true
+                res.changed = GridSelect.moveTo(ref s, to: GridCell { row: row, col: 0 }, by: shift, for: g)
+                return res
+            }
+            if g.mode == .rows {
                 res.handled = true
                 res.scroll = cmd ? toward * 2 : toward
                 return res
@@ -272,13 +289,41 @@ public struct GridSelect {
         } else if cmd {
             return res
         }
-        let t = uiListKey(chord, at: s.active.row, for: g.rows, by: g.page) ?? return res
+        let target = g.mode == .icons ? gridIconKey(chord, at: s.active.row, for: g) : uiListKey(chord, at: s.active.row, for: g.rows, by: g.page)
+        let t = target ?? return res
         let col = (g.mode == .rows || g.mode == .icons) ? i64(0) : (s.active.col < 0 ? 0 : s.active.col)
         res.handled = true
         res.changed = GridSelect.moveTo(ref s, to: GridCell { row: t, col: col }, by: shift, for: g)
         return res
     }
 
+    /// Icon view's vertical and inline key target. ↑ ↓ move one visual row, pages move `page` visual rows, and ← →
+    /// move one model row; Home, End and ⌘↑ ⌘↓ keep their usual first/last-row meaning.
+    static i64? gridIconKey(string chord, at i64 active, for GridShape g) {
+        return null if g.rows == 0
+        let inline = chord == "left" || chord == "right" || chord == "up" || chord == "down"
+            || chord == "pageup" || chord == "pagedown"
+        return uiListKey(chord, at: active, for: g.rows, by: g.page) unless inline
+        let per = g.iconsPerRow > 0 ? g.iconsPerRow : i64(1)
+        let from = active < 0 ? 0 : active
+        var row = from
+        if chord == "left" {
+            row = from - 1
+        } else if chord == "right" {
+            row = from + 1
+        } else if chord == "up" {
+            row = from - per
+        } else if chord == "down" {
+            row = from + per
+        } else {
+            let page = g.page > 0 ? g.page : i64(1)
+            row = chord == "pageup" ? from - page * per : from + page * per
+        }
+        row = 0 if row < 0
+        row = g.rows - 1 if row >= g.rows
+        return row
+    }
+
     /// The type-select prefix after printable text `text` at `now` ms (R15): appended to `prefix` when the last key
     /// was within 1 s (at `at` ms), else started again. The grid keeps it with its time and posts `find`.
     public static string typed(string text, to string prefix, from i64 at, at i64 now) uses alloc {
diff --git a/src/kit/ui/control/grid-tsv.byn b/src/kit/ui/control/grid-tsv.byn
index 1092764f..9e4ad3ad 100644
--- a/src/kit/ui/control/grid-tsv.byn
+++ b/src/kit/ui/control/grid-tsv.byn
@@ -178,8 +178,9 @@ public struct GridTsv {
 }
 
 /// The selection's TSV (R16): its bounding box, in display column order (`order`: model columns, left to right),
-/// hidden columns out, unselected cells empty. Over `GridTsv.copyMax` cells it asks `cells` nothing and gives
-/// `tooLarge`. A free function: Bayān 0.5.6 has no generic methods.
+/// hidden columns out, unselected cells empty, and group-header rows omitted (R27). Over `GridTsv.copyMax` cells in
+/// the selection's bounding box it asks `cells` nothing and gives `tooLarge`. A free function: Bayān 0.5.6 has no
+/// generic methods.
 public GridCopy gridTsvCopy<C>(ref C cells, for NodeId grid, at ref GridSelection sel, by ref List<GridColumn> columns, as ref List<i64> order) where C : ICells uses alloc {
     let b = GridTsv.box(ref sel, for: order.length)
     var shown = List<i64>()          // display columns of the box that are visible
@@ -191,8 +192,14 @@ public GridCopy gridTsvCopy<C>(ref C cells, for NodeId grid, at ref GridSelectio
     let count = (b.row1 - b.row0) * shown.length
     return GridCopy { tooLarge: true, cells: count } if count > gridCopyMax
     var buf = StrBuf(capacity: 256)
+    var copied = i64(0)
     var i64 row = b.row0
     while row < b.row1 {
+        // Group headers span the table and are not cells: neither their text nor an empty row enters the TSV (R27).
+        if cells.rowKind(grid, at: row) == RowKind.group {
+            row += 1
+            continue
+        }
         var i64 k = 0
         while k < shown.length {
             buf.append("\t") if k > 0
@@ -203,7 +210,8 @@ public GridCopy gridTsvCopy<C>(ref C cells, for NodeId grid, at ref GridSelectio
             k += 1
         }
         buf.append("\n")
+        copied += shown.length
         row += 1
     }
-    return GridCopy { cells: count, text: buf.finish() }
+    return GridCopy { cells: copied, text: buf.finish() }
 }
diff --git a/src/kit/ui/control/grid-window.byn b/src/kit/ui/control/grid-window.byn
index e9c4cec6..64b198ed 100644
--- a/src/kit/ui/control/grid-window.byn
+++ b/src/kit/ui/control/grid-window.byn
@@ -354,8 +354,12 @@ public struct GridWindow {
     List<i64> cellRuns = List<i64>()
     List<i64> rowKeys = List<i64>()
     List<i64> colKeys = List<i64>()
-    /// Per slot: the row's kind (RowKind.data or RowKind.group, R27).
+    /// Per row slot: its kind and the row key that kind belongs to (R27). Group text has its own run, so it stays
+    /// available when model column 0 is scrolled out of the display window.
     List<RowKind> rowKinds = List<RowKind>()
+    List<i64> rowKindKeys = List<i64>()
+    List<string> groupTexts = List<string>()
+    List<i64> groupRuns = List<i64>()
     /// Cached iconsPerRow from the last frame (icon mode only).
     i64 iconsPerRow = 1
     /// In icon mode, the visible icon row range (separate from rows which is model rows).
@@ -377,20 +381,29 @@ public struct GridWindow {
     public bool frame(ref this, ref GridGeometry geo, by ReadOnlySpan<i64> order, through dyn ref ICells cells, as dyn ref ITextShaper shaper) uses alloc, console, suspend {
         entered.clear()
         let rw = geo.rowWindow()
-        let cw = geo.columnWindow()
+        var cw = geo.columnWindow()
         let n = geo.columns()
-        let kr = geo.frozenRows < geo.rowCount ? geo.frozenRows : geo.rowCount
-        let kc = geo.frozenColumns < n ? geo.frozenColumns : n
-        // In icon mode, rowCount is icon rows, but we need to track model rows
-        let modelKr = geo.frozenRows < geo.modelRowCount ? geo.frozenRows : geo.modelRowCount
-        let same = !dirty && cw.start == columns.start && cw.end == columns.end
+        // An icon's label always comes from model column 0, even when a column reorder puts it outside the table's
+        // visible display window. Icon mode has no frozen table rows or columns.
+        if geo.iconSize > 0.0 {
+            for d in 0..n {
+                if order[d] == 0 {
+                    cw = GridSpan { start: d, end: d + 1 }
+                    break
+                }
+            }
+        }
+        let kr = geo.iconSize > 0.0 ? i64(0) : (geo.frozenRows < geo.rowCount ? geo.frozenRows : geo.rowCount)
+        let kc = geo.iconSize > 0.0 ? i64(0) : (geo.frozenColumns < n ? geo.frozenColumns : n)
+        var same = !dirty && cw.start == columns.start && cw.end == columns.end
         // In icon mode, rows stores model row range, so we need to compute the expected model row range
         if geo.iconSize > 0.0 {
             let perRow = geo.iconsPerRow()
             let expectedStart = rw.start * perRow
-            let expectedEnd = min(rw.end * perRow, geo.modelRowCount)
+            let end = rw.end * perRow
+            let expectedEnd = end < geo.modelRowCount ? end : geo.modelRowCount
             same = same && rw.start == iconRows.start && rw.end == iconRows.end && expectedStart == rows.start && expectedEnd == rows.end
-            same = same && geo.modelRowCount == modelRowCount && perRow == iconsPerRow
+            same = same && geo.modelRowCount == rowCount && perRow == iconsPerRow
         } else {
             same = same && rw.start == rows.start && rw.end == rows.end && geo.rowCount == rowCount
         }
@@ -401,12 +414,10 @@ public struct GridWindow {
         let nr = geo.rowHeight > 0.0 ? uiListVisible(geo.height - fh, by: geo.rowHeight) + 2 * uiListOverscan : i64(0)
         // In icon mode, we need to cache model rows, not icon rows
         let perRow = geo.iconsPerRow()
-        let need = if geo.iconSize > 0.0 {
-            // Need enough rows for visible icon rows * perRow
-            let iconNeed = nr > rw.end - rw.start ? nr : rw.end - rw.start
-            iconNeed * perRow
-        } else {
-            nr > rw.end - rw.start ? nr : rw.end - rw.start
+        var i64 need = nr > rw.end - rw.start ? nr : rw.end - rw.start
+        if geo.iconSize > 0.0 {
+            // The ring holds model rows, while the viewport and overscan count icon rows.
+            need *= perRow
         }
         if kr != frozenRows || kc != frozenColumns || need > ringRows || cw.end - cw.start > ringColumns {
             reshape(kr, by: kc, at: need, for: cw.end - cw.start)
@@ -422,14 +433,14 @@ public struct GridWindow {
         }
         if first != treeColumn {
             treeColumn = first
-            reset()
+            resetCells()
         }
         dirty = false
         // In icon mode, store model row range; otherwise store icon row range
         if geo.iconSize > 0.0 {
-            let perRow = geo.iconsPerRow()
             iconRows = rw
-            rows = GridSpan { start: rw.start * perRow, end: min(rw.end * perRow, geo.modelRowCount) }
+            let end = rw.end * perRow
+            rows = GridSpan { start: rw.start * perRow, end: end < geo.modelRowCount ? end : geo.modelRowCount }
             rowCount = geo.modelRowCount
         } else {
             rows = rw
@@ -458,6 +469,10 @@ public struct GridWindow {
             continue if c.row < 0 || ringRows == 0 && frozenRows == 0
             let rs = rowSlot(c.row)
             continue if rowKeys.length == 0
+            if c.col == 0 && rowKindKeys.length > 0 && rowKindKeys[rs] == rowKey(c.row) {
+                rowKindKeys[rs] = -1
+                dirty = true
+            }
             let width = frozenColumns + ringColumns
             for cs in 0..width {
                 let i = rs * width + cs
@@ -472,6 +487,15 @@ public struct GridWindow {
     /// Re-asks the held cells in view rows `row0..<row1` and model columns `col0..<col1` on the next frame (spec 017 R52:
     /// O(window), never a walk of the row range).
     public void cellsIn(ref this, i64 row0, until i64 row1, from i64 col0, to i64 col1) {
+        if col0 <= 0 && 0 < col1 {
+            for i in 0..rowKindKeys.length {
+                let r = rowKindKeys[i]
+                if r >= row0 && r < row1 {
+                    rowKindKeys[i] = -1
+                    dirty = true
+                }
+            }
+        }
         for i in 0..rowKeys.length {
             let r = rowKeys[i]
             continue if r < row0 || r >= row1 || colKeys[i] < col0 || colKeys[i] >= col1
@@ -482,18 +506,38 @@ public struct GridWindow {
 
     /// Forgets the held cells of view rows `index` and after (rows inserted or removed there moved them).
     public void rowsFrom(ref this, i64 index) {
+        // Group rows have no ordinary cell slots, so their kind/text cache needs its own invalidation pass.
+        for i in 0..rowKindKeys.length {
+            let r = rowKindKeys[i]
+            continue if r < 0 || r < index
+            rowKindKeys[i] = -1
+            dirty = true
+        }
         for i in 0..rowKeys.length {
-            continue if rowKeys[i] < index
+            let r = rowKeys[i]
+            continue if r < index
             rowKeys[i] = -1
             dirty = true
         }
     }
 
+    /// Drops ordinary cells when the tree column moves, but keeps each row's kind and dedicated group text: a
+    /// horizontal scroll must not ask for `text(row, 0)` again (R5, R27).
+    void resetCells(ref this) {
+        for i in 0..rowKeys.length {
+            rowKeys[i] = -1
+        }
+        dirty = true
+    }
+
     /// Forgets every held cell (`gridReset`, a column change): the next frame refills the window.
     public void reset(ref this) {
         for i in 0..rowKeys.length {
             rowKeys[i] = -1
         }
+        for i in 0..rowKindKeys.length {
+            rowKindKeys[i] = -1
+        }
         dirty = true
     }
 
@@ -517,15 +561,18 @@ public struct GridWindow {
     /// A held row's depth and disclosure (R59), as `ICells` gave them; call `holdsTree` first.
     public i32 depth(i64 row) => depths[slotOf(row, at: treeColumn)]
     public TreeState treeState(i64 row) => trees[slotOf(row, at: treeColumn)]
-    /// A held row's kind (R27): call `has` for any cell in the row first, or check `holdsGroup`.
-    public RowKind rowKind(i64 row) => rowKinds[slotOf(row, at: 0)]
-    /// Whether view row `row` is held and is a group header (R27).
+    /// A held row's kind (R27): call `has` for any cell in a data row first, or check `holdsGroup`.
+    public RowKind rowKind(i64 row) => rowKinds[rowSlot(row)]
+    /// Whether view row `row` is held and is a group header (R27), independently of the visible display columns.
     public bool holdsGroup(i64 row) {
-        return false if rowKeys.length == 0 || row < 0
+        return false if row < 0 || rowKindKeys.length == 0
         return false if row >= frozenRows && (row < rows.start || row >= rows.end)
-        let i = slotOf(row, at: 0)
-        return rowKeys[i] == rowKey(row) && rowKinds[i] == RowKind.group
+        let rs = rowSlot(row)
+        return rowKindKeys[rs] == rowKey(row) && rowKinds[rs] == RowKind.group
     }
+    /// A held group row's text and run-cache index; call `holdsGroup` first.
+    string groupText(i64 row) => groupTexts[rowSlot(row)]
+    i64 groupRun(i64 row) => groupRuns[rowSlot(row)]
 
     /// A held cell's text, look and run-cache index; call `has` first.
     public string text(i64 row, at i64 d) => cellTexts[slotOf(row, at: d)]
@@ -581,64 +628,80 @@ public struct GridWindow {
     i64 columnSlot(i64 d) => d < frozenColumns ? d : frozenColumns + (ringColumns > 0 ? d % ringColumns : 0)
     i64 slotOf(i64 row, at i64 d) => rowSlot(row) * (frozenColumns + ringColumns) + columnSlot(d)
 
-    /// Pass 0 touches the runs of row `r`'s held cells; pass 1 fills the cells not held.
+    /// Drops the ordinary cells of row `r` when its kind changes. Its group run is replaced on the next fill.
+    void clearRow(ref this, i64 r) {
+        let rs = rowSlot(r)
+        let width = frozenColumns + ringColumns
+        for cs in 0..width {
+            let i = rs * width + cs
+            rowKeys[i] = -1
+            colKeys[i] = -1
+        }
+        groupTexts[rs] = ""
+        groupRuns[rs] = -1
+    }
+
+    /// Pass 0 touches a held group run; pass 1 asks a new row's kind and, for a group, only model column 0's text.
+    /// Returns whether `r` is a group header. Ordinary group cells are never asked for or held (R27).
+    bool groupRow(ref this, i64 r, by i64 pass, at dyn ref ICells cells, as dyn ref ITextShaper shaper) uses alloc, console, suspend {
+        let rs = rowSlot(r)
+        let known = rowKindKeys[rs] == rowKey(r)
+        if pass == 0 {
+            if known && rowKinds[rs] == RowKind.group && groupRuns[rs] >= 0 && runs.entries[groupRuns[rs]].live {
+                runs.touch(groupRuns[rs])
+            }
+            return known && rowKinds[rs] == RowKind.group
+        }
+        if !known {
+            let previous = rowKinds[rs]
+            let kind = cells.rowKind(grid, at: r)
+            clearRow(r) if kind != previous
+            rowKinds[rs] = kind
+            rowKindKeys[rs] = rowKey(r)
+            if kind == RowKind.group {
+                let s = cells.text(grid, at: r, for: 0)
+                texts += 1
+                groupTexts[rs] = s.copy()
+                groupRuns[rs] = runs.run(s.bytes, as: font, by: shaper)
+                entered.append(GridCell { row: r, col: 0 })
+            }
+        }
+        return rowKinds[rs] == RowKind.group
+    }
+
+    /// Pass 0 touches the runs of row `r`'s held cells; pass 1 fills the data cells not held.
     void fillRow(ref this, i64 r, by i64 pass, through ref GridGeometry geo, for ReadOnlySpan<i64> order, at dyn ref ICells cells, as dyn ref ITextShaper shaper) uses alloc, console, suspend {
-        // The row's look and kind, asked at its first cell not held (one call per entering row, R52).
+        return if groupRow(r, by: pass, at: cells, as: shaper)
         var i32 look = -1
-        var RowKind kind = RowKind.data
         for d in 0..frozenColumns {
-            look = fillCell(r, at: d, by: pass, through: ref geo, for: order, from: cells, as: shaper, kind: ref kind, look: look)
+            look = fillCell(r, at: d, by: pass, through: ref geo, for: order, from: cells, as: shaper, look: look)
         }
         for d in columns.start..columns.end {
-            look = fillCell(r, at: d, by: pass, through: ref geo, for: order, from: cells, as: shaper, kind: ref kind, look: look)
-        }
-        // Store the row kind for the first cell of this row (R27).
-        // Query the row kind if it wasn't set (all cells were held) and store it.
-        if pass == 1 {
-            if kind == RowKind.data {
-                kind = cells.rowKind(grid, at: r)
-            }
-            let i = slotOf(r, at: 0)
-            rowKinds[i] = kind
+            look = fillCell(r, at: d, by: pass, through: ref geo, for: order, from: cells, as: shaper, look: look)
         }
     }
 
-    /// Icon view: fills cells for all model rows in icon row `ir` (each icon row has `iconsPerRow()` model rows).
+    /// Icon view: fills model column 0 for each data row in icon row `ir`; its display column is found through `order`.
     void fillIconRow(ref this, i64 ir, by i64 pass, through ref GridGeometry geo, for ReadOnlySpan<i64> order, at dyn ref ICells cells, as dyn ref ITextShaper shaper) uses alloc, console, suspend {
         let perRow = geo.iconsPerRow()
-        if perRow <= 0 {
-            return
-        }
+        return if perRow <= 0
         let startMr = ir * perRow
-        let modelRowCount = geo.modelRowCount
-        let actualEnd = startMr + perRow
-        if actualEnd > modelRowCount {
-            actualEnd = modelRowCount
-        }
-        // Fill cells for each model row in this icon row
+        var actualEnd = startMr + perRow
+        actualEnd = geo.modelRowCount if actualEnd > geo.modelRowCount
         for mr in startMr..actualEnd {
+            continue if groupRow(mr, by: pass, at: cells, as: shaper)
             var i32 look = -1
-            var RowKind kind = RowKind.data
             for d in 0..frozenColumns {
-                look = fillCell(mr, at: d, by: pass, through: ref geo, for: order, from: cells, as: shaper, kind: ref kind, look: look)
+                look = fillCell(mr, at: d, by: pass, through: ref geo, for: order, from: cells, as: shaper, look: look) if order[d] == 0
             }
             for d in columns.start..columns.end {
-                look = fillCell(mr, at: d, by: pass, through: ref geo, for: order, from: cells, as: shaper, kind: ref kind, look: look)
-            }
-            // Store the row kind for the first cell of this row (R27).
-            // Query the row kind if it wasn't set (all cells were held) and store it.
-            if pass == 1 {
-                if kind == RowKind.data {
-                    kind = cells.rowKind(grid, at: mr)
-                }
-                let i = slotOf(mr, at: 0)
-                rowKinds[i] = kind
+                look = fillCell(mr, at: d, by: pass, through: ref geo, for: order, from: cells, as: shaper, look: look) if order[d] == 0
             }
         }
     }
 
-    /// Fills one cell on pass 1 when not held; returns row `r`'s look as asked so far (-1 for not yet).
-    i32 fillCell(ref this, i64 r, at i64 d, by i64 pass, through ref GridGeometry geo, for ReadOnlySpan<i64> order, from dyn ref ICells cells, as dyn ref ITextShaper shaper, ref RowKind kind, i32 look = -1) uses alloc, console, suspend {
+    /// Fills one data cell on pass 1 when not held; returns row `r`'s look as asked so far (-1 for not yet).
+    i32 fillCell(ref this, i64 r, at i64 d, by i64 pass, through ref GridGeometry geo, for ReadOnlySpan<i64> order, from dyn ref ICells cells, as dyn ref ITextShaper shaper, i32 look = -1) uses alloc, console, suspend {
         return look if geo.columnWidth(d) <= 0.0
         let m = order[d]
         let i = slotOf(r, at: d)
@@ -648,10 +711,6 @@ public struct GridWindow {
             return look
         }
         return look if held
-        // Ask for row kind on the first cell of the row (R27).
-        if look < 0 && kind == RowKind.data {
-            kind = cells.rowKind(grid, at: r)
-        }
         let rl = look >= 0 ? look : cells.rowLook(grid, at: r)
         rowLooks[i] = rl < 0 ? 0 : rl
         var found = List<CellSpan>()
@@ -684,9 +743,20 @@ public struct GridWindow {
         return rowLooks[i]
     }
 
-    /// Resizes the slots for `kr` frozen rows, `kc` frozen columns and rings of at least `nr` rows and `nc` columns;
-    /// everything held is dropped.
+    /// Resizes the slots for `kr` frozen rows, `kc` frozen columns and rings of at least `nr` rows and `nc` columns.
+    /// Ordinary cells are dropped; dedicated group runs are re-slotted by row key so a column-ring growth is not a
+    /// group-text change (R5, R27).
     void reshape(ref this, i64 kr, by i64 kc, at i64 nr, for i64 nc) uses alloc {
+        var savedRows = List<i64>()
+        var savedTexts = List<string>()
+        var savedRuns = List<i64>()
+        for i in 0..rowKindKeys.length {
+            if rowKindKeys[i] >= 0 && rowKinds[i] == RowKind.group {
+                savedRows.append(rowKindKeys[i])
+                savedTexts.append(groupTexts[i].copy())
+                savedRuns.append(groupRuns[i])
+            }
+        }
         frozenRows = kr
         frozenColumns = kc
         ringRows = nr > ringRows ? nr : ringRows
@@ -706,6 +776,27 @@ public struct GridWindow {
         depths.clear()
         trees.clear()
         rowKinds.clear()
+        rowKindKeys.clear()
+        groupTexts.clear()
+        groupRuns.clear()
+        for _ in 0..(kr + ringRows) {
+            rowKinds.append(RowKind.data)
+            rowKindKeys.append(-1)
+            groupTexts.append("")
+            groupRuns.append(-1)
+        }
+        for j in 0..savedRows.length {
+            let r = savedRows[j]
+            if r < kr || ringRows > 0 {
+                let rs = rowSlot(r)
+                if rs >= 0 && rs < rowKinds.length {
+                    rowKinds[rs] = RowKind.group
+                    rowKindKeys[rs] = r
+                    groupTexts[rs] = savedTexts[j]
+                    groupRuns[rs] = savedRuns[j]
+                }
+            }
+        }
         for _ in 0..size {
             depths.append(0)
             trees.append(TreeState.leaf)
@@ -718,7 +809,6 @@ public struct GridWindow {
             cellRuns.append(-1)
             rowKeys.append(-1)
             colKeys.append(-1)
-            rowKinds.append(RowKind.data)
         }
     }
 }
diff --git a/src/kit/ui/control/grid.byn b/src/kit/ui/control/grid.byn
index 901d45e6..d1a740c8 100644
--- a/src/kit/ui/control/grid.byn
+++ b/src/kit/ui/control/grid.byn
@@ -251,6 +251,15 @@ struct UiGrid {
     i64 findAt = 0
     /// A tree key (`right`, `left`, `alt-right`, `alt-left`, logical) waiting for the next frame's cells (R59).
     string treeKey = ""
+    /// The direction of the last key move, used to move an active group row to the nearest data row after the frame (R27).
+    i64 groupNavDir = 1
+    bool groupNavShift = false
+    /// Whether the next frame must check the active row's kind; still frames do no `ICells` work (L040).
+    bool groupNavPending = false
+    /// Whether the frame owes the single `select` post for a deferred navigation key.
+    bool groupNavPost = false
+    /// Whether the deferred move is arrowsSelect=false cursor-only, which must not replace the selection.
+    bool groupNavCursor = false
     /// Whether ↑ ↓ Home End PageUp PageDown move the selection (true) or only the active row (R57).
     bool arrowsSelect = true
     /// Drags out and drops in (R60, `Ui.setGridDrags`), and the drop highlight: a view row, -1 the whole grid, -2 none.
@@ -360,6 +369,7 @@ struct UiGrid {
     /// mark) and its cells held in the window, frozen rows too, each with the cell padding both sides and, in a tree's
     /// column, the row's indent and disclosure box.
     f64 fitWidth(ref this, i64 d) {
+        return 0.0 if mode == .icons
         let pad = 2.0 * look.padding
         var best = 0.0
         if d < state.titles.length && state.titles[d] >= 0 && window.runs.entries[state.titles[d]].live {
@@ -423,6 +433,7 @@ struct UiGrid {
         rowCount = n < 0 ? 0 : n
         let g = GridShape { mode: mode, rows: rowCount, cols: order.length, rtl: geo.rtl }
         GridSelect.rowsChanged(ref selection, from: index, by: delta, for: g)
+        groupNavPending = true
         state.hoverRow = -1 if state.hoverRow >= index
         dirty = true
     }
@@ -511,6 +522,70 @@ struct UiGrid {
     }
 }
 
+/// Moves an active group row to the nearest data row after the window has filled (R27). The key event cannot ask
+/// `ICells`; this one active-row check and any crossed headers happen here, before painting. Shift keeps its anchor.
+void uiGridGroupSelectionOne<C>(ref Ui ui, at i64 k, to ref Platform p, for ref C cells) where C : ICells uses alloc {
+    return if !ui.grids[k].groupNavPending
+    ui.grids[k].groupNavPending = false
+    let post = ui.grids[k].groupNavPost
+    let cursor = ui.grids[k].groupNavCursor
+    ui.grids[k].groupNavPost = false
+    ui.grids[k].groupNavCursor = false
+    let active = ui.grids[k].selection.active
+    return if active.row < 0 || active.row >= ui.grids[k].rowCount
+    if cells.rowKind(ui.grids[k].id, at: active.row) == RowKind.data {
+        uiGridSelected(ref ui, at: k, to: ref p) if post
+        ui.grids[k].groupNavPending = false
+        return
+    }
+    let g = uiGridShape(ref ui, at: k)
+    let dir = ui.grids[k].groupNavDir < 0 ? i64(-1) : i64(1)
+    var target = i64(-1)
+    var r = active.row + dir
+    while r >= 0 && r < ui.grids[k].rowCount {
+        if cells.rowKind(ui.grids[k].id, at: r) == RowKind.data {
+            target = r
+            break
+        }
+        r += dir
+    }
+    // At an edge, use the nearest data row on the other side rather than leaving the active row on a header.
+    if target < 0 {
+        r = active.row - dir
+        while r >= 0 && r < ui.grids[k].rowCount {
+            if cells.rowKind(ui.grids[k].id, at: r) == RowKind.data {
+                target = r
+                break
+            }
+            r -= dir
+        }
+    }
+    if target < 0 {
+        if cursor {
+            // Cursor-only movement keeps the selected rows even when no data row remains to focus.
+            ui.grids[k].selection.active = GridCell {}
+            ui.grids[k].selection.anchor = GridCell {}
+        } else {
+            ui.grids[k].selection = GridSelection { rangeMax: ui.grids[k].selection.rangeMax }
+        }
+        uiGridSelected(ref ui, at: k, to: ref p)
+        ui.grids[k].groupNavPending = false
+        return
+    }
+    let col = g.mode == .cells ? active.col : i64(0)
+    let cell = GridCell { row: target, col: col < 0 ? i64(0) : col }
+    var changed = true
+    if cursor {
+        ui.grids[k].selection.active = cell
+        ui.grids[k].selection.anchor = cell
+    } else {
+        changed = ui.grids[k].groupNavShift ? GridSelect.extend(ref ui.grids[k].selection, to: cell, for: g)
+            : GridSelect.click(ref ui.grids[k].selection, at: cell, for: g)
+    }
+    uiGridSelected(ref ui, at: k, to: ref p) if changed || post
+    ui.grids[k].groupNavPending = false
+}
+
 /// The band order of `UiGrid.bands`: header, corner, frozen rows, frozen columns, body.
 GridBand uiGridBand(i64 k) {
     return GridBand.header if k == 0
@@ -578,6 +653,7 @@ void uiGridCounts<C>(ref Ui ui, for ref C cells) where C : ICells uses alloc {
         ui.grids[k].columnCount = cells.columnCount(id)
         if changed {
             // R14: the selection is held to the new count (`gridReset`, a load).
+            ui.grids[k].groupNavPending = true
             let g = uiGridShape(ref ui, at: k)
             GridSelect.clamp(ref ui.grids[k].selection, for: g)
             ui.grids[k].dirty = true
@@ -680,6 +756,7 @@ void uiGridBind<C>(ref Ui ui, to ref Platform p, for ref C cells) where C : ICel
         let box = ui.box(ui.grids[k].id)
         let names = uiGridNames(ref ui, at: k)
         ui.grids[k].fill(move geo, through: cells, at: box, by: f, from: names.span, as: sh)
+        uiGridGroupSelectionOne(ref ui, at: k, to: ref p, for: ref cells)
         // The cells' AXHelp (T23b): asked only while an assistive app reads the window.
         if p.axActive() {
             let _ = ui.grids[k].window.askTips(through: cells)
@@ -742,7 +819,7 @@ bool uiGridReveal(ref Ui ui, at i64 k) uses alloc {
     var ni = oi
     let n = geo.columns()
     let kc = geo.frozenColumns < n ? geo.frozenColumns : n
-    if c.col >= kc && c.col < n {
+    if geo.iconSize <= 0.0 && c.col >= kc && c.col < n {
         // The column's span in the scrolling area with the lead each side, so a revealed first or last column shows
         // its inset too.
         let start = geo.edges[c.col] - geo.edges[kc] + (kc == 0 ? geo.lead : 0.0) - geo.lead
@@ -865,6 +942,11 @@ GridGeometry uiGridGeometry(ref Ui ui, at i64 k, by f64 scale) uses alloc {
         geo.iconSpacingVertical = ui.grids[k].iconSpacingVertical * scale
         geo.iconLabelHeight = ui.grids[k].iconLabelHeight > 0.0 ? ui.grids[k].iconLabelHeight * scale : rh * 0.5
         geo.modelRowCount = ui.grids[k].rowCount
+        geo.headerHeight = 0.0
+        geo.frozenRows = 0
+        geo.frozenColumns = 0
+        geo.lead = 0.0
+        geo.offsetInline = 0.0
         geo.rowHeight = geo.iconCellHeight()
         // In icon view, rowCount is the number of icon rows (each containing multiple model rows)
         let perRow = geo.iconsPerRow()
@@ -885,13 +967,14 @@ PlatformRect? uiGridRowRect(ref Ui ui, for NodeId grid, at i64 row) uses alloc {
         continue unless ui.grids[k].id == grid
         let f = ui.pipeline.layout.factor
         let geo = uiGridGeometry(ref ui, at: k, by: 1.0)
-        return null if row < 0 || row >= geo.rowCount
+        return null if row < 0 || row >= geo.modelRowCount
         let pad = ui.box(grid)
-        // In icon mode, use iconRect for the icon row
         if geo.iconSize > 0.0 {
-            let iconBox = geo.iconRect(row, at: 0)
-            return PlatformRect { x: f64(pad.x) / f + iconBox.x, y: f64(pad.y) / f + iconBox.y, w: iconBox.w, h: iconBox.h + geo.iconLabelHeight }
+            let iconBox = geo.iconRect(geo.iconRow(row), at: geo.iconColumn(row))
+            return PlatformRect { x: f64(pad.x) / f + iconBox.x, y: f64(pad.y) / f + iconBox.y,
+                                  w: iconBox.w, h: iconBox.h + geo.iconLabelHeight }
         }
+        return null if row >= geo.rowCount
         return PlatformRect { x: f64(pad.x) / f, y: f64(pad.y) / f + geo.rowY(row), w: geo.width, h: geo.rowHeight }
     }
     return null
@@ -955,7 +1038,7 @@ bool uiGridSameGeometry(GridGeometry a, as GridGeometry b) {
     return false if a.width != b.width || a.height != b.height || a.headerHeight != b.headerHeight
         || a.rowHeight != b.rowHeight || a.gutter != b.gutter || a.lead != b.lead || a.frozenRows != b.frozenRows
         || a.frozenColumns != b.frozenColumns || a.offsetInline != b.offsetInline || a.offsetBlock != b.offsetBlock
-        || a.rtl != b.rtl || a.edges.length != b.edges.length || a.modelRowCount != b.modelRowCount
+        || a.rtl != b.rtl || a.edges.length != b.edges.length
         || a.iconSize != b.iconSize || a.iconSpacingHorizontal != b.iconSpacingHorizontal
         || a.iconSpacingVertical != b.iconSpacingVertical || a.iconLabelHeight != b.iconLabelHeight
     for i in 0..a.edges.length {
diff --git a/src/kit/ui/control/look/controls.css b/src/kit/ui/control/look/controls.css
index ed276667..dbd1ed19 100644
--- a/src/kit/ui/control/look/controls.css
+++ b/src/kit/ui/control/look/controls.css
@@ -259,6 +259,9 @@ table::part(header) {
 table::part(selection) { background-color: var(--grid-selection); color: var(--grid-selected-text); }
 table::part(selection-inactive) { background-color: var(--grid-selection-inactive); }
 table::part(hover) { background-color: var(--grid-hover); }
+table::part(group), table::part(group-text) { display: none; }
+table::part(group) { background-color: var(--grid-header); }
+table::part(group-text) { color: var(--grid-header-text); }
 /* A disabled overlay bar is not shown, hovered or not (5.6). */
 scrollView > scrollBar:disabled, list > scrollBar:disabled, textInput > scrollBar:disabled, table > scrollBar:disabled { background-color: transparent; }
 
diff --git a/src/kit/ui/control/ui.byn b/src/kit/ui/control/ui.byn
index 796b30c8..b7d291c5 100644
--- a/src/kit/ui/control/ui.byn
+++ b/src/kit/ui/control/ui.byn
@@ -743,6 +743,10 @@ public struct Ui {
         return if k < 0 || grids[k].mode == mode
         grids[k].mode = mode
         grids[k].state.mode = mode
+        let g = uiGridShape(ref this, at: k)
+        GridSelect.clamp(ref grids[k].selection, for: g)
+        grids[k].groupNavPending = true
+        grids[k].reveal = null
         grids[k].window.reset()
         grids[k].whole = true
         grids[k].dirty = true
@@ -761,7 +765,7 @@ public struct Ui {
     }
 
     /// Sets grid `grid`'s icon spacing in points (icon view only).
-    public void setIconSpacing(ref this, NodeId grid, horizontal f64 h, vertical f64 v) uses alloc {
+    public void setIconSpacing(ref this, NodeId grid, to f64 h, by f64 v) uses alloc {
         let k = gridAt(grid)
         return if k < 0 || !(h >= 0.0 && v >= 0.0) || (grids[k].iconSpacingHorizontal == h && grids[k].iconSpacingVertical == v)
         grids[k].iconSpacingHorizontal = h
@@ -838,6 +842,9 @@ public struct Ui {
         let k = gridAt(grid)
         return if k < 0
         grids[k].window.cellsIn(cells.row0, until: cells.row1, from: cells.col0, to: cells.col1)
+        if grids[k].selection.active.row >= cells.row0 && grids[k].selection.active.row < cells.row1 {
+            grids[k].groupNavPending = true
+        }
         grids[k].dirty = true
     }
 
@@ -847,6 +854,7 @@ public struct Ui {
         let k = gridAt(grid)
         return if k < 0
         grids[k].window.reset()
+        grids[k].groupNavPending = true
         grids[k].whole = true
         grids[k].dirty = true
     }
@@ -888,6 +896,10 @@ public struct Ui {
         var s = uiGridSelectionCopy(ref grids[k].selection)
         s.active.col = uiGridModel(ref this, at: k, for: s.active.col)
         s.anchor.col = uiGridModel(ref this, at: k, for: s.anchor.col)
+        if grids[k].mode == .icons {
+            s.active.col = 0
+            s.anchor.col = 0
+        }
         return s
     }
 
@@ -915,6 +927,9 @@ public struct Ui {
         grids[k].selection.anchor.col = uiGridDisplay(ref this, at: k, for: nc) if nc >= 0
         let g = uiGridShape(ref this, at: k)
         GridSelect.clamp(ref grids[k].selection, for: g)
+        grids[k].groupNavPending = true
+        grids[k].groupNavPost = false
+        grids[k].groupNavCursor = false
         grids[k].dirty = true
     }
 
@@ -932,6 +947,11 @@ public struct Ui {
             let _ = GridSelect.click(ref s, at: GridCell { row: cell.row, col: d < 0 ? i64(0) : d }, for: g)
         }
         grids[k].selection = move s
+        grids[k].groupNavDir = 1
+        grids[k].groupNavShift = false
+        grids[k].groupNavPending = true
+        grids[k].groupNavPost = false
+        grids[k].groupNavCursor = false
         grids[k].dirty = true
         let a = grids[k].selection.active
         grids[k].reveal = GridCell { row: a.row, col: (grids[k].mode == .rows || grids[k].mode == .icons) ? i64(-1) : a.col } if a.row >= 0
@@ -943,7 +963,7 @@ public struct Ui {
         let k = gridAt(grid)
         return false if k < 0 || row < 0
         let g = uiGridShape(ref this, at: k)
-        return false if row >= g.rows
+        return false if row >= g.rows || grids[k].window.holdsGroup(row)
         let changed = GridSelect.toggle(ref grids[k].selection, at: GridCell { row: row, col: 0 }, for: g)
         uiGridSelected(ref this, at: k, to: ref p) if changed
         return changed
diff --git a/testdata/golden/ui/gallery-en.png b/testdata/golden/ui/gallery-en.png
index 75850f5a..c2c6d16e 100644
Binary files a/testdata/golden/ui/gallery-en.png and b/testdata/golden/ui/gallery-en.png differ
diff --git a/tests/control-grid-node.test.byn b/tests/control-grid-node.test.byn
index b881183a..b58b12b5 100644
--- a/tests/control-grid-node.test.byn
+++ b/tests/control-grid-node.test.byn
@@ -94,21 +94,21 @@ List<string> gnScript(i64 rows) uses alloc, console, suspend {
     return lines
 }
 
-test "R1: a grid is one table node, a content part, five bands each with a text child, two bars and seven look parts" {
+test "R1: a grid is one table node, a content part, five bands each with a text child, two bars and nine look parts" {
     var ui = gnUi()
     var cells = GnCells { rows: 1000 }
     var p = gnPlatform(ref ui, for: ref cells)
     let g = gnGrid(ref ui)
     assert (ui.table.role(g) catch Role.generic) == Role.table
-    // table, content, 5 bands + 5 texts, 2 bars + 2 thumbs, 7 look parts (T13).
-    assert gnNodes(ref ui, for: g) == 23
+    // table, content, 5 bands + 5 texts, 2 bars + 2 thumbs, 9 look parts (T13).
+    assert gnNodes(ref ui, for: g) == 25
     assert ui.part(g, as: "content") is not null
     assert ui.part(g, as: "bar-block") is not null
     assert ui.part(g, as: "bar-inline") is not null
     var big = gnUi()
     var many = GnCells { rows: 1000000 }
     var q = gnPlatform(ref big, for: ref many)
-    assert gnNodes(ref big, for: gnGrid(ref big)) == 23
+    assert gnNodes(ref big, for: gnGrid(ref big)) == 25
     let _ = p.nextEvent()
     let _ = q.nextEvent()
 }
@@ -155,7 +155,7 @@ test "L034: nodes and per-frame work are equal for 1,000 and 1,000,000 rows unde
     for i in 0..small.length {
         assert small[i] == large[i]
     }
-    assert small[0].contains("nodes 23")
+    assert small[0].contains("nodes 25")
     // A page down entered cells (a row or two stay inside the overscan); every scroll painted; the still last frame
     // did nothing.
     assert !small[3].contains("texts 0 ") && small[1].contains("runs 6")
diff --git a/tests/ui-gallery.test.byn b/tests/ui-gallery.test.byn
index 9a6daef5..3a92a775 100644
--- a/tests/ui-gallery.test.byn
+++ b/tests/ui-gallery.test.byn
@@ -62,7 +62,7 @@ string glClick(PlatformAxNode n) uses alloc => $"click:{i64(n.frame.x + n.frame.
 string glClickTop(PlatformAxNode n) uses alloc => $"click:{i64(n.frame.x + n.frame.w / 2.0)}x{i64(n.frame.y + 5.0)}"
 
 /// The scroll that brings the last section into view.
-const string glDown = "scroll:0x-600@450x300"
+const string glDown = "scroll:0x-1200@450x300"
 
 test "ui-gallery T1: the first frame holds each control, named from the English catalog" {
     var p = glRun("")
@@ -89,6 +89,10 @@ test "ui-gallery T1: the first frame holds each control, named from the English
     assert glCount(ref p, as: "AXStaticText", for: "First pane") == 1
     assert glCount(ref p, as: "AXStaticText", for: "Second pane") == 1
     assert glCount(ref p, as: "AXStaticText", for: "Row \u{2068}1\u{2069}") == 1
+    assert glById(ref p, for: "grouped-grid").role == "AXTable"
+    assert glById(ref p, for: "icon-grid").role == "AXTable"
+    assert glCount(ref p, as: "AXGroup", for: "Today") == 1
+    assert glCount(ref p, as: "AXGroup", for: "Yesterday") == 1
     assert glById(ref p, for: "heading").name == "Every control"
     assert glById(ref p, for: "status-text").name == "Ready"
 }
@@ -147,13 +151,14 @@ test "ui-gallery T4: a second switch right after the first drops the first load"
     assert announced == 1
 }
 
-test "ui-gallery T5: narrowed to 480 points the six sections stay inside the window and apart" {
+test "ui-gallery T5: narrowed to 480 points the seven sections stay inside the window and apart" {
     var p = glRun("resize:480x640")
     var ids = List<string>()
     ids.append("section-text")
     ids.append("section-choices")
     ids.append("section-media")
     ids.append("section-collections")
+    ids.append("section-grids")
     ids.append("section-feedback")
     ids.append("section-overlays")
     var boxes = List<PlatformRect>()
@@ -260,7 +265,7 @@ test "ui-gallery T12: the icon, image and canvas sit side by side from the start
 
 test "ui-gallery T13: sections stand 24 points apart, wider than the 8 points between controls inside one" {
     var p = glRun("")
-    let ids = ["section-text", "section-choices", "section-media", "section-collections", "section-feedback", "section-overlays"]
+    let ids = ["section-text", "section-choices", "section-media", "section-collections", "section-grids", "section-feedback", "section-overlays"]
     for i in 1..ids.length {
         let a = glById(ref p, for: ids[i - 1]).frame
         let b = glById(ref p, for: ids[i]).frame
diff --git a/tests/ui-goldens.test.byn b/tests/ui-goldens.test.byn
index 6a7148e4..016b3ea0 100644
--- a/tests/ui-goldens.test.byn
+++ b/tests/ui-goldens.test.byn
@@ -48,3 +48,9 @@ test "ui-goldens: the controls gallery in English matches gallery-en" {
     print(r) if r is not null
     assert r is null
 }
+
+test "ui-goldens: the gallery's group headers and icon view match gallery-grids" {
+    let r = uiGoldenCheck(5)
+    print(r) if r is not null
+    assert r is null
+}
diff --git a/work/status/current.md b/work/status/current.md
index c46fcb51..356b9d32 100644
--- a/work/status/current.md
+++ b/work/status/current.md
@@ -1,27 +1,28 @@
-# Current Task: Verify compilation and test group headers/icon view
+# Current Task: Add icon image support
 
-**Task:** Verify compilation of all changes, then test group header and icon view implementation
+**Task:** Add icon image support through `ICells` and replace the icon view's bordered placeholders with real images
 
-**From:** work/tasklist.md (plan 014: Grid group headers and icon view)
+**From:** work/tasklist.md V2 (plan 014 T9)
 
-**Started:** 2026-12-21 (session 3)
+**Started:** 2026-12-21 (session 4)
 
-## Status
-- All Neon review findings have been addressed in commits fac82916 and 0a27d0e6
-- Documentation updated in commit f879d4c6
-- Compilation verification and testing remain
+**Restart note:** V1 has been reviewed and verified; commit it before starting these V2 edits. The earlier stop/review state is in `docs/handoffs/2026-12-21-session-4-handoff.md`.
+
+## Dependencies
+- V1 is complete: 2,797 tests, l10n-check, final Neon review and all enacted laws pass.
+- The gallery already has separate grouped-table and icon grids with localized text.
 
 ## What to do
-1. Run build to verify compilation: `B=$(bash scripts/install-bayan.sh) && $B build`
-2. Fix any compilation errors that appear
-3. Test group header rendering
-4. Test icon view rendering and selection
-5. Add tests and demo updates
+1. Reuse the kit's existing decoded-image mechanism or add the smallest `ICells` icon hook that fits its ownership rules.
+2. Paint the image inside `GridGeometry.iconRect`, preserving selection, hover, RTL, clipping and entered-cell damage.
+3. Supply real file icons in `src/demos/gallery/gallery.byn`; keep text catalog-localized.
+4. Add image/no-image, scale, RTL and virtualization tests and refresh the affected golden.
 
-## Files to check
-- All modified files in commits fac82916, 0a27d0e6, f879d4c6
-- Build output for errors
-- Test output for failures
+## Files to modify
+- `src/kit/ui/control/grid.byn` / `grid-window.byn` (only if the image hook needs cached data)
+- `src/kit/ui/control/grid-paint.byn`
+- `src/demos/gallery/gallery.byn`
+- `tests/control-grid-icon.test.byn` and the UI golden cases
 
-## Next task
-After this: Add icon image support and demo updates (from work/tasklist.md)
+## Separate follow-up
+Sticky headers and group-aware icon-row layout are V3, not prerequisites for real images in the existing icon grid.
diff --git a/work/status/next.md b/work/status/next.md
index a374eadd..f32f8da6 100644
--- a/work/status/next.md
+++ b/work/status/next.md
@@ -1,22 +1,18 @@
-# Next Task: Add icon image support and demo updates
+# Next Task: Design sticky and group-aware icon layouts
 
-**Task:** Add icon image support via ICells interface and update demo for icon view and group headers
+**Task:** Design sticky group headers and a group-aware model-row/icon-row mapping
 
-**From:** work/tasklist.md (plan 014: Grid group headers and icon view)
+**From:** work/tasklist.md V3 and the 2026-12-21 entries in `work/todo.md`
 
-**Priority:** Medium (after compilation verification)
-
-## Dependencies
-- Compilation must be verified first
-- Group headers and icon view must be tested
+## Problems to solve
+- Table group headers currently scroll naturally; no scroll-to-current-group connection exists for a sticky overlay.
+- Icon mode currently skips group rows and leaves blank icon slots; headers do not sit above their groups.
+- Any mapping must preserve viewport-bounded work for very large row counts.
 
 ## What to do
-1. Add icon image support to ICells interface or use existing mechanisms
-2. Update icon painting to use actual images instead of placeholders
-3. Add demo showing icon view with group headers
-4. Update gallery demo
+1. Choose the row-kind/group index and its update/invalidation rules before changing geometry.
+2. Specify sticky damage and RTL behavior, plus icon-group hit-testing, navigation, copy and AX records.
+3. Write the plan and tests first; then implement painting and gallery coverage.
 
-## Files to modify
-- `src/kit/ui/control/grid-paint.byn` (icon image painting)
-- `src/demos/gallery/gallery.byn` (demo)
-- Possibly `src/kit/ui/control/grid.byn` (ICells interface)
+## Dependencies
+- V2 (real icon images) can land independently in the existing icon grid.
diff --git a/work/status/previous.md b/work/status/previous.md
index 05346726..e8cdcfd9 100644
--- a/work/status/previous.md
+++ b/work/status/previous.md
@@ -1,24 +1,22 @@
-# Previous Task: Address Neon review findings for group headers and icon view
+# Previous Task: Verify compilation and test group headers/icon view
 
-**Task:** Fix all issues identified by Neon in review of plan 014 implementation
-
-**Status:** COMPLETED
-
-**Commits:**
-- fac82916: Part 1 - Critical compilation and basic functionality fixes
-- 0a27d0e6: Part 2 - Icon mode virtualization and selection fixes  
-- f879d4c6: Documentation updates
+**Status:** COMPLETED 2026-12-21 on `feat/grid-group-headers-icon-view`
 
 ## What was done
-- Fixed all critical compilation errors (7 issues)
-- Fixed all high priority runtime bugs (10 issues)
-- Fixed icon mode virtualization (ring buffer sizing)
-- Fixed group header model column 0 usage (R27)
-- Fixed selection in icon mode
-- Fixed RTL support
-- Updated documentation
+- Fixed the remaining Bayān compilation errors and grid damage/node-count regressions.
+- Added dedicated group-text caching across horizontal scroll/reshape, full-strip group painting/damage, navigation and copy skipping, and AXGroup records.
+- Completed icon model-row/icon-row geometry, RTL/gap hit-testing, reordered model-column-0 labels, icon+label selection/damage, visual-row keys, rubber-band selection and AXCells.
+- Added localized grouped/icon galleries, UI coverage and the `gallery-grids` golden.
+- Added `tests/control-grid-group.test.byn` and `tests/control-grid-icon.test.byn`.
 
-## Neon Review Results
-- Round 1: 17 issues identified, all fixed
-- Round 2: 10 issues identified, all fixed
-- All critical and high priority issues resolved
+## Verification
+- `B=$(bash scripts/install-bayan.sh) && "$B" test`: **2,797 passed**.
+- `bash scripts/l10n-check.sh`: generated files and catalogs pass.
+- Plan T7/T8 and tasklist V1 are ticked. V2 (icon images) is current; V3 (sticky/group-aware icon layout) is next.
+
+## Review
+Fresh Neon reviews found and helped fix RTL drag coordinates, group-only invalidation, icon autoscroll and cursor-only group navigation. The final Neon review returned no findings. The full laws run passed: **All laws hold (36 enacted, 19 proposed)**. See `docs/handoffs/2026-12-21-014-neon-connections.md`.
+
+## Open follow-ups
+- Sticky group headers and group-aware icon-row layout are recorded in `work/todo.md` and tasklist V3.
+- Icon images remain bordered placeholders until V2.
diff --git a/work/tasklist.md b/work/tasklist.md
index 4072ad54..3c8a7f32 100644
--- a/work/tasklist.md
+++ b/work/tasklist.md
@@ -118,3 +118,9 @@ order: Windows first (owner, 2026-12-10); milestones unchanged.
 - [x] C2 Text view per decision 014: tabs on wrapped rows measure from the row's start edge (LTR and RTL); multi-copy in
   document order, empty skipped; M ≠ N paste puts the whole clipboard at each caret; ⌃⌫ deletes only the last mark
   (as the field and NSTextView, todo line) — done when: tests for each, goldens updated, `bayan test` green
+
+## Plan 014 verification and follow-ups (details in `docs/plans/2026-12-21-014-grid-group-headers-icon-view.md`)
+
+- [x] V1 Verify compilation and test group headers/icon view — 2,797 tests, l10n-check, Neon review and laws pass; T7/T8 done 2026-12-21
+- [ ] V2 Add icon image support through `ICells` and replace the gallery's bordered placeholders with real images
+- [ ] V3 Design sticky group headers and group-aware icon-row layout, including hit-testing, AX and tests (from `work/todo.md`)
diff --git a/work/todo.md b/work/todo.md
index 275db02f..290709d6 100644
--- a/work/todo.md
+++ b/work/todo.md
@@ -9,6 +9,11 @@ wish list; the value is in recording the ones nobody has got to yet.
 
 ## Now-ish
 
+- 2026-12-21 (plan 014 follow-up): group headers scroll naturally but are not sticky. Design a scroll-to-current-group
+  mapping that does not walk all rows per frame, then add overlay painting, damage, RTL and scroll tests.
+- 2026-12-21 (plan 014 follow-up): icon mode skips group rows and leaves blank icon slots. Design a group-aware
+  model-row/icon-row mapping (with an index that preserves virtualization) so headers sit above groups across the full
+  width; cover painting, hit-testing, navigation, copy and AX.
 - 2026-12-10 remove Swift host when bayan FFI emits calls (coordination board: lawh → bayan FFI). When bayan posts
   that FFI with items (1)–(6) is on its dev, this is Lawh's next task, before new features: `kit.platform` calls
   CoreText/AppKit itself per `docs/architecture/001-platform-boundary.md`, `demo/bidi-caret/macos/` goes.
diff --git a/tests/control-grid-group.test.byn b/tests/control-grid-group.test.byn
new file mode 100644
index 00000000..290a1781
--- /dev/null
+++ b/tests/control-grid-group.test.byn
@@ -0,0 +1,222 @@
+// Plan 014 T7: group headers (spec 017 R27) stay held across horizontal scrolling, paint across the row, stay out
+// of copy and keyboard/pointer navigation, and publish AXGroup records instead of ordinary row/cell records.
+import kit.locale
+import kit.platform
+import kit.ui.control
+import kit.ui.node
+import kit.ui.render.contract
+import kit.ui.testkit
+
+struct GHeaderCells : ICells {
+    i64 rows
+    i64 groups = 0
+    public i64 texts = 0
+
+    bool group(i64 row) => row >= 0 && row < 64 && ((groups >> u64(row)) & 1) == 1
+
+    public i64 rowCount(NodeId grid) => rows
+    public i64 columnCount(NodeId grid) => 3
+    public RowKind rowKind(NodeId grid, at i64 row) => group(row) ? RowKind.group : RowKind.data
+    public string text(ref this, NodeId grid, at i64 row, for i64 col) uses alloc {
+        texts += 1
+        return $"Group {row}" if col == 0 && group(row)
+        return $"r{row}c{col}"
+    }
+}
+
+GridGeometry ghGeometry(i64 rows, by f64 offset) uses alloc {
+    var cols = List<GridColumn>()
+    var order = List<i64>()
+    for c in 0..3 {
+        cols.append(GridColumn { title: Text.verbatim("c"), width: 80.0 })
+        order.append(c)
+    }
+    return GridGeometry { width: 150.0, height: 100.0, headerHeight: 20.0, rowHeight: 20.0, rowCount: rows,
+                          modelRowCount: rows, offsetInline: offset, edges: GridGeometry.prefixSums(ref cols, by: ref order) }
+}
+
+GridPaintState ghState() uses alloc {
+    var st = GridPaintState { mode: GridMode.cells }
+    for c in 0..3 {
+        st.order.append(c)
+        st.kinds.append(ColumnKind.text)
+    }
+    return st
+}
+
+NodeId gheadGrid(ref Ui ui) => ui.table.firstChild(ui.root) catch panic("no grid") ?? panic("no grid")
+
+Ui gheadUi() uses alloc {
+    var ui = Ui.makeDefault(by: GlyphSource.synthetic())
+    var cols = List<GridColumn>()
+    for c in 0..3 {
+        cols.append(GridColumn { title: Text.verbatim("c"), width: 80.0 })
+    }
+    let _ = ui.grid(to: ui.root, from: move cols, by: 20.0)
+    return ui
+}
+
+void gheadSend(ref Ui ui, from PlatformEvent e, to ref Platform p, for ref GHeaderCells cells) uses alloc, console, suspend {
+    let _ = ui.handle(e, to: ref p)
+    control.uiFrame(ref ui, to: ref p, for: ref cells)
+}
+
+Platform gheadPlatform(ref Ui ui, for ref GHeaderCells cells) uses alloc, console, suspend {
+    var p = UiTest.fake("", at: 400.0, by: 300.0)
+    gheadSend(ref ui, from: p.nextEvent(), to: ref p, for: ref cells)
+    return p
+}
+
+List<i64> gheadSelects(ref Platform p) uses alloc, console, suspend {
+    var got = List<i64>()
+    while true {
+        let e = p.nextEvent()
+        break if e.kind == .quit
+        got.append(i64(e.x)) if e.kind == .control && e.key == "select"
+    }
+    return got
+}
+
+test "014 T7 R27 a group asks only for text(row, 0), survives column scrolling and damages its whole strip" {
+    var cells = GHeaderCells { rows: 1, groups: 1 }
+    var shaper = FakeTextShaper { unit: 6.0 }
+    var w = GridWindow { font: GridRunStyle { size: 13.0 } }
+    var geo = ghGeometry(1, by: 160.0) // model column 0 is offscreen
+    var order = List<i64>()
+    for c in 0..3 {
+        order.append(c)
+    }
+    let _ = w.frame(ref geo, by: order.span, through: cells, as: shaper)
+    assert cells.texts == 1 && w.texts == 1 && w.entered.length == 1
+    assert w.holdsGroup(0) && w.rowKind(0) == RowKind.group
+    assert !w.has(0, at: 2, for: 2)
+    let damage = GridPaint.entered(w, for: GridBand.body, through: geo, at: Rect { x: 0, y: 0, w: 150, h: 100 })
+    assert damage.length == 1 && damage[0].w == 150 && damage[0].h == 20
+    var st = ghState()
+    st.ellipsis = GridPaint.ellipsis(w.font, by: shaper)
+    var sel = GridSelection {}
+    let look = GridLook { group: Rgba { r: 12, g: 34, b: 56, a: 255 }, groupText: Rgba { r: 255, g: 255, b: 255, a: 255 } }
+    let painted = GridPaint.paint(w, for: GridBand.body, through: geo, by: ref sel, as: look,
+                                  at: Rect { x: 0, y: 0, w: 150, h: 100 }, from: st)
+    assert painted.text.runs.length > 0 // the dedicated group run, not an ordinary cell
+    var found = false
+    for q in painted.band.rects {
+        if q.fill == (look.group ?? look.background) {
+            found = q.rect.w == 150 && q.rect.h == 20
+        }
+    }
+    assert found
+    // Scrolling back over model column 0 does not ask for the group text again or create ordinary group cells.
+    geo.offsetInline = 0.0
+    let _ = w.frame(ref geo, by: order.span, through: cells, as: shaper)
+    assert cells.texts == 1 && w.holdsGroup(0) && !w.has(0, at: 0, for: 0) && w.entered.length == 0
+}
+
+test "014 T7 R27 copy omits group rows and counts only the data cells copied" {
+    var cells = GHeaderCells { rows: 5, groups: (i64(1) << 1) | (i64(1) << 3) }
+    var cols = List<GridColumn>()
+    var order = List<i64>()
+    for c in 0..2 {
+        cols.append(GridColumn { title: Text.verbatim("c"), width: 80.0 })
+        order.append(c)
+    }
+    var sel = GridSelection {}
+    let shape = GridShape { mode: GridMode.cells, rows: 5, cols: 2 }
+    let _ = GridSelect.all(ref sel, for: shape)
+    let node = NodeId { slot: 0, generation: 0 }
+    let copied = control.gridTsvCopy(ref cells, for: node, at: ref sel, by: ref cols, as: ref order)
+    assert !copied.tooLarge && copied.cells == 6
+    assert copied.text == "r0c0\tr0c1\nr2c0\tr2c1\nr4c0\tr4c1\n"
+    assert cells.texts == 6
+}
+
+test "014 T7 R27 keyboard and pointer navigation skip headers, including an offscreen End target" {
+    var ui = gheadUi()
+    let grid = gheadGrid(ref ui)
+    var cells = GHeaderCells { rows: 20, groups: (i64(1) << 1) | (i64(1) << 2) | (i64(1) << 19) }
+    var p = gheadPlatform(ref ui, for: ref cells)
+    // AX: a header is an AXGroup, not an AXRow with ordinary cells.
+    var group = -1
+    for i in 0..p.published.length {
+        group = i if p.published[i].role == "AXGroup" && p.published[i].name == "Group 1"
+    }
+    assert group >= 0 && p.published[group].frame.h == 20.0
+    for n in p.published {
+        assert !(n.role == "AXRow" && n.placeIndex == 1)
+        assert !(n.role == "AXCell" && n.value == "r1c0")
+    }
+    ui.focusCell(grid, at: GridCell { row: 0, col: 0 })
+    gheadSend(ref ui, from: PlatformEvent { kind: .tick, x: 0.1 }, to: ref p, for: ref cells)
+    let _ = gheadSelects(ref p)
+    gheadSend(ref ui, from: PlatformEvent { kind: .key, key: "down" }, to: ref p, for: ref cells)
+    assert ui.activeRow(grid) == 3
+    let down = gheadSelects(ref p)
+    assert down.length == 1 && down[0] == 3 // no intermediate post for header row 1
+    gheadSend(ref ui, from: PlatformEvent { kind: .key, key: "up" }, to: ref p, for: ref cells)
+    assert ui.activeRow(grid) == 0
+    // Shift keeps its anchor while the active row jumps over both headers.
+    gheadSend(ref ui, from: PlatformEvent { kind: .key, key: "shift-down" }, to: ref p, for: ref cells)
+    let extended = ui.gridSelection(grid)
+    assert extended.active.row == 3 && extended.anchor.row == 0
+    // End first lands on the offscreen header row 19; the frame moves it back to the nearest data row.
+    ui.focusCell(grid, at: GridCell { row: 0, col: 0 })
+    gheadSend(ref ui, from: PlatformEvent { kind: .tick, x: 0.2 }, to: ref p, for: ref cells)
+    let _ = gheadSelects(ref p)
+    gheadSend(ref ui, from: PlatformEvent { kind: .key, key: "end" }, to: ref p, for: ref cells)
+    assert ui.activeRow(grid) == 18
+    let ended = gheadSelects(ref p)
+    assert ended.length == 1 && ended[0] == 18 // no intermediate post for offscreen header row 19
+    // A press directly on a held header selects nothing.
+    ui.focusCell(grid, at: GridCell { row: 0, col: 0 })
+    gheadSend(ref ui, from: PlatformEvent { kind: .tick, x: 0.3 }, to: ref p, for: ref cells)
+    gheadSend(ref ui, from: PlatformEvent { kind: .mouseDown, x: 40.0, y: 50.0 }, to: ref p, for: ref cells)
+    gheadSend(ref ui, from: PlatformEvent { kind: .mouseUp, x: 40.0, y: 50.0 }, to: ref p, for: ref cells)
+    assert ui.activeRow(grid) == 0
+}
+
+test "014 T7 R27 arrowsSelect=false skips a header without replacing the selection" {
+    var ui = gheadUi()
+    let grid = gheadGrid(ref ui)
+    var cells = GHeaderCells { rows: 20, groups: (i64(1) << 1) | (i64(1) << 2) }
+    var p = gheadPlatform(ref ui, for: ref cells)
+    ui.setArrowsSelect(grid, to: false)
+    ui.focusCell(grid, at: GridCell { row: 0, col: 0 })
+    gheadSend(ref ui, from: PlatformEvent { kind: .tick, x: 0.1 }, to: ref p, for: ref cells)
+    gheadSend(ref ui, from: PlatformEvent { kind: .key, key: "down" }, to: ref p, for: ref cells)
+    assert ui.activeRow(grid) == 3
+    assert ui.rowSelected(grid, at: 0) && !ui.rowSelected(grid, at: 3)
+}
+
+test "014 T7 R27 rowsFrom invalidates group-only row metadata" {
+    var cells = GHeaderCells { rows: 1, groups: 1 }
+    var shaper = FakeTextShaper { unit: 6.0 }
+    var w = GridWindow { font: GridRunStyle { size: 13.0 } }
+    var geo = ghGeometry(1, by: 0.0)
+    var order = List<i64>()
+    for c in 0..3 {
+        order.append(c)
+    }
+    let _ = w.frame(ref geo, by: order.span, through: cells, as: shaper)
+    assert cells.texts == 1 && w.holdsGroup(0)
+    cells.groups = 0 // the row at the insertion point is now data; a group has no ordinary slot to invalidate
+    w.rowsFrom(0)
+    let _ = w.frame(ref geo, by: order.span, through: cells, as: shaper)
+    assert !w.holdsGroup(0)
+    assert cells.texts == 4 // the old header text plus the three newly entered ordinary cells' text calls
+}
+
+test "014 T7 R27 cellsIn marks a group-only invalidation dirty" {
+    var cells = GHeaderCells { rows: 1, groups: 1 }
+    var shaper = FakeTextShaper { unit: 6.0 }
+    var w = GridWindow { font: GridRunStyle { size: 13.0 } }
+    var geo = ghGeometry(1, by: 0.0)
+    var order = List<i64>()
+    for c in 0..3 {
+        order.append(c)
+    }
+    let _ = w.frame(ref geo, by: order.span, through: cells, as: shaper)
+    assert cells.texts == 1
+    w.cellsIn(0, until: 1, from: 0, to: 1)
+    let _ = w.frame(ref geo, by: order.span, through: cells, as: shaper)
+    assert cells.texts == 2 // the dedicated group text is asked again, rather than left stale on a still frame
+}
diff --git a/tests/control-grid-icon.test.byn b/tests/control-grid-icon.test.byn
new file mode 100644
index 00000000..18271ebc
--- /dev/null
+++ b/tests/control-grid-icon.test.byn
@@ -0,0 +1,274 @@
+// Plan 014 T7: icon geometry and hit-testing (including RTL and the gaps), visual-row keyboard movement, model-column-0
+// labels under a reorder, selection around icon + label, entered-cell damage, and icon items in the AX tree.
+import kit.locale
+import kit.platform
+import kit.ui.control
+import kit.ui.node
+import kit.ui.render.contract
+import kit.ui.testkit
+
+struct IconCells : ICells {
+    i64 rows
+    public i64 texts = 0
+
+    public i64 rowCount(NodeId grid) => rows
+    public i64 columnCount(NodeId grid) => 2
+    public string text(ref this, NodeId grid, at i64 row, for i64 col) uses alloc {
+        texts += 1
+        return $"r{row}c{col}"
+    }
+}
+
+GridGeometry icGeometry(bool rtl = false) uses alloc {
+    var cols = List<GridColumn>()
+    var order = List<i64>()
+    cols.append(GridColumn { title: Text.verbatim("a"), width: 80.0 })
+    cols.append(GridColumn { title: Text.verbatim("b"), width: 80.0 })
+    order.append(1)
+    order.append(0) // model column 0 is display column 1
+    return GridGeometry { width: 112.0, height: 144.0, headerHeight: 0.0, rowHeight: 72.0, rowCount: 2,
+                          modelRowCount: 4, iconSize: 48.0, iconSpacingHorizontal: 8.0, iconSpacingVertical: 8.0,
+                          iconLabelHeight: 16.0, rtl: rtl, edges: GridGeometry.prefixSums(ref cols, by: ref order) }
+}
+
+GridPaintState icState() uses alloc {
+    var st = GridPaintState { mode: GridMode.icons }
+    st.order.append(1)
+    st.order.append(0)
+    st.kinds.append(ColumnKind.text)
+    st.kinds.append(ColumnKind.text)
+    return st
+}
+
+test "014 T7 icon geometry packs rows, maps model rows, mirrors RTL and excludes the gaps from hits" {
+    var cols = List<GridColumn>()
+    var order = List<i64>()
+    cols.append(GridColumn { title: Text.verbatim("a"), width: 80.0 })
+    order.append(0)
+    var geo = GridGeometry { width: 384.0, height: 216.0, rowHeight: 72.0, rowCount: 3, modelRowCount: 20,
+                             iconSize: 48.0, iconSpacingHorizontal: 8.0, iconSpacingVertical: 8.0, iconLabelHeight: 16.0,
+                             frozenRows: 2, frozenColumns: 1, edges: GridGeometry.prefixSums(ref cols, by: ref order) }
+    assert geo.iconCellWidth() == 56.0 && geo.iconCellHeight() == 72.0
+    assert geo.iconsPerRow() == 7 // the last icon needs no trailing spacing: 7 * 48 + 6 * 8 = 384
+    assert geo.iconRow(8) == 1 && geo.iconColumn(8) == 1
+    assert geo.iconRowStart(1) == 7 && geo.iconRowCount(2) == 6
+    assert geo.contentWidth() == 384.0 && geo.frozenWidth() == 0.0 && geo.frozenHeight() == 0.0
+    let icon = geo.iconRect(1, at: 1)
+    let label = geo.iconLabelRect(1, at: 1)
+    assert icon.x == 56.0 && icon.y == 72.0 && icon.w == 48.0 && icon.h == 48.0
+    assert label.x == 56.0 && label.y == 120.0 && label.w == 48.0 && label.h == 16.0
+    assert geo.hit(60.0, at: 76.0).row == 8
+    assert geo.hit(160.0, at: 76.0).kind == GridHitKind.none // horizontal gap after column 1's icon
+    assert geo.hit(60.0, at: 140.0).kind == GridHitKind.none // vertical gap below column 0's label
+    geo.offsetBlock = 72.0
+    assert geo.iconRect(1, at: 1).y == 0.0
+    assert geo.hit(60.0, at: 4.0).row == 8
+    geo.offsetBlock = 0.0
+    geo.rtl = true
+    let mirrored = geo.iconRect(0, at: 0)
+    assert mirrored.x == 336.0 && mirrored.y == 0.0
+    assert geo.hit(340.0, at: 4.0).row == 0
+    assert geo.hit(332.0, at: 4.0).kind == GridHitKind.none // mirror of the first icon's end-side gap
+}
+
+test "014 T7 icon selection keys move by visual rows and pages; RTL swaps inline arrows" {
+    let shape = GridShape { mode: GridMode.icons, rows: 20, cols: 3, page: 2, iconsPerRow: 4 }
+    var sel = GridSelection {}
+    let _ = GridSelect.click(ref sel, at: GridCell { row: 0, col: 0 }, for: shape)
+    var res = GridSelect.key(ref sel, by: "down", for: shape)
+    assert res.handled && res.changed && sel.active.row == 4
+    res = GridSelect.key(ref sel, by: "right", for: shape)
+    assert res.changed && sel.active.row == 5
+    res = GridSelect.key(ref sel, by: "up", for: shape)
+    assert res.changed && sel.active.row == 1
+    res = GridSelect.key(ref sel, by: "pagedown", for: shape)
+    assert res.changed && sel.active.row == 9
+    res = GridSelect.key(ref sel, by: "cmd-left", for: shape)
+    assert res.changed && sel.active.row == 8
+    res = GridSelect.key(ref sel, by: "cmd-right", for: shape)
+    assert res.changed && sel.active.row == 11
+    res = GridSelect.key(ref sel, by: "shift-down", for: shape)
+    assert res.changed && sel.active.row == 15 && sel.anchor.row == 11
+    var rtl = GridSelection {}
+    let rightToLeft = GridShape { mode: GridMode.icons, rows: 20, cols: 3, rtl: true, iconsPerRow: 4 }
+    let _ = GridSelect.click(ref rtl, at: GridCell { row: 5, col: 0 }, for: rightToLeft)
+    res = GridSelect.key(ref rtl, by: "left", for: rightToLeft)
+    assert res.changed && rtl.active.row == 6
+}
+
+test "014 T7 icon paint holds only model column 0 labels, selects icon + label and mirrors the selection" {
+    var geo = icGeometry()
+    var cells = IconCells { rows: 4 }
+    var shaper = FakeTextShaper { unit: 6.0 }
+    var w = GridWindow { font: GridRunStyle { size: 13.0 } }
+    var st = icState()
+    st.ellipsis = GridPaint.ellipsis(w.font, by: shaper)
+    let _ = w.frame(ref geo, by: st.order.span, through: cells, as: shaper)
+    assert cells.texts == 4 && w.entered.length == 4
+    for r in 0..4 {
+        assert w.has(r, at: 1, for: 0) && w.text(r, at: 1) == $"r{r}c0"
+        assert !w.has(r, at: 0, for: 1)
+    }
+    let damage = GridPaint.entered(w, for: GridBand.body, through: geo, at: Rect { x: 0, y: 0, w: 112, h: 144 })
+    assert damage.length == 4
+    for r in damage {
+        assert r.h == 64 && r.w == 48
+    }
+    var sel = GridSelection {}
+    let shape = GridShape { mode: GridMode.icons, rows: 4, cols: 2, iconsPerRow: 2 }
+    let _ = GridSelect.click(ref sel, at: GridCell { row: 1, col: 0 }, for: shape)
+    let look = GridLook {}
+    let box = Rect { x: 0, y: 0, w: 112, h: 144 }
+    let painted = GridPaint.paint(w, for: GridBand.body, through: geo, by: ref sel, as: look, at: box, from: st)
+    assert painted.text.runs.length > 0
+    var selected = false
+    for q in painted.band.rects {
+        if q.fill == look.selection {
+            selected = q.rect.x == 56 && q.rect.y == 0 && q.rect.w == 48 && q.rect.h == 64
+        }
+    }
+    assert selected
+    geo.rtl = true
+    let mirrored = GridPaint.paint(w, for: GridBand.body, through: geo, by: ref sel, as: look, at: box, from: st)
+    selected = false
+    for q in mirrored.band.rects {
+        if q.fill == look.selection {
+            selected = q.rect.x == 8 && q.rect.y == 0 && q.rect.w == 48 && q.rect.h == 64
+        }
+    }
+    assert selected
+}
+
+NodeId icGrid(ref Ui ui) => ui.table.firstChild(ui.root) catch panic("no grid") ?? panic("no grid")
+
+void icSend(ref Ui ui, from PlatformEvent e, to ref Platform p, for ref IconCells cells) uses alloc, console, suspend {
+    let _ = ui.handle(e, to: ref p)
+    control.uiFrame(ref ui, to: ref p, for: ref cells)
+}
+
+test "014 T7 the Ui lays out and reveals model rows, moves by icons per row, activates column 0 and publishes AXCells" {
+    var ui = Ui.makeDefault(by: GlyphSource.synthetic())
+    var cols = List<GridColumn>()
+    for c in 0..2 {
+        cols.append(GridColumn { title: Text.verbatim("c"), width: 80.0 })
+    }
+    let grid = ui.grid(to: ui.root, from: move cols, by: 20.0, as: GridMode.icons)
+    ui.setIconSize(grid, to: 48.0)
+    ui.setIconSpacing(grid, to: 8.0, by: 8.0)
+    ui.setIconLabelHeight(grid, to: 16.0)
+    var cells = IconCells { rows: 100 }
+    var p = UiTest.fake("", at: 400.0, by: 300.0)
+    icSend(ref ui, from: p.nextEvent(), to: ref p, for: ref cells)
+    let rect = ui.rowRect(grid, at: 8) ?? panic("no icon row rect")
+    assert rect.x == 56.0 && rect.y == 72.0 && rect.w == 48.0 && rect.h == 64.0
+    var axCells = 0
+    var found = false
+    for n in p.published {
+        assert n.role != "AXColumn"
+        if n.role == "AXCell" {
+            axCells += 1
+            found = true if n.value == "r8c0"
+        }
+    }
+    assert axCells > 0 && axCells < 100 && found
+    ui.focusCell(grid, at: GridCell { row: 0, col: 0 })
+    icSend(ref ui, from: PlatformEvent { kind: .tick, x: 0.1 }, to: ref p, for: ref cells)
+    icSend(ref ui, from: PlatformEvent { kind: .key, key: "down" }, to: ref p, for: ref cells)
+    assert ui.activeRow(grid) == 7
+    icSend(ref ui, from: PlatformEvent { kind: .key, key: "right" }, to: ref p, for: ref cells)
+    assert ui.activeRow(grid) == 8
+    icSend(ref ui, from: PlatformEvent { kind: .key, key: "return" }, to: ref p, for: ref cells)
+    var activated = false
+    while true {
+        let e = p.nextEvent()
+        break if e.kind == .quit
+        if e.kind == .control && e.key == "activate" {
+            activated = e.x == 8.0 && e.y == 0.0
+        }
+    }
+    assert activated
+}
+
+test "014 T7 an icon rubber band selects intersecting items, not whole visual rows, and cellTextRect uses the label" {
+    var ui = Ui.makeDefault(by: GlyphSource.synthetic())
+    var cols = List<GridColumn>()
+    for c in 0..2 {
+        cols.append(GridColumn { title: Text.verbatim("c"), width: 80.0 })
+    }
+    let grid = ui.grid(to: ui.root, from: move cols, by: 20.0, as: GridMode.icons)
+    ui.setIconSize(grid, to: 48.0)
+    ui.setIconSpacing(grid, to: 8.0, by: 8.0)
+    ui.setIconLabelHeight(grid, to: 16.0)
+    var cells = IconCells { rows: 100 }
+    var p = UiTest.fake("", at: 400.0, by: 300.0)
+    icSend(ref ui, from: p.nextEvent(), to: ref p, for: ref cells)
+    icSend(ref ui, from: PlatformEvent { kind: .mouseDown, x: 50.0, y: 4.0 }, to: ref p, for: ref cells)
+    icSend(ref ui, from: PlatformEvent { kind: .mouseMove, x: 110.0, y: 140.0 }, to: ref p, for: ref cells)
+    icSend(ref ui, from: PlatformEvent { kind: .mouseUp, x: 110.0, y: 140.0 }, to: ref p, for: ref cells)
+    assert ui.rowSelected(grid, at: 1) && ui.rowSelected(grid, at: 8)
+    assert !ui.rowSelected(grid, at: 0) && !ui.rowSelected(grid, at: 7) && !ui.rowSelected(grid, at: 2)
+    let sel = ui.gridSelection(grid)
+    assert sel.anchor.row == 1 && sel.active.row == 8
+    let text = ui.cellTextRect(grid, at: 1, for: 0) ?? panic("no icon label rect")
+    assert text.y == 48.0 && text.h == 16.0 && text.x >= 56.0 && text.x + text.w <= 104.0
+}
+
+test "014 T7 RTL icon rubber bands keep physical drag coordinates out of logical selection" {
+    var ui = Ui.makeDefault(by: GlyphSource.synthetic())
+    ui.setLocale(Locale.of(["ar"], to: "en", as: "ar"))
+    var cols = List<GridColumn>()
+    for c in 0..2 {
+        cols.append(GridColumn { title: Text.verbatim("c"), width: 80.0 })
+    }
+    let grid = ui.grid(to: ui.root, from: move cols, by: 20.0, as: GridMode.icons)
+    ui.setIconSize(grid, to: 48.0)
+    ui.setIconSpacing(grid, to: 8.0, by: 8.0)
+    ui.setIconLabelHeight(grid, to: 16.0)
+    var cells = IconCells { rows: 100 }
+    var p = UiTest.fake("", at: 400.0, by: 300.0)
+    icSend(ref ui, from: p.nextEvent(), to: ref p, for: ref cells)
+    // The LTR test's logical (50,4) → (110,140) band mirrors to these physical points.
+    icSend(ref ui, from: PlatformEvent { kind: .mouseDown, x: 350.0, y: 4.0 }, to: ref p, for: ref cells)
+    icSend(ref ui, from: PlatformEvent { kind: .mouseMove, x: 290.0, y: 140.0 }, to: ref p, for: ref cells)
+    icSend(ref ui, from: PlatformEvent { kind: .mouseUp, x: 290.0, y: 140.0 }, to: ref p, for: ref cells)
+    assert ui.rowSelected(grid, at: 1) && ui.rowSelected(grid, at: 8)
+    assert !ui.rowSelected(grid, at: 0) && !ui.rowSelected(grid, at: 7) && !ui.rowSelected(grid, at: 2)
+}
+
+test "014 T7 RTL icon cursor keys swap inline arrows when arrowsSelect is false" {
+    var ui = Ui.makeDefault(by: GlyphSource.synthetic())
+    ui.setLocale(Locale.of(["ar"], to: "en", as: "ar"))
+    var cols = List<GridColumn>()
+    cols.append(GridColumn { title: Text.verbatim("c"), width: 80.0 })
+    let grid = ui.grid(to: ui.root, from: move cols, by: 20.0, as: GridMode.icons)
+    ui.setIconSize(grid, to: 48.0)
+    ui.setIconSpacing(grid, to: 8.0, by: 8.0)
+    ui.setIconLabelHeight(grid, to: 16.0)
+    var cells = IconCells { rows: 20 }
+    var p = UiTest.fake("", at: 400.0, by: 300.0)
+    icSend(ref ui, from: p.nextEvent(), to: ref p, for: ref cells)
+    ui.setArrowsSelect(grid, to: false)
+    ui.focusCell(grid, at: GridCell { row: 5, col: 0 })
+    icSend(ref ui, from: PlatformEvent { kind: .tick, x: 0.1 }, to: ref p, for: ref cells)
+    icSend(ref ui, from: PlatformEvent { kind: .key, key: "left" }, to: ref p, for: ref cells)
+    assert ui.activeRow(grid) == 6
+}
+
+test "014 T7 icon sweep autoscroll reveals a model row, not an icon row twice" {
+    var ui = Ui.makeDefault(by: GlyphSource.synthetic())
+    var cols = List<GridColumn>()
+    cols.append(GridColumn { title: Text.verbatim("c"), width: 80.0 })
+    let grid = ui.grid(to: ui.root, from: move cols, by: 20.0, as: GridMode.icons)
+    ui.setIconSize(grid, to: 48.0)
+    ui.setIconSpacing(grid, to: 8.0, by: 8.0)
+    ui.setIconLabelHeight(grid, to: 16.0)
+    var cells = IconCells { rows: 100 }
+    var p = UiTest.fake("", at: 400.0, by: 300.0)
+    icSend(ref ui, from: p.nextEvent(), to: ref p, for: ref cells)
+    icSend(ref ui, from: PlatformEvent { kind: .mouseDown, x: 50.0, y: 4.0 }, to: ref p, for: ref cells)
+    icSend(ref ui, from: PlatformEvent { kind: .mouseMove, x: 110.0, y: 301.0 }, to: ref p, for: ref cells)
+    let before = ui.scrollOffset(grid)
+    icSend(ref ui, from: PlatformEvent { kind: .tick, x: 1.0 }, to: ref p, for: ref cells)
+    assert ui.scrollOffset(grid) > before
+    assert ui.rowSelected(grid, at: 36) // visual row 5, column 1; the old code revealed model row 5 instead
+}
diff --git a/testdata/golden/ui/gallery-grids.png b/testdata/golden/ui/gallery-grids.png
new file mode 100644
index 00000000..6b1bf0b3
Binary files /dev/null and b/testdata/golden/ui/gallery-grids.png differ
```
