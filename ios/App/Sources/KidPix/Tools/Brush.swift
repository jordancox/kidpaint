// js/tools/brush.js: lays a builder's picture (road, railway, footprints, arrows) every 25 pixels, turned to follow
// the stroke. A tap alone leaves one; the first move takes that one away and starts the row.
extension KP.Tools.Toolbox {
    final class Brush: KPTool {
        var isDown = false
        var didMove = false
        var previousEv: Ev?
        var minDistance = 0.0
        /// angle → the picture to lay down.
        var texture: (Double) -> Canvas2D? = { _ in nil }
        var soundduring: (() -> Void)?

        func mousedown(_ ev: Ev) {
            isDown = true
            didMove = true // put first click
            mousemove(ev)
            didMove = false // clear first click if need be
            previousEv = ev
        }

        func reset() {
            soundduring = nil
            texture = { _ in nil }
        }

        func mousemove(_ ev: Ev) {
            if isDown {
                if !didMove {
                    // just kidding! we're moving, so clear the first builder mark and ...
                    KP.Display.clearTmp()
                    didMove = true
                    previousEv = ev
                    // ... start drawing the new builder as soon as possible.
                    minDistance = 0
                } else if previousEv == nil || distanceBetween(previousEv!, ev) > minDistance {
                    let angle = previousEv == nil ? 0 : angleBetween(previousEv!, ev) + 0.5 * .pi
                    let brushFill = texture(angle)
                    soundduring?()
                    if let brushFill { KP.Display.context.drawImage(brushFill, ev._x.rounded(), ev._y.rounded()) }
                    previousEv = ev
                    // next builder should be spaced out
                    minDistance = 25 * KP.Current.scaling
                }
            }
        }

        func mouseup(_ ev: Ev) {
            if isDown {
                isDown = false
                previousEv = nil
                minDistance = 0
                KP.Display.saveMain()
            }
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let Brush = Toolbox.Brush()
}
