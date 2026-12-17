// js/tools/fuzzer.js: while pressed, every 37 ms copies the square of picture under the finger and puts it back a
// few pixels off, so the picture there goes fuzzy.
import Foundation

extension KP.Tools.Toolbox {
    final class Fuzzer: KPTool {
        var isDown = false
        var size: () -> Double = { 13 * KP.Current.scaling }
        var timeout: Int?
        var currentEv: Ev?

        func mousedown(_ ev: Ev) {
            isDown = true
            currentEv = ev

            let interval = 37.0
            func draw() {
                toolDraw()
                if timeout == nil { return }
                timeout = JS.setTimeout(draw, interval)
            }
            timeout = JS.setTimeout(draw, interval)
        }

        func mousemove(_ ev: Ev) {
            currentEv = ev
            // just preview
            if !isDown {
                toolDraw()
            }
        }

        func mouseup(_ ev: Ev) {
            if isDown {
                isDown = false
                KP.Display.saveMain()
                if let t = timeout {
                    JS.clearTimeout(t)
                    timeout = nil
                }
            }
        }

        // kidpix implements this as a circle tool not rect
        func toolDraw() {
            guard let ev = currentEv else { return }
            let s = size()
            // (getImageData and putImageData take whole numbers: the web drops the fraction, as Int() does.)
            let target = KP.Display.main_context.getImageData(Int(ev._x - s), Int(ev._y - s), Int(2 * s), Int(2 * s))
            let ctx = isDown ? KP.Display.context : KP.Display.previewContext
            let jitterx = getRandomFloat(-7, 7)
            let jittery = getRandomFloat(-7, 7)

            // XXX TODO FIXME this ought to delete the underlying main_context too... it's duping and w/ alpha looks wrong
            if isDown { KP.Sounds.brushfuzzer() }
            ctx.putImageData(target, Int((ev._x - s) + jitterx), Int((ev._y - s) + jittery))
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let Fuzzer = Toolbox.Fuzzer()
}
