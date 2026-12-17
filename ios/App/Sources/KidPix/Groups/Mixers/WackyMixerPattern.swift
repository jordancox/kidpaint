// js/tools/wacky-mixer-pattern.js: the Pattern Maker. Covers the picture with one of Kid Pix's 8 × 8 patterns, picked
// at random and drawn four times bigger, tiled.
extension KP.Tools.Toolbox {
    final class WackyMixerPattern: KPTool {
        var patternImages = (206...230).map { "img/kidpix-mixer-pattern-\($0).png" }

        func mousedown(_ ev: Ev) {
            KP.Sounds.mixerframe()
            // (The web loads the picture and draws when it arrives; here it is read at once.)
            let image = KPImage.named(patternImages.random())
            let ctx = KP.Display.context
            ctx.imageSmoothingEnabled = false
            ctx.fillStyle = .pat(ctx.createPattern(scaleImageDataCanvasAPIPixelated(image, 4), "repeat"))
            ctx.fillRect(0, 0, Double(KP.Display.canvas.width), Double(KP.Display.canvas.height))
            KP.Display.saveMain()
        }

        func mousemove(_ ev: Ev) {}

        func mouseup(_ ev: Ev) {}
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let WackyMixerPattern = Toolbox.WackyMixerPattern()
}


import Foundation
