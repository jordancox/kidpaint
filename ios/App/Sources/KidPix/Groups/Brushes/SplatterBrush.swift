// js/brushes/splatter.js: three or so round drops of random colours from the palette (Splatter Paint).
import Foundation

extension KP.Brushes {
    static func Splatters() -> BrushFill {
        let size = 27 * KP.Current.scaling

        let contextBrush = Canvas2D(Int(size * 2), Int(size * 2))

        // (The loop's limit rolls a new die each time round, as the JavaScript's does: 3 or 4, asked afresh.)
        var i = 0
        while i < (2 + getRandomInt(1, 3)) {
            let csize = getRandomFloat(1, 7)
            contextBrush.beginPath()
            contextBrush.arc(size + getRandomFloat(-size / 2.0, size / 2.0), size + getRandomFloat(-size / 2.0, size / 2.0), csize, 0, 2 * .pi)
            contextBrush.fillStyle = .css(KP.Colors.randomAllColor())
            contextBrush.fill()
            contextBrush.closePath()
            i += 1
        }

        return BrushFill(brush: contextBrush, offset: size / 2.0)
    }
}
