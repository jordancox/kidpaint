// js/tools/cut.js: the Moving Van. Press to pick up the square around the finger, drag it, lift to put it down; the
// place it came from is left blank (white) unless the copy switch (Ctrl) is on. With the space switch on, the last
// load is put down again wherever the finger presses.
extension KP.Tools.Toolbox {
    final class Cut: KPTool {
        var isDown = false
        var length = 50.0
        var width = 50.0
        /// Where the load was picked up (undefined in the JavaScript until the first press).
        var x = 0.0
        var y = 0.0

        func size() -> (x: Double, y: Double) {
            let lx = length
            let ly = width
            return (x: lx * KP.Current.scaling * Double(KP.Current.multiplier) * ((KP.Current.modifiedCtrlRange + 100) / 100),
                    y: ly * KP.Current.scaling * Double(KP.Current.multiplier) * ((KP.Current.modifiedAltRange + 100) / 100))
        }

        var stomp = true
        var selectedData: ImageData?

        func texture() -> Style { KP.Textures.None() }

        func mousedown(_ ev: Ev) {
            KP.Sounds.truckStart()
            isDown = true
            x = ev._x
            y = ev._y
            let sizex = size().x
            let sizey = size().y
            if !KP.Current.modifiedToggle {
                // save previous capture to reuse; click and drag to reinstantiate
                // (getImageData throws on the web when the box is under a pixel wide; the press stops there.)
                guard let d = cutGetImageData(KP.Display.main_context, ev._x - sizex, ev._y - sizey, 2 * sizex, 2 * sizey) else { return }
                selectedData = d
            }
            mousemove(ev)
        }

        func mousemove(_ ev: Ev) {
            let sizex = size().x
            let sizey = size().y

            if stomp {
                KP.Display.clearTmp()
            }

            if isDown || (KP.Current.modifiedToggle && selectedData != nil) {
                KP.Sounds.truckDuring()
                if !KP.Current.modifiedMeta { // preview what a cut will look like
                    KP.Display.animContext.fillStyle = "white"
                    KP.Display.animContext.fillRect(x - sizex, y - sizey, 2 * sizex, 2 * sizey)
                } else {
                    KP.Display.clearAnim() // cut preview if they change mind show underlying
                }
                // (putImageData(undefined) throws on the web: with nothing picked up, nothing follows the finger.)
                guard let selectedData else { return }
                // putImageData takes whole pixels: the web drops the fraction (toward zero).
                KP.Display.previewContext.putImageData(selectedData, Int(ev._x - sizex), Int(ev._y - sizey))
            } else {
                // The dashed box under a hovering mouse (a finger never hovers). The dash stays set on the preview
                // layer afterwards, as on the web.
                let p = KP.Display.previewContext
                p.strokeStyle = "white"
                p.lineWidth = 0.5
                p.setLineDash(KP.Display.step % 2 != 0 ? [4] : [2])
                p.strokeRect(ev._x - sizex, ev._y - sizey, 2 * sizex, 2 * sizey)
                p.strokeStyle = "black"
                p.strokeRect(ev._x - sizex, ev._y - sizey, 2 * sizex + 1, 2 * sizey + 1)
            }
        }

        func mouseup(_ ev: Ev) {
            if isDown {
                KP.Sounds.truckEnd()
                let sizex = size().x
                let sizey = size().y
                isDown = false
                // (putImageData(undefined) throws on the web: with nothing picked up, the picture isn't touched.)
                guard let selectedData else { return }
                KP.Display.context.putImageData(selectedData, Int(ev._x - sizex), Int(ev._y - sizey))

                // Since we're manipulating main_context and we need to do it between undo() and cleartmp(), we dupe
                // and peek into abstraction here
                // KiddoPaint.Display.saveMain();
                KP.Display.saveUndo()
                if !KP.Current.modifiedMeta { // actually do the cut; and before placing the new pixels
                    KP.Display.main_context.clearRect(x - sizex, y - sizey, 2 * sizex, 2 * sizey)
                }
                KP.Display.main_context.drawImage(KP.Display.canvas, 0, 0)
                KP.Display.clearTmp()
                KP.Display.clearAnim() // cut preview
                KP.Display.saveToLocalStorage()
            }
        }
    }
}

/// getImageData as the web calls it with fractional numbers: each is cut to a whole pixel (toward zero), and a box
/// with no width or height is an error (nil here).
private func cutGetImageData(_ ctx: Canvas2D, _ sx: Double, _ sy: Double, _ sw: Double, _ sh: Double) -> ImageData? {
    let w = Int(sw), h = Int(sh)
    if w == 0 || h == 0 { return nil }
    return ctx.getImageData(Int(sx), Int(sy), w, h)
}

extension KP.Tools {
    nonisolated(unsafe) static let Cut = Toolbox.Cut()
}
