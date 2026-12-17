// js/builders/arrow.js: a scribbled arrowhead, turned to the stroke (no menu uses it in this version of Kid Pix).
import Foundation

extension KP.Builders {
    static func Arrow(_ color1: String? = nil, _ angle: Double = 0) -> Canvas2D {
        func jitter() -> Double {
            let baseJitter = 10.0
            return baseJitter + (JS.random() * baseJitter)
        }
        let color1 = color1 ?? "black"

        let contextBrush = Canvas2D(50, 50)

        contextBrush.beginPath()

        contextBrush.translate(21, 21)
        contextBrush.rotate(angle)
        contextBrush.translate(-10.5, -15.5)

        contextBrush.strokeStyle = .css(color1)

        for _ in 0..<5 {
            contextBrush.moveTo(10 + jitter() / 2.0, 0 + jitter() / 2.0)
            contextBrush.lineTo(0 + jitter(), 23 + jitter())
            contextBrush.moveTo(10 + jitter(), 0 + jitter())
            contextBrush.lineTo(20 + jitter(), 20 + jitter())
        }

        contextBrush.stroke()

        return contextBrush
    }
}
