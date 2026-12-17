// js/tools/animbrush.js: like the plain brush, but keeps stamping on a timer while the finger rests (raindrops).
import Foundation

extension KP.Tools.Toolbox {
    final class AnimBrush: KPTool {
        var isDown = false
        var previousEv: Ev?
        var currentEv: Ev?
        /// nil until the finger has moved twice; then the distance between the last two places (or the largest
        /// number, the first time), as Kid Pix passes it.
        var distanceFromPrev: Double?
        /// (step, distanceFromPrev) → what to stamp.
        var texture: (Double, Double?) -> BrushFill? = { _, _ in nil }
        var preprocess: () -> Void = {}
        var postprocess: () -> Void = {}
        var step = 0.0
        var animInterval = 30.0
        var timeout: Int?

        func reset() {
            isDown = false
            currentEv = nil
            previousEv = nil
            distanceFromPrev = nil
            texture = { _, _ in nil }
            preprocess = {}
            postprocess = {}
            step = 0
            animInterval = 30
            if let t = timeout {
                JS.clearTimeout(t)
                timeout = nil
            }
        }

        func mousedown(_ ev: Ev) {
            isDown = true
            preprocess()
            currentEv = ev
            let interval = animInterval
            func draw() {
                toolDraw()
                if timeout == nil { return }
                timeout = JS.setTimeout(draw, interval)
            }
            timeout = JS.setTimeout(draw, interval)
            toolDraw()
        }

        func mousemove(_ ev: Ev) {
            if isDown {
                distanceFromPrev = previousEv.map { distanceBetween($0, ev) } ?? Double.greatestFiniteMagnitude
                previousEv = currentEv
                currentEv = ev
                toolDraw()
            }
        }

        func mouseup(_ ev: Ev) {
            if isDown {
                postprocess()
                isDown = false
                if let t = timeout {
                    JS.clearTimeout(t)
                    timeout = nil
                }
                currentEv = nil
                previousEv = nil
                distanceFromPrev = nil
                step = 0
                KP.Display.saveMain()
            }
        }

        func toolDraw() {
            if isDown, let ev = currentEv {
                guard let brushFill = texture(step, distanceFromPrev) else { step += 1; return }
                var lx = ev._x
                var ly = ev._y
                if brushFill.offset != 0 {
                    lx = lx - brushFill.offset
                    ly = ly - brushFill.offset
                } else if let abspos = brushFill.abspos {
                    lx = abspos.x
                    ly = abspos.y
                }
                KP.Display.context.drawImage(brushFill.brush, lx, ly)
                step += 1
            }
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let AnimBrush = Toolbox.AnimBrush()
}
