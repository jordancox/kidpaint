// js/brushes/meanstreak.js: the colour wheel and three lights mixed with a blend picked by the number keys, turned a
// degree a step (no menu uses it in this version of Kid Pix).
import Foundation

extension KP.Brushes {
    static func MeanStreak(_ step: Double) -> BrushFill {
        let size = 32 * KP.Current.scaling
        let contextBrush = Canvas2D(Int(size * 2), Int(size * 2))

        let transforms = [
            "source-in",
            "source-out",
            "destination-atop",
            "screen",
            "overlay",
            "soft-light",
            "lighter",
            "exclusion",
            "luminosity",
        ]

        // (multiplier 9 runs off the end of the list: undefined, which the canvas ignores, leaving "source-over".)
        let m = KP.Current.multiplier
        let c = makeComposite(m >= 0 && m < transforms.count ? transforms[m] : "undefined")

        contextBrush.translate(size / 2, size / 2)
        contextBrush.rotate(step.truncatingRemainder(dividingBy: 360) * (.pi / 180))
        contextBrush.translate(-size / 2, -size / 2)
        contextBrush.drawImage(c, 0, 0, Double(c.width), Double(c.height), 0, 0, size, size)

        return BrushFill(brush: contextBrush, offset: size / 2.0)
    }
}
