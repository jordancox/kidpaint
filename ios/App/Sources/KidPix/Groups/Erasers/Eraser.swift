// js/tools/eraser.js: paints pink on the scratch layer while the finger is down, then cuts that shape out of the
// picture (destination-out) when it lifts.
extension KP.Tools.Toolbox {
    final class Eraser: KPTool {
        var isDown = false
        var size = 10.0
        var isSquareEraser = true
        var texture: () -> Style = { KP.Textures.Solid("rgb(240, 180, 180)") }

        func mousedown(_ ev: Ev) {
            isDown = true
            mousemove(ev)
        }

        func mousemove(_ ev: Ev) {
            let currentSize = size * KP.Current.scaling
            let ctx = isDown ? KP.Display.context : KP.Display.previewContext
            ctx.fillStyle = texture()
            if isSquareEraser {
                // Math.round: halves round up
                ctx.fillRect((ev._x + 0.5).rounded(.down) - (currentSize / 2.0), (ev._y + 0.5).rounded(.down) - (currentSize / 2.0),
                             currentSize, currentSize)
            } else {
                ctx.beginPath()
                ctx.arc(ev._x, ev._y, currentSize, 0, 2 * .pi)
                ctx.fill()
            }
        }

        func mouseup(_ ev: Ev) {
            if isDown {
                mousemove(ev)
                isDown = false
                KP.Display.saveMainGco("destination-out")
            }
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let Eraser = Toolbox.Eraser()
}
