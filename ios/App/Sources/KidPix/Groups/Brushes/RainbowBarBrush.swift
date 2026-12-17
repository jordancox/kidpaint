// js/brushes/rainbowbar.js: a short slanted bar of rainbow (only a commented-out pencil choice uses it).
// https://stackoverflow.com/questions/22223950/angle-gradient-in-canvas
import Foundation

extension KP.Brushes {
    static func RainbowBar(_ step: Double = 0) -> BrushFill {
        let size = 35 * KP.Current.scaling
        let ctx = Canvas2D(Int(size * 2.25), Int(size * 2.25))

        let gradient = ctx.createLinearGradient(10, 0, size * 2, 0)
        gradient.addColorStop(0, "red")
        gradient.addColorStop(1.0 / 6, "orange")
        gradient.addColorStop(2.0 / 6, "yellow")
        gradient.addColorStop(3.0 / 6, "green")
        gradient.addColorStop(4.0 / 6, "blue")
        gradient.addColorStop(5.0 / 6, "indigo")
        gradient.addColorStop(1, "violet")
        ctx.fillStyle = .gradient(gradient)
        ctx.rotate(20 * .pi / 180)
        ctx.fillRect(7, 0, size * 2, 16)

        return BrushFill(brush: ctx, offset: size / 2.0)
    }
}
