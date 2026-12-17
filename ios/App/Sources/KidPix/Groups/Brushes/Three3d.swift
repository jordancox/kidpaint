// js/tools/three3d.js: 3-D. Squares of the colour every few pixels, each with a shaded corner, so the stroke stands
// out like a tube. The switches change the shading (Alt bubbles, Ctrl speckles, Meta sand); space snaps to a grid.
import Foundation

extension KP.Tools.Toolbox {
    final class ThreeDBrush: KPTool {
        var isDown = false
        var size: () -> Double = { 16 * KP.Current.scaling }
        var previousEv: Ev?
        var spacing = 3.0
        var texture: () -> Style = {
            let shadecolor = colorNearWhite(color2json(KP.Current.color)) ? "black" : "white"
            if KP.Current.modifiedAlt {
                return KP.Textures.Bubbles(shadecolor)
            } else if KP.Current.modifiedCtrl {
                return KP.Textures.Speckles(shadecolor)
            } else if KP.Current.modifiedMeta {
                return KP.Textures.Sand(shadecolor)
            } else {
                return KP.Textures.Partial1(shadecolor)
            }
        }

        func mousedown(_ ev: Ev) {
            isDown = true
            // (In the JavaScript the grid snap in mousemove changes the event itself; here the snapped copy is kept.)
            previousEv = move(ev)
        }

        func mousemove(_ ev: Ev) { _ = move(ev) }

        /// mousemove, giving back the event as it was drawn (snapped to the grid with the space switch).
        private func move(_ e: Ev) -> Ev {
            var ev = e
            if isDown {
                let ctx = KP.Display.context
                if KP.Current.modifiedToggle {
                    // JavaScript's % keeps the sign of the left side, as truncatingRemainder does.
                    ev._x = ev._x - ev._x.truncatingRemainder(dividingBy: size())
                    ev._y = ev._y - ev._y.truncatingRemainder(dividingBy: size())
                }
                if previousEv == nil || distanceBetween(previousEv!, ev) < spacing {
                    ctx.fillStyle = .css(KP.Current.color)
                    ctx.fillRect((ev._x + 0.5).rounded(.down), (ev._y + 0.5).rounded(.down), size(), size())  // Math.round

                    ctx.fillStyle = texture()
                    ctx.fillRect((ev._x + 0.5).rounded(.down), (ev._y + 0.5).rounded(.down), size() / 2, size() / 2)
                } else {
                    // (Kid Pix's mouse positions are whole pixels, which bresenham needs; a finger's may not be.)
                    let p = previousEv!
                    bresenham(Int((p._x + 0.5).rounded(.down)), Int((p._y + 0.5).rounded(.down)),
                              Int((ev._x + 0.5).rounded(.down)), Int((ev._y + 0.5).rounded(.down))) { lx, ly in
                        ctx.fillStyle = .css(KP.Current.color)
                        ctx.fillRect(Double(lx), Double(ly), self.size(), self.size())

                        ctx.fillStyle = self.texture()
                        ctx.fillRect(Double(lx), Double(ly), self.size() / 2, self.size() / 2)
                    }
                }
                previousEv = ev
            }
            return ev
        }

        func mouseup(_ ev: Ev) {
            if isDown {
                mousemove(ev)
                isDown = false
                previousEv = nil
                KP.Display.saveMain()
            }
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let ThreeDBrush = Toolbox.ThreeDBrush()
}
