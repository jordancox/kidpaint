// js/tools/kaleidoscope.js: draws the stroke four times, mirrored about the point where it began (about the
// diagonals, with Alt). One path for the whole stroke, stroked again at every move, as in Kid Pix.
import Foundation

extension KP.Tools.Toolbox {
    final class Kaleidoscope: KPTool {
        // bug: undo does one quadrant
        var isDown = false
        var size = 2.0
        var origin: Ev?
        var previousEv = (x: 0.0, y: 0.0)
        var texture: () -> Style = { KP.Textures.Solid(KP.Current.color) }

        func mousedown(_ ev: Ev) {
            isDown = true
            previousEv = (x: 0, y: 0)
            origin = ev
            let ctx = KP.Display.context
            ctx.strokeStyle = texture()
            ctx.lineWidth = size
            ctx.beginPath()
            ctx.save()
            ctx.lineCap = "round"
            ctx.lineJoin = "round"
            ctx.translate(ev._x + 0.1, ev._y + 0.1)
            ctx.moveTo(0, 0)
        }

        func mousemove(_ ev: Ev) {
            if isDown, let origin {
                KP.Sounds.brushkaliediscope()
                let x = origin._x - ev._x
                let y = origin._y - ev._y
                let p = previousEv
                let ctx = KP.Display.context

                if KP.Current.modifiedAlt {
                    ctx.moveTo(p.x, p.y)
                    ctx.lineTo(x, y)

                    ctx.moveTo(p.y, p.x)
                    ctx.lineTo(y, x)

                    ctx.moveTo(-p.x, -p.y)
                    ctx.lineTo(-x, -y)

                    ctx.moveTo(-p.y, -p.x)
                    ctx.lineTo(-y, -x)
                } else {
                    ctx.moveTo(p.x, p.y)
                    ctx.lineTo(x, y)

                    ctx.moveTo(-p.x, p.y)
                    ctx.lineTo(-x, y)

                    ctx.moveTo(p.x, -p.y)
                    ctx.lineTo(x, -y)

                    ctx.moveTo(-p.x, -p.y)
                    ctx.lineTo(-x, -y)
                }

                ctx.stroke()
                previousEv = (x: x, y: y)
            }
        }

        func mouseup(_ ev: Ev) {
            if isDown {
                KP.Display.context.restore()
                KP.Display.context.closePath()
                previousEv = (x: 0, y: 0)
                isDown = false
                KP.Display.saveMain()
            }
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let Kaleidoscope = Toolbox.Kaleidoscope()
}
