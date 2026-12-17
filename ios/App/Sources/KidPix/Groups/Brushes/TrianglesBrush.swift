// js/brushes/triangles.js: two or three random triangles in random palette colours (Splatter Paint with Meta).
import Foundation

extension KP.Brushes {
    static func Triangles() -> BrushFill {
        let size = 35 * KP.Current.scaling

        let contextBrush = Canvas2D(Int(size * 2), Int(size * 2))

        // (A new die for the loop's limit each time round, as in the JavaScript.)
        var i = 0
        while i < (1 + getRandomInt(1, 3)) {
            contextBrush.beginPath()
            contextBrush.moveTo(getRandomFloat(0, size), getRandomFloat(0, size))
            contextBrush.lineTo(getRandomFloat(0, size), getRandomFloat(0, size))
            contextBrush.lineTo(getRandomFloat(0, size), getRandomFloat(0, size))
            contextBrush.closePath()
            contextBrush.fillStyle = .css(KP.Colors.randomAllColor())
            contextBrush.fill()
            i += 1
        }

        return BrushFill(brush: contextBrush, offset: size / 2.0)
    }
}
