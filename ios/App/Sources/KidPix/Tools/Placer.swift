// js/tools/placer.js: puts down a big picture (the stickers; the Electric Mixer's picture-in-picture) centred on the
// finger, flipped with the mirror switches, bigger or smaller with the size slider. Dragging leaves a trail of copies,
// and when the finger lifts the tool hands back to prevTool, as in Kid Pix.
extension KP.Tools.Toolbox {
    final class Placer: KPTool {
        var isDown = false
        /// {} in the JavaScript until a sticker is picked.
        var image: ImageSource?
        /// {} in the JavaScript: the stickers never set it, so after one sticker is put down the canvas does nothing
        /// until another tool or sticker is picked. Kept, as Kid Pix does it.
        var prevTool: KPTool = PlacerNoTool()
        /// Kid Pix's tool.size: a width and height, or neither (then the picture's own).
        var size: (width: Double?, height: Double?) = (nil, nil)

        func mousedown(_ ev: Ev) {
            isDown = true
            mousemove(ev)
        }

        func mousemove(_ ev: Ev) {
            let ctx = isDown ? KP.Display.context : KP.Display.previewContext

            // https://stackoverflow.com/a/37388113
            func drawImageff(_ img: ImageSource, _ x0: Double, _ y0: Double, _ width0: Double?, _ height0: Double?,
                             _ flip: Bool, _ flop: Bool, _ center: Bool) {
                ctx.save()
                let width = width0 ?? Double(img.width)
                let height = height0 ?? Double(img.height)
                var x = x0, y = y0
                // Set rotation point to center of image, instead of top/left
                if center {
                    x -= width / 2
                    y -= height / 2
                }
                // Set the origin to the center of the image
                ctx.translate(x + width / 2, y + height / 2)
                // Flip/flop the canvas
                ctx.scale(flip ? -1 : 1, flop ? -1 : 1)
                // Draw the image
                ctx.drawImage(img, -width / 2, -height / 2)
                ctx.restore()
            }

            // (Drawing {} throws on the web, so with no picture nothing is drawn.)
            guard let image else { return }
            if KP.Current.modifiedRange != 0 {
                let scale = 1 + KP.Current.modifiedRange / 100.0
                let scaledImg = scaleImageDataCanvasAPI(image, scale)
                drawImageff(scaledImg, ev._x, ev._y, size.width.map { $0 * scale }, size.height.map { $0 * scale },
                            KP.Current.modifiedAlt, KP.Current.modifiedMeta, true)
            } else {
                drawImageff(image, ev._x, ev._y, size.width, size.height, KP.Current.modifiedAlt, KP.Current.modifiedMeta, true)
            }
        }

        func mouseup(_ ev: Ev) {
            if isDown {
                isDown = false
                image = nil
                KP.Display.saveMain()
                KP.Current.tool = prevTool
                reset_ranges()
                prevTool = PlacerNoTool()
                size = (nil, nil)
            }
        }
    }
}

/// The JavaScript's empty object {} standing in for a tool: it has no mousedown, mousemove or mouseup, so touches do
/// nothing.
final class PlacerNoTool: KPTool {}

extension KP.Tools {
    nonisolated(unsafe) static let Placer = Toolbox.Placer()
}
