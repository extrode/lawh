# Image

A picture from pixels you supply.

<img src="../../assets/controls/pictures.png" width="140" alt="An icon, an image and a canvas">

The checkerboard above is an image.

```swift
let id = ui.addImage(at: 16, by: 16, from: move pixels)   // RGBA bytes, rows top to bottom
let picture = ui.image(to: row, id: id, name: Msg.imageName())
```

`pixels` is a `List<u8>` of red, green, blue and alpha, four bytes a pixel, with alpha premultiplied. `addImage` returns an id; a new picture gets a new id.

The image fills its node's box by `fit`: `.contain` (the default) shows all of it, `.cover` fills the box and crops, `.fill` stretches. The stylesheet sets the size.

**Accessibility:** with a `name` the image is in the accessibility tree; without one it is left out.

Change it with `ui.setImage(picture, to: otherId)` and `ui.setImageFit(picture, to: .cover)`.
