// js/tools/tnt.js: the dynamite. A tap sets off a bang and fifteen green rings, each 50 px wider, every 175 ms; each
// ring is laid on the picture with "difference", so the rings flash green and black; then the page is cleared. The
// picture before the bang is what Undo brings back.
extension KP.Tools.Toolbox {
    final class Tnt: KPTool {
        var isDown = false

        func mousedown(_ ev: Ev) {
            isDown = true
            animate(ev)
        }

        func mousemove(_ ev: Ev) {}

        func mouseup(_ ev: Ev) {
            if isDown {
                isDown = false
            }
        }

        func animate(_ ev: Ev) {
            KP.Display.saveUndo()
            KP.Display.pauseUndo()

            var iter = 1.0
            var intervalID: Int?

            func drawBomb() {
                let ctx = KP.Display.context
                ctx.beginPath()
                ctx.fillStyle = "rgb(0, 255, 0)"
                ctx.arc(ev._x, ev._y, 50 * iter, 0, 2 * .pi)
                ctx.fill()
                KP.Display.saveMainGcoSkipUndo("difference") // exclusion difference
                iter += 1
                if iter > 15 {
                    JS.clearInterval(intervalID)
                    KP.Display.clearAll()
                    KP.Display.resumeUndo()
                } else if KP.Current.modifiedMeta { // hidden feature to block completion
                    JS.clearInterval(intervalID)
                    KP.Display.resumeUndo() // Already saved to main above in previous frames, so no need here
                }
            }

            intervalID = JS.setInterval(drawBomb, 175)
            KP.Sounds.explosion()
            drawBomb()
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let Tnt = Toolbox.Tnt()
}
