// js/brushes/bubbles.js: a square of little bubbles, about half of them there, most filled with the colour and the
// rest white (Bubbly).
import Foundation

extension KP.Brushes {
    static func Bubbles(_ color1: String? = nil) -> BrushFill {
        let color1 = color1 ?? "black"

        let size = 20 * KP.Current.scaling
        let contextBrush = Canvas2D(Int(size * 2), Int(size * 2))

        var i = -(size / 2)
        while i < size / 2 {
            var j = -(size / 2)
            while j < size / 2 {
                if JS.random() > 0.5 {
                    contextBrush.beginPath()
                    contextBrush.arc(size + i, size + j, 4, 0, .pi * 2)
                    contextBrush.strokeStyle = .css(color1)
                    contextBrush.lineWidth = 1
                    contextBrush.stroke()
                    if JS.random() > 0.35 {
                        contextBrush.fillStyle = .css(color1)
                    } else {
                        contextBrush.fillStyle = "white"
                    }
                    contextBrush.fill()
                    contextBrush.closePath()
                }
                j += 4
            }
            i += 4
        }

        return BrushFill(brush: contextBrush, offset: size)
    }
}
