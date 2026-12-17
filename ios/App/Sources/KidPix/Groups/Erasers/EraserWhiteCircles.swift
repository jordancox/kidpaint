// js/tools/eraser-white-circles.js: each move drops a white circle anywhere on the page, a little bigger every time
// (up to 200), with a bubble pop; lifting the finger cuts the circles out of the picture.
extension KP.Tools.Toolbox {
    final class EraserWhiteCircles: KPTool {
        var isDown = false
        var size = 10.0

        func reset() {
            size = 25
        }

        func mousedown(_ ev: Ev) {
            isDown = true
            mousemove(ev)
        }

        func mousemove(_ ev: Ev) {
            if isDown {
                KP.Sounds.bubblepops()
                let currentSize = size * KP.Current.scaling
                let ctx = KP.Display.context
                ctx.fillStyle = "white"
                ctx.beginPath()
                let rx = getRandomFloat(0, Double(KP.Display.canvas.width))
                let ry = getRandomFloat(0, Double(KP.Display.canvas.height))
                ctx.arc(rx, ry, currentSize, 0, 2 * .pi)
                ctx.fill()
                ctx.closePath()
                if size < 200 {
                    size += 1
                }
            }
        }

        func mouseup(_ ev: Ev) {
            if isDown {
                mousemove(ev)
                isDown = false
                KP.Display.saveMainGco("destination-out")
            }
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let EraserWhiteCircles = Toolbox.EraserWhiteCircles()
}
