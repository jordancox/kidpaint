// js/tools/magnify.js: Magnifying Glass. While pressed, shows the picture under the finger twice as big; letting go
// pastes that enlarged square into the picture.
import Foundation

extension KP.Tools.Toolbox {
    final class Magnify: KPTool {
        var isDown = false
        var size: () -> Double = { 36 * KP.Current.scaling }
        var scale = 2.0

        func mousedown(_ ev: Ev) {
            isDown = true
            mousemove(ev)
            // (The JavaScript hides the mouse pointer here; the iPad has none.)
        }

        func mousemove(_ ev: Ev) {
            if isDown {
                KP.Sounds.brushzoom()
                let s = size()
                // (getImageData and putImageData take whole numbers: the web drops the fraction, as Int() does.)
                let target = KP.Display.main_context.getImageData(Int(ev._x - s), Int(ev._y - s), Int(2 * s), Int(2 * s))
                let ctx = KP.Display.previewContext
                let scaled = scaleImageData(target, scale)
                ctx.putImageData(scaled, Int(ev._x - (scale * s)), Int(ev._y - (scale * s)))
                KP.Display.clearAnim()
                KP.Display.animContext.fillStyle = "white"
                KP.Display.animContext.fillRect(ev._x - (scale * s), ev._y - (scale * s), scale * s * 2, scale * s * 2)
            }
        }

        func mouseup(_ ev: Ev) {
            if isDown {
                isDown = false
                KP.Display.clearAnim()
                KP.Display.saveUndo()
                //KiddoPaint.Sounds.brushzoom(); XXX TODO click sound

                let s = size()
                let target = KP.Display.main_context.getImageData(Int(ev._x - s), Int(ev._y - s), Int(2 * s), Int(2 * s))
                let ctx = KP.Display.context
                let scaled = scaleImageData(target, scale)
                ctx.putImageData(scaled, Int(ev._x - (scale * s)), Int(ev._y - (scale * s)))
                KP.Display.main_context.clearRect(ev._x - (scale * s), ev._y - (scale * s), scale * s * 2, scale * s * 2)

                // break abstraction since we're clearing main underneath
                KP.Display.main_context.drawImage(KP.Display.canvas, 0, 0)
                KP.Display.clearTmp()
                KP.Display.clearAnim() // cut preview
                KP.Display.saveToLocalStorage()
            }
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let Magnify = Toolbox.Magnify()
}
