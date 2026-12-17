// js/builders/rail.js: a piece of railway track, turned to the stroke (no menu uses it in this version of Kid Pix).
import Foundation

extension KP.Builders {
    static func Rail(_ color1: String? = nil, _ angle: Double = 0) -> Canvas2D {
        let contextBrush = Canvas2D(43, 43)

        contextBrush.beginPath()

        contextBrush.translate(21, 21)
        contextBrush.rotate(angle)
        contextBrush.translate(-15.5, -15.5)

        // left rail
        contextBrush.fillStyle = "rgb(190, 190, 190)"
        contextBrush.fillRect(0.5, 0, 3, 40)
        contextBrush.fillRect(30.5, 0, 2.5, 40)

        // right rail
        contextBrush.fillStyle = "rgb(128, 128, 128)"
        contextBrush.fillRect(3.5, 0, 2.5, 40)
        contextBrush.fillRect(27.5, 0, 2.5, 40)

        // ties
        for i in 0..<4 {
            let offset = 8.0 * Double(i)
            contextBrush.fillStyle = "rgb(136, 104, 67)"
            contextBrush.fillRect(0, 5.5 + offset, 35, 2)
            contextBrush.fillStyle = "rgb(73, 61, 38)"
            contextBrush.fillRect(0, 7 + offset, 35, 1.5)
        }
        return contextBrush
    }
}
