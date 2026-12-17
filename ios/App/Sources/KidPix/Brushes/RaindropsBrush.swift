// js/brushes/raindrops.js: a round drop of a random size, somewhere random on the page (the Raindrops mixer).
extension KP.Brushes {
    static func Raindrops(_ color1: String? = nil) -> BrushFill {
        let size = (5 + (100 * JS.random())) * KP.Current.scaling
        let contextBrush = Canvas2D(Int(size * 2), Int(size * 2))
        contextBrush.beginPath()
        contextBrush.arc(size, size, size / 2, 0, 2 * .pi)
        contextBrush.fillStyle = .css(color1 ?? "black")
        contextBrush.fill()
        contextBrush.closePath()
        // (Kid Pix picks y up to the canvas's width too, not its height; kept.)
        return BrushFill(brush: contextBrush, abspos: CGPoint(x: getRandomFloat(-5, Double(KP.Display.canvas.width) + 5),
                                                             y: getRandomFloat(-5, Double(KP.Display.canvas.width) + 5)))
    }
}

import CoreGraphics
