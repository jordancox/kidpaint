// js/tools/eraser-hidden-pictures.js: rubbing uncovers a big black-and-white picture (a bear, a fox, an octopus…),
// chosen at random each time the choice is picked, as if it had been hiding under the drawing.
import Foundation

extension KP.Tools.Toolbox {
    final class EraserHiddenPicture: KPTool {
        var hiddenPictures = ["img/kp-h-bear.png", "img/kp-h-bison.png", "img/kp-h-corn.png", "img/kp-h-eye.png", "img/kp-h-fox.png",
                              "img/kp-h-horse.png", "img/kp-h-hummingbird.png", "img/kp-h-ladybug.png", "img/kp-h-lion.png",
                              "img/kp-h-magnet.png", "img/kp-h-moth.png", "img/kp-h-octopus.png"]
        var isDown = false
        var size = 32.0
        var hiddenPattern: CanvasPattern?

        func reset() {
            // (Kid Pix waits for the picture's onload; the app's pictures load at once, so the pattern is ready now.)
            let image = KPImage.named(hiddenPictures.random())
            hiddenPattern = makePatternFromImage(image)
        }

        func mousedown(_ ev: Ev) {
            isDown = true
        }

        func mousemove(_ ev: Ev) {
            let currentSize = size * KP.Current.scaling
            let x = (ev._x + 0.5).rounded(.down) - (currentSize / 2.0)   // Math.round
            let y = (ev._y + 0.5).rounded(.down) - (currentSize / 2.0)
            if isDown {
                let ctx = KP.Display.context
                // fillStyle = null is ignored on the web: the last style stays.
                if let p = hiddenPattern { ctx.fillStyle = .pattern(p) }
                ctx.fillRect(x, y, currentSize, currentSize)
            } else {
                let ctx = KP.Display.previewContext
                ctx.fillStyle = "white"
                ctx.strokeStyle = "black"
                ctx.strokeRect(x, y, currentSize, currentSize)
                ctx.fillRect(x, y, currentSize, currentSize)
            }
        }

        func mouseup(_ ev: Ev) {
            if isDown {
                isDown = false
                KP.Display.saveMain()
            }
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let EraserHiddenPicture = Toolbox.EraserHiddenPicture()
}
