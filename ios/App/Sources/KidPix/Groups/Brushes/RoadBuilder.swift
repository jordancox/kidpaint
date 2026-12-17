// js/builders/road.js: a piece of road with a centre stripe, turned to the stroke (no menu uses it in this version).
import Foundation

extension KP.Builders {
    static func Road(_ color1: String? = nil, _ color2: String? = nil, _ angle: Double = 0) -> Canvas2D {
        let color1 = color1 ?? "black"
        // (Compared after color1 gets its default. A missing color2 stays missing: the canvas then ignores the
        // undefined fillStyle and the stripe comes out in color1, as in Kid Pix.)
        let color2: String? = (color2 == color1) ? "yellow" : color2

        let contextBrush = Canvas2D(43, 43)

        contextBrush.beginPath()

        contextBrush.translate(21, 21)
        contextBrush.rotate(angle)
        contextBrush.translate(-15.5, -15.5)

        contextBrush.fillStyle = .css(color1)
        contextBrush.fillRect(0, 0, 30, 40)

        if let color2 { contextBrush.fillStyle = .css(color2) }
        contextBrush.fillRect(13.5, 7.5, 3, 23)

        return contextBrush
    }
}
