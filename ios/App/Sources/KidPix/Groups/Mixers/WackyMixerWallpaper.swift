// js/tools/wacky-mixer-wallpaper.js: while the finger is down, every 50 ms a third of the picture, from where the
// finger is, is tiled three by three over the page, each tile jiggled a few pixels; what shows when it lifts is kept.
extension KP.Tools.Toolbox {
    final class WackyMixerWallpaper: KPTool {
        var isDown = false
        var animInterval = 50.0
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
            if isDown, let currentEv {
                KP.Sounds.mixerwallpaper()
                // alpha hide hack
                KP.Display.animContext.fillStyle = "white"
                KP.Display.animContext.fillRect(0, 0, Double(KP.Display.main_canvas.width), Double(KP.Display.main_canvas.height))

                // random source
                let rx = currentEv._x
                let ry = currentEv._y

                let rwidth = Double(KP.Display.canvas.width) / 3.0
                let rheight = Double(KP.Display.canvas.height) / 3.0

                // (getImageData and putImageData take whole pixels: the web drops the fraction, towards nought)
                let sourceImage = KP.Display.main_context.getImageData(Int(rx), Int(ry), Int(rwidth), Int(rheight))

                for i in 0..<3 {
                    for j in 0..<3 {
                        // kidpix has this jitter which decays the edges....
                        KP.Display.context.putImageData(sourceImage, Int((rwidth * Double(i)) + Double(getRandomInt(1, 4))),
                                                        Int((rheight * Double(j)) + Double(getRandomInt(1, 4))))
                    }
                }
            }
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let WackyMixerWallpaper = Toolbox.WackyMixerWallpaper()
}
