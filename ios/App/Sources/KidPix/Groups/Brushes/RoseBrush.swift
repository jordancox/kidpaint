// js/brushes/rose.js: a few strokes of a five-petal rose curve, moving along it step by step (no menu uses it in
// this version of Kid Pix).
import Foundation

extension KP.Brushes {
    static func Rose(_ color1: String? = nil, _ step0: Double) -> BrushFill {
        let color1 = color1 ?? "black"
        let interval = 257.0
        let fraction = interval / 7
        let k = 5.0
        let step = step0.truncatingRemainder(dividingBy: interval) / interval

        let size = 50 * KP.Current.scaling
        let contextBrush = Canvas2D(Int(size * 2), Int(size * 2))
        contextBrush.fillStyle = .css(color1)
        contextBrush.strokeStyle = .css(color1)

        var s = step
        for _ in 0..<6 {
            let x = size + (size * cos(k * 2 * .pi * s) * cos(2 * .pi * s))
            let y = size + (size * cos(k * 2 * .pi * s) * sin(2 * .pi * s))
            contextBrush.lineTo(x, y)
            s += fraction / interval
        }
        contextBrush.stroke()

        return BrushFill(brush: contextBrush, offset: size, inplace: true)
    }
}
