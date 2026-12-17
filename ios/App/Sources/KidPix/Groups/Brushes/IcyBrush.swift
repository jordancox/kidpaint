// js/brushes/icy.js: a thin, tall mist of faint specks (no menu uses it in this version of Kid Pix).
import Foundation

extension KP.Brushes {
    static func Icy(_ color1: String? = nil) -> BrushFill {
        let color1 = color1 ?? "black"

        let radius = 32 * KP.Current.scaling * Double(KP.Current.multiplier)
        let density = clamp(0, 2000, 600 * KP.Current.scaling * Double(KP.Current.multiplier))

        let contextBrush = Canvas2D(32, 400)
        contextBrush.fillStyle = .css(color1)

        func delicatespray() {
            let px = 0.4 * ((KP.Current.multiplier < 6) ? 1 : 2)
            let x = randn_bm(-5, 5, 1)
            let y = randn_bm(-radius, radius, 5)
            contextBrush.fillRect(x, radius + y, px, px)
        }

        var i = 0.0
        while i < density {
            contextBrush.globalAlpha = JS.random() / 2
            delicatespray()
            i += 1
        }

        return BrushFill(brush: contextBrush, offset: 0)
    }
}
