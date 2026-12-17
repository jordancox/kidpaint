// js/tools/spriteplacer.js: puts down a picture where the finger is (the stamps, the spray paint), flipped with the
// mirror switches, three times bigger with the big-stamp switch; it shows where it will land before the finger lifts.
extension KP.Tools.Toolbox {
    final class SpritePlacer: KPTool {
        var isDown = false
        var image: ImageSource?
        var prevTool: KPTool?
        /// Kid Pix's tool.size: a width and height, or neither (then the picture's own).
        var size: (width: Double?, height: Double?) = (nil, nil)
        var soundBefore: () -> Void = {}
        var soundDuring: () -> Void = {}

        func mousedown(_ ev: Ev) {
            isDown = true
            mousemove(ev)
            soundBefore()
        }

        func mousemove(_ ev: Ev) {
            let ctx = isDown ? KP.Display.context : KP.Display.previewContext

            // https://stackoverflow.com/a/37388113
            func drawImageff(_ img0: ImageSource, _ x0: Double, _ y0: Double, _ width0: Double?, _ height0: Double?,
                             _ flip: Bool, _ flop: Bool, _ center: Bool) {
                ctx.save()
                ctx.imageSmoothingEnabled = false
                // kidpix supported 3 different sizes of stamps
                let img = scaleImageDataCanvasAPIPixelated(img0, 1 * KP.Current.scaling * (KP.Current.modifiedCtrl ? 3 : 1))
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

            if isDown {
                soundDuring()
            }
            if let image {
                drawImageff(image, ev._x, ev._y, size.width, size.height, KP.Current.modifiedAlt, KP.Current.modifiedMeta, true)
            }
        }

        func mouseup(_ ev: Ev) {
            if isDown {
                isDown = false
                KP.Display.saveMain()
                size = (nil, nil)
            }
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let SpritePlacer = Toolbox.SpritePlacer()
}
