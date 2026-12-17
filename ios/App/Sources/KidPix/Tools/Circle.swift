// js/tools/circle.js
extension KP.Tools.Toolbox {
    final class Circle: KPTool {
        var isDown = false
        var size = 1.0
        var stomp = true
        var startEv: Ev?
        var texture: (Ev?, Ev?) -> Style = { _, _ in KP.Textures.None() }
        var stroke: () -> Style = { KP.Textures.Solid(KP.Current.color) }

        func mousedown(_ ev: Ev) {
            isDown = true
            startEv = ev
        }

        func mousemove(_ ev: Ev) {
            if isDown, let startEv {
                if stomp {
                    KP.Display.clearTmp()
                }
                KP.Sounds.circle()
                let ctx = KP.Display.context
                ctx.beginPath()
                ctx.fillStyle = texture(startEv, ev)
                ctx.strokeStyle = stroke()
                ctx.lineWidth = 1.5
                let start = Ev(type: "", _x: startEv._x, _y: startEv._y)
                if KP.Current.modifiedMeta {
                    ctx.arc(startEv._x, startEv._y, distanceBetween(ev, start), 0, 2 * .pi)
                } else if KP.Current.modified {
                    let sizex = abs(ev._x - startEv._x)
                    let sizey = abs(ev._y - startEv._y)
                    ctx.ellipse((ev._x + startEv._x) / 2.0, (ev._y + startEv._y) / 2.0, sizex, sizey, 0, 0, 2 * .pi)
                } else {
                    ctx.arc((ev._x + startEv._x) / 2.0, (ev._y + startEv._y) / 2.0, 0.5 * distanceBetween(ev, start), 0, 2 * .pi)
                }
                ctx.fill()
                if !KP.Current.modifiedCtrl {
                    ctx.stroke()
                }
                ctx.closePath()
            }
        }

        func mouseup(_ ev: Ev) {
            if isDown {
                mousemove(ev)
                isDown = false
                startEv = nil
                KP.Display.saveMain()
            }
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let Circle = Toolbox.Circle()
}
