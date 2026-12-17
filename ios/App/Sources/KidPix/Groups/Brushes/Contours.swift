// js/tools/contours.js: Northern Lights. Every move draws a line straight up or down from the height the stroke began
// at (across, with Alt); with Shift each line is a random bright colour.
import Foundation

extension KP.Tools.Toolbox {
    final class Contours: KPTool {
        var isDown = false
        var size = 2.0
        var x = 0.0
        var y = 0.0
        var stroke: () -> Style = {
            KP.Textures.Solid(KP.Current.modified ? KP.Colors.randomColor() : KP.Current.color)
        }

        func mousedown(_ ev: Ev) {
            isDown = true
            x = ev._x
            y = ev._y
        }

        func mousemove(_ ev: Ev) {
            if isDown {
                KP.Sounds.brushnorthern()
                let ctx = KP.Display.context
                ctx.beginPath()
                ctx.strokeStyle = stroke()
                ctx.lineWidth = size
                if KP.Current.modifiedAlt { ctx.moveTo(x, ev._y) } else { ctx.moveTo(ev._x, y) }
                ctx.lineTo(ev._x, ev._y)
                ctx.stroke()
                ctx.closePath()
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
    nonisolated(unsafe) static let Contours = Toolbox.Contours()
}
