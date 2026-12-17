// js/brushes/dumbbell.js: a flat cloud of faint specks (no menu uses it in this version of Kid Pix).
import Foundation

extension KP.Brushes {
    static func Dumbbell(_ color1: String? = nil, _ color2: String? = nil) -> BrushFill {
        let color1 = color1 ?? "black"

        let radius = 25 * KP.Current.scaling * Double(KP.Current.multiplier)
        let density = 128 * KP.Current.scaling * Double(KP.Current.multiplier)

        let contextBrush = Canvas2D(Int(radius * 2), Int(radius * 2))
        contextBrush.fillStyle = .css(color1)

        func bar() {
            let rr = ziggurat() * radius
            let ra = JS.random() * 2 * .pi
            let x = cos(ra) * rr
            let y = sin(ra) * rr / 11
            contextBrush.fillRect(radius + x, radius + y, 0.7, 0.7)
        }

        var i = 0.0
        while i < density {
            contextBrush.globalAlpha = JS.random() / 2
            bar()
            i += 1
        }
        return BrushFill(brush: contextBrush, offset: radius)
    }
}
