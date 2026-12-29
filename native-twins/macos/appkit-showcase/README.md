# AppKit Showcase

From the repository root:

```sh
bash native-twins/macos/build.sh
tmp/parity/appkit-showcase
tmp/parity/appkit-showcase --locale ar
tmp/parity/appkit-showcase --snapshot /tmp/lawh-appkit-showcase-snapshots
```

The sidebar groups the ten pages in the showcase design. Search across pages by
name, AppKit class, or purpose; combine terms such as `button lawh:partial` or
`new:26 lawh:no`. The toolbar changes appearance, detail direction, size,
interactivity, and filter; Simulate Inactive temporarily moves focus to a utility
panel. Use **⌘⇧F** to focus the first demo. Accent color and increased contrast
come from the system, not the toolbar.

The Lawh column compares functionality against `src/kit/ui/control/`, not visual
similarity. For example, the checkbox is binary, the grid does not have AppKit's
swipe row actions (`swipe.byn` recognizes page gestures), and Lawh overlays supply
anchored and modal behavior but not native popovers and document sheets.

Snapshots validate the live shell's layout and metadata search in an unordered
window, then write one full-height PNG per page to `light/` and `dark/` using
AppKit's view display cache. They do not use screen capture or input events.
Transient windows, menus, and panels stay closed. Glass demos that would
otherwise be blank use static previews; desktop blending uses within-window
material. Built-in tabs are captured directly. Compositor effects and
active-window colors require the running app.

The design's `.roundedDisclosure` is exposed by current AppKit as
`.pushDisclosure`; `.prominent` is a toolbar **item** style. The catalog uses
the ten specified inventory pages, not the twelve categories mentioned in the
shell sketch. PhotosPicker, TipView, Map, rule/predicate editors, Touch Bar, and
the PDF/web/media/Quick Look views are out of scope, as are inline Lawh renders
and a scripted interaction flag.
