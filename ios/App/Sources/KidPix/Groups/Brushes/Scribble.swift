// js/tools/scribble.js: Zig Zag. A line that jumps a random bit off the stroke at every move (further with Meta).
// One path for the whole stroke, stroked again at every move, as in Kid Pix.
import Foundation

extension KP.Tools.Toolbox {
    final class Scribble: KPTool {
        var isDown = false
        var previousEv: Ev?
        var texture: () -> Style = { KP.Textures.Solid(KP.Current.color) }
        var spacing = 5.0
        var size = 1.0

        func jitter() -> Double {
            let baseJitter = KP.Current.modifiedMeta ? 25.0 : 10.0
            return baseJitter + (JS.random() * baseJitter)
        }

        func mousedown(_ ev: Ev) {
            KP.Sounds.brushzigzag()
            isDown = true
            KP.Display.context.beginPath()
            KP.Display.context.moveTo(ev._x, ev._y)
            previousEv = ev
        }

        func mousemove(_ ev: Ev) {
            if isDown {
                if previousEv == nil || distanceBetween(previousEv!, ev) > spacing {
                    KP.Sounds.brushzigzag()
                    let jitterx = jitter()
                    let jittery = jitter()
                    let ctx = KP.Display.context
                    ctx.lineTo(ev._x + (JS.random() * jitterx - jitterx / 2), ev._y + (JS.random() * jittery - jittery / 2))
                    ctx.strokeStyle = texture()
                    ctx.lineWidth = size
                    ctx.stroke()
                    previousEv = ev
                }
            }
        }

        func mouseup(_ ev: Ev) {
            if isDown {
                mousemove(ev)
                isDown = false
                previousEv = nil
                KP.Display.context.closePath()
                KP.Display.saveMain()
            }
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let Scribble = Toolbox.Scribble()
}
