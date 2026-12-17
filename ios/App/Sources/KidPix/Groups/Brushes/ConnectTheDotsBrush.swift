// js/brushes/connectthedots.js: a dot and its number ("• 12"), cut down to the ink (Connect The Dots).
import Foundation

extension KP.Brushes {
    static func ConnectTheDots(_ color1: String? = nil, _ step: Double) -> BrushFill {
        let color1 = color1 ?? "black"

        let contextBrush = Canvas2D(150, 150)

        contextBrush.font = "16px sans-serif"
        contextBrush.textBaseline = "middle"
        contextBrush.textAlign = "center"
        contextBrush.fillStyle = .css(color1)
        let dotandnumber = "• " + jsNumber(step)
        _ = contextBrush.measureText(dotandnumber)
        // (The JavaScript passes a fourth argument, 150, to cap the width; "• n" never comes near it.)
        contextBrush.fillText(dotandnumber, 16, 16)

        return BrushFill(brush: trimCanvas3(contextBrush), offset: 0)
    }
}
