// js/tools/plainbrush.js: stamps the current brush's picture every few pixels along the stroke (most Wacky Brushes).
// (js/tools/lanczosbrush.js also defines a PlainBrush, but plainbrush.js loads after it and wins, so that one is out.)
import Foundation
extension KP.Tools.Toolbox {
    final class PlainBrush: KPTool {
        var isDown = false
        var previousEv: Ev?
        /// (step, pstep) → what to stamp. step counts within a stroke; pstep goes on until reset() (connect the dots).
        var texture: (Double, Double) -> BrushFill? = { _, _ in nil }
        var preprocess: () -> Void = {}
        var postprocess: () -> Void = {}
        var soundduring: () -> Void = {}
        var spacing = 5.0
        var step = 0.0  // local tool step which resets on mouse up
        var pstep = 0.0 // local persistent step which resets when invoker chooses; used in connect the dots
        var alwaysGapFill = false

        func reset() {
            isDown = false
            previousEv = nil
            texture = { _, _ in nil }
            preprocess = {}
            postprocess = {}
            soundduring = {}
            step = 0
            pstep = 0
            alwaysGapFill = false
        }

        func mousedown(_ ev: Ev) {
            isDown = true
            mousemove(ev)
            previousEv = ev
            preprocess()
        }

        func mousemove(_ ev: Ev) {
            if isDown {
                if previousEv == nil || distanceBetween(previousEv!, ev) > spacing {
                    let ctx = KP.Display.context
                    if KP.Current.modifiedTilde {
                        // alpha decay
                        ctx.globalAlpha *= 0.95
                        KP.Display.previewContext.globalAlpha *= 0.95
                    }
                    // gap fill
                    if KP.Current.modifiedAlt || alwaysGapFill, let prev = previousEv {
                        let dist = distanceBetween(prev, ev)
                        let angle = angleBetweenRad(prev, ev)
                        var i = 0.0
                        while i < dist {
                            let x = prev._x + sin(angle) * i
                            let y = prev._y + cos(angle) * i
                            if let brushFill = texture(step, pstep) {
                                ctx.drawImage(brushFill.brush, (x - brushFill.offset).rounded(), (y - brushFill.offset).rounded())
                            }
                            step += 1
                            pstep += 1
                            if KP.Current.modifiedTilde {
                                // alpha decay
                                ctx.globalAlpha *= 0.99
                                KP.Display.previewContext.globalAlpha *= 0.99
                            }
                            i += 5
                        }
                    }
                    let brushFill = texture(step, pstep)
                    soundduring()
                    if let brushFill {
                        ctx.drawImage(brushFill.brush, (ev._x - brushFill.offset).rounded(), (ev._y - brushFill.offset).rounded())
                    }
                    previousEv = ev
                    step += 1
                    pstep += 1
                }
            }
        }

        func mouseup(_ ev: Ev) {
            if isDown {
                mousemove(ev)
                isDown = false
                previousEv = nil
                step = 0 // only reset local step, not pstep. caller invokes reset() if need be
                postprocess()
                KP.Display.saveMain()
                KP.Display.context.globalAlpha = KP.Current.globalAlpha
                KP.Display.previewContext.globalAlpha = KP.Current.globalAlpha
            }
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let PlainBrush = Toolbox.PlainBrush()
}
