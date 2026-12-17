// js/brushes/concen.js: a ring whose size steps through seven sizes as the stroke goes on (Echoes).
import Foundation

extension KP.Brushes {
    static func Concentric(_ color1: String? = nil, _ step: Double) -> BrushFill {
        let color1 = color1 ?? "black"

        let size = ((step.truncatingRemainder(dividingBy: 7) * 5) + 5) * KP.Current.scaling
        let contextBrush = Canvas2D(Int((size * 2) + 10), Int((size * 2) + 10))

        contextBrush.beginPath()
        contextBrush.arc(size + 5, size + 5, size, 0, .pi * 2)
        contextBrush.strokeStyle = .css(color1)
        contextBrush.lineWidth = 1
        contextBrush.stroke()
        if KP.Current.modifiedMeta {
            contextBrush.fill()
        }
        contextBrush.closePath()

        return BrushFill(brush: contextBrush, offset: size)
    }
}
