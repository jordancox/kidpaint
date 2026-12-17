// js/tools/looper.js: The Looper. The pen circles round the finger as it moves, drawing loops along the stroke.
import Foundation

extension KP.Tools.Toolbox {
    final class Looper: KPTool {
        var isDown = false
        var size = 5.0
        var radius = 32.0
        /// How far round the loop the pen is; carries on from one stroke to the next, as in Kid Pix.
        var lstep = 0.0
        var lincr = 0.15
        var previousCoord: (x: Double, y: Double)?
        var stroke: () -> Style = {
            KP.Textures.Solid(KP.Current.modifiedMeta ? KP.Colors.randomColor() : KP.Current.color)
        }

        func mousedown(_ ev: Ev) {
            isDown = true
            previousCoord = (x: ev._x + radius * sin(-lstep), y: ev._y + radius * cos(lstep))
        }

        func mousemove(_ ev: Ev) {
            if isDown, let prev = previousCoord {
                let x = ev._x + radius * sin(-lstep)
                let y = ev._y + radius * cos(lstep)

                let ctx = KP.Display.context
                ctx.beginPath()
                ctx.strokeStyle = stroke()
                ctx.lineWidth = size
                ctx.lineCap = "round"
                ctx.lineJoin = "round"
                ctx.moveTo(prev.x, prev.y)
                ctx.lineTo(x, y)
                ctx.stroke()
                ctx.closePath()

                lstep += lincr

                previousCoord = (x: x, y: y)
            }
        }

        func mouseup(_ ev: Ev) {
            if isDown {
                mousemove(ev)
                isDown = false
                KP.Display.saveMain()
            }
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let Looper = Toolbox.Looper()
}
