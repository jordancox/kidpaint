// js/brushes/twirly.js: one spoke from the centre, turning a little with each step (Swirl).
import Foundation

extension KP.Brushes {
    static func Twirly(_ color1: String? = nil, _ step0: Double) -> BrushFill {
        let color1 = color1 ?? "black"
        let step = step0.truncatingRemainder(dividingBy: 24) / 24

        let size = 25 * KP.Current.scaling
        let contextBrush = Canvas2D(Int(size * 2), Int(size * 2))

        contextBrush.beginPath()
        contextBrush.moveTo(size, size)
        let x = size + (size * cos(2 * .pi * step))
        let y = size + (size * sin(2 * .pi * step))
        contextBrush.lineTo(x, y)
        contextBrush.strokeStyle = .css(color1)
        contextBrush.lineWidth = 1
        contextBrush.stroke()
        contextBrush.closePath()

        return BrushFill(brush: contextBrush, offset: size, inplace: true)
    }
}
