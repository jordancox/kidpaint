// js/brushes/rainbowball.js: a square filled with a green radial blend (no menu uses it in this version of Kid Pix).
// https://stackoverflow.com/questions/22223950/angle-gradient-in-canvas
import Foundation

extension KP.Brushes {
    static func RainbowBall(_ step: Double = 0) -> BrushFill {
        let size = 100 * KP.Current.scaling
        let ctx = Canvas2D(Int(size * 2), Int(size * 2))

        let g1 = ctx.createRadialGradient(45, 45, 10, 52, 50, 30)
        g1.addColorStop(0, "#A7D30C")
        g1.addColorStop(0.9, "#019F62")
        g1.addColorStop(1, "rgba(1,159,98,0)")
        let g2 = ctx.createRadialGradient(125, 45, 20, 132, 50, 30)
        g2.addColorStop(0, "#FF5F98")
        g2.addColorStop(0.75, "#FF0188")
        g2.addColorStop(1, "rgba(255,1,136,0)")
        _ = g2 // (made but never used, as in the JavaScript)
        // draw shapes
        ctx.fillStyle = .gradient(g1)

        ctx.fillRect(0, 0, size, size)

        return BrushFill(brush: ctx, offset: size / 2.0)
    }
}
