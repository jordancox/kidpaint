// js/tools/pixelpencil.js
extension KP.Tools.Toolbox {
    final class Pencil: KPTool {
        var isDown = false
        var lastX = 0.0
        var lastY = 0.0
        var size = 7.0
        var texture: (String) -> Style = { color in KP.Textures.Solid(color) }

        func mousedown(_ ev: Ev) {
            isDown = true
            lastX = ev._x
            lastY = ev._y
        }

        func mousemove(_ ev: Ev) {
            if isDown {
                KP.Sounds.pencil()
                let ctx = KP.Display.context
                ctx.beginPath()
                ctx.strokeStyle = texture(KP.Current.color)
                ctx.lineWidth = size * KP.Current.scaling
                ctx.lineCap = "round"
                ctx.lineJoin = "round"
                ctx.moveTo(lastX, lastY)
                ctx.lineTo(ev._x, ev._y)
                ctx.stroke()
                lastX = ev._x
                lastY = ev._y
            }
        }

        func mouseup(_ ev: Ev) {
            if isDown {
                mousemove(ev)
                KP.Display.context.closePath()
                isDown = false
                KP.Display.saveMain()
            }
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let Pencil = Toolbox.Pencil()
}
