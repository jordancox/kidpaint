// js/brushes/circles.js: a ring, filled every other time (Dots); RCircles: two random bright colours, always filled.
import Foundation

extension KP.Brushes {
    /// The `flip` the JavaScript keeps in the closure around Circles: counts every circle made.
    nonisolated(unsafe) private static var circlesFlip = 0

    static func Circles(_ color1: String? = nil, _ color2: String? = nil, _ alwaysFill: Bool = false) -> BrushFill {
        let color1 = color1 ?? "black"
        let color2 = color2 ?? color1
        let size = 20 * KP.Current.scaling

        let contextBrush = Canvas2D(Int(size * 2), Int(size * 2))

        contextBrush.beginPath()
        contextBrush.arc(size, size, size / 2, 0, 2 * .pi)
        if alwaysFill || circlesFlip % 2 == 0 {
            contextBrush.fillStyle = .css(color1)
            contextBrush.fill()
        }
        contextBrush.lineWidth = 2
        contextBrush.strokeStyle = .css(color2)
        contextBrush.stroke()
        contextBrush.closePath()
        circlesFlip += 1

        return BrushFill(brush: contextBrush, offset: size)
    }

    static func RCircles() -> BrushFill {
        let color1 = KP.Colors.randomColor()
        let color2 = KP.Colors.randomColor()
        return Circles(color1, color2, true)
    }
}
