// js/tools/line.js
extension KP.Tools.Toolbox {
    final class Line: KPTool {
        var isDown = false
        var size = 7.0
        var stomp = true
        var x = 0.0, y = 0.0
        var texture: () -> Style = { KP.Textures.Solid(KP.Current.color) }

        func mousedown(_ ev: Ev) {
            isDown = true
            x = ev._x
            y = ev._y
            KP.Sounds.lineStart()
        }

        func mousemove(_ ev: Ev) {
            if isDown {
                if stomp {
                    KP.Display.clearTmp()
                }
                KP.Sounds.lineDuring()
                let ctx = KP.Display.context
                ctx.beginPath()
                ctx.moveTo(x.rounded(), y.rounded())
                if KP.Current.modified {
                    let deltax = abs(ev._x - x)
                    let deltay = abs(ev._y - y)
                    if deltax < deltay {
                        ctx.lineTo(x, ev._y)
                    } else {
                        ctx.lineTo(ev._x, y)
                    }
                } else {
                    ctx.lineTo(ev._x, ev._y)
                }
                ctx.strokeStyle = texture()
                ctx.lineWidth = size
                ctx.stroke()
                ctx.closePath()
            }
        }

        func mouseup(_ ev: Ev) {
            if isDown {
                mousemove(ev)
                isDown = false
                KP.Display.saveMain()
                KP.Sounds.lineEnd()
            }
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let Line = Toolbox.Line()
}
