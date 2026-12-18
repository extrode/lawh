# Icon

A small vector shape, filled with the text color, so it follows dark mode and the control's state.

<img src="../../assets/controls/pictures.png" width="140" alt="An icon, an image and a canvas">

The first square above is an icon.

```swift
var c = List<IconCommand>()
c.append(IconCommand { verb: .moveTo, x: 2.0, y: 2.0 })
c.append(IconCommand { verb: .lineTo, x: 14.0, y: 2.0 })
c.append(IconCommand { verb: .lineTo, x: 14.0, y: 14.0 })
c.append(IconCommand { verb: .lineTo, x: 2.0, y: 14.0 })
c.append(IconCommand { verb: .close })
let square = IconPath { width: 16.0, height: 16.0, commands: move c }

let icon = ui.icon(to: row, path: move square, name: Msg.iconName())
```

The path is drawn in its view box (`width` by `height`), scaled to the node's box with its shape kept. The stylesheet sets the size.

**Accessibility:** with a `name`, the icon is an image VoiceOver reads. Without one, or with `decorative: true`, it is left out.

**Right to left:** set `mirrors: true` on an icon that points along the reading direction, such as a back arrow, and it flips in Arabic.

Change it with `ui.setIconPath(icon, to: path)`.
