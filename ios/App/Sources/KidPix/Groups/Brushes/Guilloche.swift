// js/tools/guilloche.js: Geometry. Each press picks a random spirograph-like curve and stamps it every 50 pixels
// along the stroke (with Meta, as dots).
import Foundation

extension KP.Tools.Toolbox {
    final class Guilloche: KPTool {
        var isDown = false
        var minDistance = 50.0
        var previousEv: Ev?
        var randomSettings: (outradius: Double, inradius: Double, r: Double, Q: Double, m: Double, n: Double)?
        var texture: () -> Style = {
            // XXX TODO FIXME add double click menu to select texture - it looks super cool
            KP.Textures.Solid(KP.Current.color)
        }

        func mousedown(_ ev: Ev) {
            randomSettings = (outradius: (41 + 64 * JS.random()) * KP.Current.scaling,
                              inradius: (21 + 42 * JS.random()) * KP.Current.scaling,
                              r: -5 * JS.random(),
                              Q: 7 * JS.random(),
                              m: 5 * JS.random(),
                              n: 10 * JS.random())

            isDown = true
            mousemove(ev)
        }

        func mousemove(_ ev: Ev) {
            if !isDown { return }

            if previousEv == nil || distanceBetween(previousEv!, ev) > minDistance {
                guard let rs = randomSettings else { return }
                KP.Sounds.brushguil()
                let ctx = KP.Display.context
                ctx.beginPath()

                ctx.lineWidth = 0.5
                ctx.strokeStyle = texture()
                ctx.fillStyle = texture()

                let meta = KP.Current.modifiedMeta
                var i = 0.0
                while i < .pi * 4 {
                    // (guil's second m is the one that counts, as in the JavaScript; both are rs.m here.)
                    let coord = guil(rs.outradius, rs.r, rs.m, i, rs.inradius, rs.Q, rs.n)
                    let px = (ev._x + coord.x + 0.5).rounded(.down), py = (ev._y + coord.y + 0.5).rounded(.down)  // Math.round
                    if meta {
                        ctx.fillRect(px, py, 1, 1)
                    } else {
                        ctx.lineTo(px, py)
                    }
                    i += 0.007
                }
                ctx.stroke()
                ctx.closePath()
                previousEv = ev
            }
        }

        func mouseup(_ ev: Ev) {
            if isDown {
                isDown = false
                previousEv = nil
                randomSettings = nil
                KP.Display.saveMain()
            }
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let Guilloche = Toolbox.Guilloche()
}
