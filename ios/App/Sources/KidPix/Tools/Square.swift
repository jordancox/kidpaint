// js/tools/square.js
extension KP.Tools.Toolbox {
    final class Square: KPTool {
        var isDown = false
        var size = 1.0
        var startEv: Ev?
        /// Called with where the box started and where the finger is (the rainbow uses them).
        var texture: (Ev?, Ev?) -> Style = { _, _ in KP.Textures.None() }
        var stroke: () -> Style = { KP.Textures.Solid(KP.Current.color) }

        func mousedown(_ ev: Ev) {
            isDown = true
            startEv = ev
        }

        func mousemove(_ ev: Ev) {
            if let startEv {
                let ctx = isDown ? KP.Display.previewContext : KP.Display.context
                var sizex = ev._x - startEv._x
                var sizey = ev._y - startEv._y
                if KP.Current.modified { // kidpix feature to keep side's lengths the same
                    let signx = jsSign(sizex)
                    let signy = jsSign(sizey)
                    sizex = max(abs(sizex), abs(sizey))
                    sizey = sizex
                    sizex *= signx
                    sizey *= signy
                }
                if !KP.Current.modifiedCtrl {
                    ctx.strokeStyle = stroke()
                    ctx.lineWidth = 1.5
                    ctx.strokeRect(startEv._x, startEv._y, sizex, sizey)
                }
                ctx.fillStyle = texture(startEv, ev)
                ctx.fillRect(startEv._x, startEv._y, sizex, sizey)
                KP.Sounds.box()
            }
        }

        func mouseup(_ ev: Ev) {
            if isDown {
                isDown = false
                mousemove(ev)
                KP.Display.saveMain()
                startEv = nil
            }
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let Square = Toolbox.Square()
}

/// Math.sign: -1, 0 or 1.
func jsSign(_ v: Double) -> Double { v > 0 ? 1 : v < 0 ? -1 : 0 }
