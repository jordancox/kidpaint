// js/brushes/rainbowdoughnut.js: a ring shading through five bright colours (no menu uses it in this version).
// https://stackoverflow.com/questions/22223950/angle-gradient-in-canvas
import Foundation

extension KP.Brushes {
    static func RainbowDoughnut(_ step: Double = 0) -> BrushFill {
        let size = 32 * KP.Current.scaling
        let ctx = Canvas2D(Int(size * 2), Int(size * 2))

        func drawMultiRadiantCircle(_ xc: Double, _ yc: Double, _ r: Double, _ radientColors: [String]) {
            let partLength = (2 * Double.pi) / Double(radientColors.count)
            var start = 0.0

            for i in 0..<radientColors.count {
                let startColor = radientColors[i]
                let endColor = radientColors[(i + 1) % radientColors.count]

                // x start / end of the next arc to draw
                let xStart = xc + cos(start) * r
                let xEnd = xc + cos(start + partLength) * r
                // y start / end of the next arc to draw
                let yStart = yc + sin(start) * r
                let yEnd = yc + sin(start + partLength) * r

                ctx.beginPath()

                let gradient = ctx.createLinearGradient(xStart, yStart, xEnd, yEnd)
                gradient.addColorStop(0, startColor)
                gradient.addColorStop(1.0, endColor)

                ctx.strokeStyle = .gradient(gradient)
                ctx.arc(xc, yc, r, start, start + partLength)
                ctx.lineWidth = size / 4
                ctx.stroke()
                ctx.closePath()

                start += partLength
            }
        }

        var someColors: [String] = []
        someColors.append("#0F0")
        someColors.append("#0FF")
        someColors.append("#F00")
        someColors.append("#FF0")
        someColors.append("#F0F")

        drawMultiRadiantCircle(size / 2, size / 2, size / 3, someColors)

        return BrushFill(brush: ctx, offset: size / 2.0)
    }
}
