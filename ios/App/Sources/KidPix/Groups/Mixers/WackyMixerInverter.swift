// js/tools/wacky-mixer-inverter.js: Invert. The picture is inverted at once underneath, while a copy of how it was
// slides apart, left half left and right half right, over 70 frames of 20 ms (as long as its rolling sound).
extension KP.Tools.Toolbox {
    final class ElectricMixerInvert: KPTool {
        var isDown = false
        var leftside: ImageData?
        var rightside: ImageData?

        func mousedown(_ ev: Ev) {
            isDown = true

            let half = Int(Double(KP.Display.main_canvas.width) / 2) // (getImageData takes whole pixels)
            leftside = KP.Display.main_context.getImageData(0, 0, half, KP.Display.main_canvas.height)
            rightside = KP.Display.main_context.getImageData(half, 0, half, KP.Display.main_canvas.height)
            animate(ev)
        }

        func mousemove(_ ev: Ev) {}

        func mouseup(_ ev: Ev) {
            if isDown {
                isDown = false
                leftside = nil
                rightside = nil
            }
        }

        func animate(_ ev: Ev) {
            guard let leftside, let rightside else { return }
            var iter = 1.0
            let right = flattenImage(rightside)
            let left = flattenImage(leftside)
            let half = Double(KP.Display.main_canvas.width) / 2

            KP.Display.animContext.putImageData(left, 0, 0)
            KP.Display.animContext.putImageData(right, Int(half), 0)

            KP.Tools.WholeCanvasEffect.effect = JumbleFx.INVERT
            KP.Tools.WholeCanvasEffect.mousedown(ev)
            KP.Tools.WholeCanvasEffect.mouseup(ev)

            KP.Sounds.mixerinvert() // estimated duration: 1.393107 sec

            var intervalID: Int?
            func drawSlideOut() {
                let totalIter = 70.0 // 1393 / 20
                let step = half / totalIter

                KP.Display.clearAnim()
                // (putImageData takes whole pixels: the web drops the fraction, towards nought)
                KP.Display.animContext.putImageData(left, Int(0 - (iter * step)), 0)
                KP.Display.animContext.putImageData(right, Int(half + (iter * step)), 0)
                iter += 1
                if iter > totalIter {
                    JS.clearInterval(intervalID)
                    KP.Display.clearAnim()
                }
            }
            intervalID = JS.setInterval(drawSlideOut, 20) // 20ms frames
            drawSlideOut()
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let ElectricMixerInvert = Toolbox.ElectricMixerInvert()
}
