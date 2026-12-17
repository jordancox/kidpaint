// js/brushes/pies.js: a disc with a random slice cut out (Pies); with the Meta switch, an outline instead.
import Foundation

extension KP.Brushes {
    static func Pies(_ color1: String? = nil) -> BrushFill {
        let color1 = color1 ?? "black"

        let size = 20 * KP.Current.scaling
        let contextBrush = Canvas2D(Int(size * 2), Int(size * 2))

        contextBrush.beginPath()
        contextBrush.arc(size, size, size, 0, .pi * 2)
        contextBrush.fillStyle = .css(color1)
        if KP.Current.modifiedMeta {
            contextBrush.stroke()
        } else {
            contextBrush.fill()
        }
        contextBrush.closePath()

        contextBrush.globalCompositeOperation = "destination-out"
        contextBrush.beginPath()
        contextBrush.fillStyle = .css(color1)
        let offset = JS.random() * 2 * .pi
        contextBrush.arc(size, size, size + 2, 0 + offset, ((0.5 + JS.random() - 0.5) * .pi) + offset)
        contextBrush.lineTo(size, size)
        contextBrush.fill()

        return BrushFill(brush: contextBrush, offset: size)
    }
}
