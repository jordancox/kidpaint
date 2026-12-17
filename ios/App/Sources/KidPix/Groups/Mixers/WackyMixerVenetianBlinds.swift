// js/tools/wacky-mixer-venetian-blinds.js: while the finger is down, every 100 ms the picture's ten strips are
// shuffled; what shows when it lifts is kept.
extension KP.Tools.Toolbox {
    final class WackyMixerVenetianBlinds: KPTool {
        var isDown = false
        var animInterval = 100.0
        var timeout: Int?
        var currentEv: Ev?

        func mousedown(_ ev: Ev) {
            isDown = true
            currentEv = ev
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

        func mousemove(_ ev: Ev) {
            currentEv = ev
        }

        func mouseup(_ ev: Ev) {
            if isDown {
                isDown = false
                KP.Display.context.restore()
                if let t = timeout {
                    JS.clearTimeout(t)
                    timeout = nil
                }
                KP.Display.clearAnim()
                KP.Display.clearBeforeSaveMain()
            }
        }

        func toolDraw() {
            if isDown {
                KP.Sounds.mixervenetian()
                // alpha hide hack
                KP.Display.animContext.fillStyle = "white"
                KP.Display.animContext.fillRect(0, 0, Double(KP.Display.main_canvas.width), Double(KP.Display.main_canvas.height))

                let rwidth = Double(KP.Display.canvas.width)
                let rheight = Double(KP.Display.canvas.height) / 10

                // (getImageData and putImageData take whole pixels, so with a height that isn't a multiple of ten a
                // row is missed here and there, as in Kid Pix)
                var blinds: [ImageData] = []
                for i in 0..<10 {
                    let sourceImage = KP.Display.main_context.getImageData(0, Int(rheight * Double(i)), Int(rwidth), Int(rheight))
                    blinds.append(sourceImage)
                }

                fisherYatesArrayShuffle(&blinds)

                for i in 0..<10 {
                    KP.Display.context.putImageData(blinds[i], 0, Int(rheight * Double(i)))
                }
            }
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let WackyMixerVenetianBlinds = Toolbox.WackyMixerVenetianBlinds()
}
