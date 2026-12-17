// js/brushes/leakypen.js: a round blot that grows while the pen rests and shrinks back when it moves (Leaky Pen).
import Foundation

extension KP.Brushes {
    // The three numbers the JavaScript keeps in the closure around LeakyPen.
    nonisolated(unsafe) private static var leakyPrevSize = 3.0
    private static let leakyBaseSize = 3.0
    private static let leakyMaxSize = Double.pi * leakyBaseSize * exp(1.0)

    /// distPrev is nil until the finger has moved (null in the JavaScript, where null < 2 is true: a pen pressed
    /// and held still keeps growing).
    static func LeakyPen(_ color1: String? = nil, _ distPrev: Double?) -> BrushFill {
        let color1 = color1 ?? "black"
        if (distPrev ?? 0) < 2 {
            if leakyPrevSize < leakyMaxSize {
                leakyPrevSize += 0.15
            }
        } else {
            leakyPrevSize = leakyBaseSize
        }

        let size = leakyPrevSize * KP.Current.scaling

        let contextBrush = Canvas2D(Int(size * 4.5), Int(size * 4.5))

        contextBrush.beginPath()
        contextBrush.ellipse(size * 1.5, size * 1.5, size, size, .pi / 4, 0, 2 * .pi)
        contextBrush.fillStyle = .css(color1)
        contextBrush.fill()
        contextBrush.closePath()

        // (The blot sits at 1.5 × size but the offset is half the canvas, 2.25 × size: it lands up and left of the
        // finger, as in Kid Pix.)
        return BrushFill(brush: contextBrush, offset: Double(contextBrush.width) / 2)
    }
}
