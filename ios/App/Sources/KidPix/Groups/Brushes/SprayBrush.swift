// js/brushes/spray.js: an airbrush puff of faint specks; with the space switch a ring, and with Meta as well a second
// colour in the middle (no menu uses it in this version of Kid Pix).
import Foundation

extension KP.Brushes {
    static func Spray(_ color1: String? = nil, _ color2: String? = nil) -> BrushFill {
        let color1 = color1 ?? "black"
        let color2 = color2 ?? "black"

        let radius = 10 * KP.Current.scaling * Double(KP.Current.multiplier)
        let density = 128 * KP.Current.scaling * Double(KP.Current.multiplier)

        let contextBrush = Canvas2D(Int(radius * 2), Int(radius * 2))
        contextBrush.fillStyle = .css(color1)

        func ring() {
            let theta = JS.random() * 2 * .pi
            let r1 = radius
            let r2 = radius * 0.75
            let rp = JS.random() + 0.33

            let dist = (abs(ziggurat()) * ((r1 * r1) - (r2 * r2)) + (r2 * r2)).squareRoot()
            let xr = dist * cos(theta)
            let yr = dist * sin(theta)
            contextBrush.fillRect(radius + xr, radius + yr, rp, rp)
        }

        func disc() {
            // disc
            let rr = ziggurat() * radius * 1.1
            let ra = JS.random() * 2 * .pi
            let rp = JS.random()
            let x = cos(ra) * rr
            let y = sin(ra) * rr
            contextBrush.fillRect(radius + x, radius + y, rp, rp)
        }

        // (The JavaScript also defines experiment(), a box-muller spray it never calls; left out.)

        var i = 0.0
        while i < density {
            if KP.Current.modifiedToggle {
                contextBrush.fillStyle = .css(color1)
                if KP.Current.modifiedMeta {
                    contextBrush.globalAlpha = JS.random() / 4
                } else {
                    contextBrush.globalAlpha = JS.random() / 2
                }
                ring()
                if KP.Current.modifiedMeta {
                    contextBrush.globalAlpha = JS.random() / 3
                    contextBrush.fillStyle = .css(color2)
                    disc()
                }
            } else {
                contextBrush.globalAlpha = JS.random() / 2
                disc()
            }
            i += 1
        }
        return BrushFill(brush: contextBrush, offset: radius)
    }
}
