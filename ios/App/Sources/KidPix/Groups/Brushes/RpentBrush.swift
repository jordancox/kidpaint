// js/brushes/rpent.js: a pentagon outline, turning a bit with each step (Rotating Dots with the Ctrl switch).
import Foundation

extension KP.Brushes {
    static func RotatingPentagon(_ color1: String? = nil, _ step0: Double) -> BrushFill {
        let color1 = color1 ?? "black"
        let interval = 50.0
        let step = step0.truncatingRemainder(dividingBy: interval) / interval

        let size = 33 * KP.Current.scaling
        let contextBrush = Canvas2D(Int(size * 2), Int(size * 2))
        contextBrush.fillStyle = .css(color1)
        contextBrush.strokeStyle = .css(color1)
        contextBrush.lineWidth = 1

        var s = step
        for _ in 0..<6 {
            let x = size + (size * cos(2 * .pi * s))
            let y = size + (size * sin(2 * .pi * s))
            contextBrush.lineTo(x, y)
            s += 10 / interval
        }

        contextBrush.stroke()
        return BrushFill(brush: contextBrush, offset: size, inplace: true)
    }
}
