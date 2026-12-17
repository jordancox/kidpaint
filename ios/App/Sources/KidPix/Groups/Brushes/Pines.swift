// js/tools/pines.js: Pine Needles. Every few pixels, a straight needle from the finger back to somewhere random near
// where it just was.
import Foundation

extension KP.Tools.Toolbox {
    final class Pines: KPTool {
        var isDown = false
        var previousEv: Ev?
        var texture: () -> Style = { KP.Textures.Solid(KP.Current.color) }
        var spacing = 3.0
        var strokeSize = 1.0
        var boundingBox = 25.0

        func jitter() -> Double {
            getRandomFloat(-boundingBox, boundingBox)
        }

        func mousedown(_ ev: Ev) {
            isDown = true
            previousEv = ev
        }

        func mousemove(_ ev: Ev) {
            if isDown, let prev = previousEv {
                if distanceBetween(prev, ev) > spacing {
                    KP.Sounds.brushpines()
                    let jitterx = jitter()
                    let jittery = jitter()
                    let ctx = KP.Display.context
                    // (The same needle seven times over, as in Kid Pix: the jitter is picked once, outside the loop.)
                    for _ in 0..<7 {
                        ctx.beginPath()
                        ctx.moveTo(ev._x, ev._y)
                        ctx.lineTo(prev._x + jitterx, prev._y + jittery)
                        ctx.strokeStyle = texture()
                        ctx.lineWidth = strokeSize
                        ctx.stroke()
                        ctx.closePath()
                    }
                    previousEv = ev
                }
            }
        }

        func mouseup(_ ev: Ev) {
            if isDown {
                mousemove(ev)
                isDown = false
                previousEv = nil
                KP.Display.saveMain()
            }
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let Pines = Toolbox.Pines()
}
