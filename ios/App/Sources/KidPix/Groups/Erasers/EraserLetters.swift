// js/tools/eraser-letters.js ("#$%!*!!"): while the finger is down, letters of every size and colour rain onto the
// page, each on a white block; lifting the finger clears the page.
extension KP.Tools.Toolbox {
    final class EraserLetters: KPTool {
        var isDown = false
        var animInterval = 10.0
        var timeout: Int?

        func mousedown(_ ev: Ev) {
            isDown = true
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
                if let t = timeout {
                    JS.clearTimeout(t)
                    timeout = nil
                }
                KP.Display.clearAnim()
                KP.Display.clearAll()
            }
        }

        func toolDraw() {
            if isDown {
                KP.Sounds.mixershadowbox()
                let rx = getRandomFloat(-10, Double(KP.Display.canvas.width))
                let ry = getRandomFloat(-10, Double(KP.Display.canvas.height))
                let rs = getRandomInt(24, 500)
                let rl = getRandomLetter()

                let anim = KP.Display.animContext
                anim.fillStyle = "white"
                anim.fillRect(rx, ry, Double(rs) / 2, Double(rs) / 2)

                anim.font = "\(rs)px serif"
                anim.textBaseline = "top"
                anim.textAlign = "center"

                anim.fillStyle = .css(KP.Colors.randomAllColor())
                anim.strokeStyle = .css(KP.Colors.randomAllColor())
                if JS.random() > 0.25 {
                    anim.fillText(" " + rl, rx, ry)
                } else {
                    anim.strokeText(" " + rl, rx, ry)
                }
            }
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let EraserLetters = Toolbox.EraserLetters()
}
