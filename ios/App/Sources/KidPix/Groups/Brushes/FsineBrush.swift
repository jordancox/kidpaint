// js/brushes/fsine.js: six little squares around a circle, turning a bit with each step (Rotating Dots).
import Foundation

extension KP.Brushes {
    static func FollowingSine(_ color1: String? = nil, _ step0: Double) -> BrushFill {
        let color1 = color1 ?? "black"
        let interval = 50.0
        let step = step0.truncatingRemainder(dividingBy: interval) / interval

        let size = 33 * KP.Current.scaling
        let contextBrush = Canvas2D(Int(size * 2), Int(size * 2))
        contextBrush.fillStyle = .css(color1)

        var s = step
        for _ in 0..<6 {
            let x = size + (size * cos(2 * .pi * s))
            let y = size + (size * sin(2 * .pi * s))
            contextBrush.fillRect((x + 0.5).rounded(.down), (y + 0.5).rounded(.down), 3, 3)  // Math.round
            s += 10 / interval
        }

        return BrushFill(brush: contextBrush, offset: size, inplace: true)
    }
}
