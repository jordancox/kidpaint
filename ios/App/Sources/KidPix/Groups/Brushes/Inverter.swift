// js/tools/inverter.js: paints with the picture's own negative: a square of it under the finger at every move.
import Foundation

extension KP.Tools.Toolbox {
    final class Inverter: KPTool {
        var isDown = false
        var size = 25.0
        var hiddenPattern: CanvasPattern?

        func mousedown(_ ev: Ev) {
            isDown = true
            let main = KP.Display.main_context
            hiddenPattern = KP.Display.context.createPattern(
                Filters.gcoInvert(main.getImageData(0, 0, KP.Display.canvas.width, KP.Display.canvas.height)), "no-repeat")
        }

        func mousemove(_ ev: Ev) {
            let currentSize = size * KP.Current.scaling
            if isDown {
                KP.Sounds.brushinvert()
                let ctx = KP.Display.context
                ctx.fillStyle = .pat(hiddenPattern)
                // Math.round
                ctx.fillRect((ev._x + 0.5).rounded(.down) - (currentSize / 2.0), (ev._y + 0.5).rounded(.down) - (currentSize / 2.0),
                             currentSize, currentSize)
            }
        }

        func mouseup(_ ev: Ev) {
            if isDown {
                isDown = false
                hiddenPattern = nil
                KP.Display.saveMain()
            }
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let Inverter = Toolbox.Inverter()
}
