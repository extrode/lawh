# Canvas

A box you draw yourself, for a chart, a meter or a custom control. The orange rectangle is a canvas.

<img src="../../assets/controls/pictures.png" width="140" alt="An icon, an image and a canvas">

```swift
let canvas = ui.canvas(to: row, name: Msg.canvasName())
ui.setSize(canvas, to: 64.0, by: 32.0)

var rects = List<RectPrim>()
rects.append(RectPrim { rect: Rect { x: 0, y: 0, w: 64, h: 32 }, fill: Rgba { r: 245, g: 158, b: 11, a: 255 },
                        radius: 0, borderWidth: 1, border: Rgba { r: 146, g: 64, b: 14, a: 255 } })
ui.setPaint(canvas, to: CanvasPaint { rects: move rects })
```

A `CanvasPaint` holds rectangles, images, paths and glyph runs. Set new paint when your picture changes; an unchanged canvas costs nothing to draw.

**Input:** raw input inside the canvas arrives as `control` events from it: `key` and `text` while it has focus; `down`, `up`, `move`, `drag` and `scroll` under the pointer, with `e.x`, `e.y` from its top-left corner. A key you do not use goes back to Lawh through `ui.passOn(e, to: ref p)`.

**Accessibility and focus:** Lawh cannot know what you drew. Say it with `ui.setAccess(canvas, to: AxCaps { … })`, and put it in the tab order with `ui.setFocusable(canvas, to: true)`. See [Accessibility](../02-guides/04-accessibility.md).
