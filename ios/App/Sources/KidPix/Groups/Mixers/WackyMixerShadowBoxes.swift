// js/tools/wacky-mixer-shadow-boxes.js: while the finger is down, every 50 ms a random piece of the picture is copied
// somewhere random, in a frame of the current colour with a drop shadow (a random colour with the meta switch).
extension KP.Tools.Toolbox {
    final class WackyMixerShadowBoxes: KPTool {
        var isDown = false
        var animInterval = 50.0
        var timeout: Int?

        func mousedown(_ ev: Ev) {
            isDown = true
            KP.Display.context.save()
            let interval = animInterval
            func draw() {
                toolDraw()
                if timeout == nil { return }
                timeout = JS.setTimeout(draw, interval)
            }
            timeout = JS.setTimeout(draw, interval)
            toolDraw()
        }

        func mousemove(_ ev: Ev) {}

        func mouseup(_ ev: Ev) {
            if isDown {
                isDown = false
                KP.Display.context.restore()
                if let t = timeout {
                    JS.clearTimeout(t)
                    timeout = nil
                }
                KP.Display.saveMain()
            }
        }

        func toolDraw() {
            if isDown {
                KP.Sounds.mixershadowbox()

                let minSize = 0.05 * Double(KP.Display.canvas.width)
                let maxSize = 0.20 * Double(KP.Display.canvas.width)

                // random source
                let rx = getRandomFloat(0, Double(KP.Display.canvas.width))
                let ry = getRandomFloat(0, Double(KP.Display.canvas.height))
                let rwidth = getRandomFloat(minSize, maxSize)
                let rheight = getRandomFloat(minSize, maxSize)
                // random dest
                let rdx = getRandomFloat(-25, Double(KP.Display.canvas.width))
                let rdy = getRandomFloat(-25, Double(KP.Display.canvas.height))

                // (getImageData and putImageData take whole pixels: the web drops the fraction, towards nought)
                let sourceImage = KP.Display.main_context.getImageData(Int(rx), Int(ry), Int(rwidth), Int(rheight))

                KP.Display.context.shadowColor = KP.Current.modifiedMeta ? KP.Colors.randomAllColor() : "black"
                KP.Display.context.shadowBlur = 4
                KP.Display.context.lineWidth = 4
                KP.Display.context.shadowOffsetX = 2
                KP.Display.context.shadowOffsetY = 2

                KP.Display.context.strokeStyle = .css(KP.Current.color)
                KP.Display.context.strokeRect(rdx, rdy, rwidth, rheight)
                KP.Display.context.putImageData(sourceImage, Int(rdx), Int(rdy))
            }
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let WackyMixerShadowBoxes = Toolbox.WackyMixerShadowBoxes()
}
