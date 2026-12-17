// js/builders/prints.js: one character (a star, a card suit, a paw print…) printed in the current colour, turned
// to the stroke, and cut down to the ink. Used by the Wacky Brush's stars, Xs, cards, shapes and paw prints.
import Foundation

extension KP.Builders {
    static func Prints(_ color1: String? = nil, _ print: String, _ angle: Double = 0) -> BrushFill {
        let color1 = color1 ?? "black"
        let s = KP.Current.scaling

        let contextBrush = Canvas2D(Int(150 * s), Int(150 * s))

        contextBrush.save()
        contextBrush.translate(50 * s, 50 * s)
        contextBrush.rotate(angle)
        contextBrush.translate(-25 * s, 0)
        contextBrush.font = jsNumber(36 * s) + "px sans-serif"
        contextBrush.textBaseline = "middle"
        contextBrush.textAlign = "center"
        contextBrush.fillText(print, 0, 0)
        contextBrush.restore()

        // we need to do this for the paw/footprints because you can't change the color of an emoji font any more :(
        contextBrush.globalCompositeOperation = "source-atop"
        contextBrush.fillStyle = .css(color1)
        contextBrush.fillRect(0, 0, Double(contextBrush.width), Double(contextBrush.height))

        return BrushFill(brush: trimCanvas3(contextBrush), offset: 0)
    }
}
