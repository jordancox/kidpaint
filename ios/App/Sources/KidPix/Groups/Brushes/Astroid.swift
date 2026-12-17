// js/tools/astroid.js: XY to XY. Three presses: a line from the first to the second, then a fan of straight lines
// strung between the two legs (an astroid's envelope) out to the third.
import Foundation

extension KP.Tools.Toolbox {
    final class Astroid: KPTool {
        var size = 1.0
        var stroke: () -> String = { KP.Current.color }
        var points: [(x: Double, y: Double)] = []

        // http://mathworld.wolfram.com/Astroid.html
        func drawAstroid(_ pt1: (x: Double, y: Double), _ pt2: (x: Double, y: Double), _ pt3: (x: Double, y: Double)) {
            let interval = 37 * KP.Current.scaling

            let seg1deltax = (pt2.x - pt1.x) / interval
            let seg1deltay = (pt2.y - pt1.y) / interval

            let seg2deltax = (pt3.x - pt2.x) / interval
            let seg2deltay = (pt3.y - pt2.y) / interval

            let ctx = KP.Display.context
            var i = 0.0
            while i <= interval {
                let a1 = (x: pt1.x + (seg1deltax * i), y: pt1.y + (seg1deltay * i))
                let a2 = (x: pt2.x + (seg2deltax * i), y: pt2.y + (seg2deltay * i))
                ctx.beginPath()
                ctx.lineWidth = size
                ctx.moveTo((a1.x + 0.5).rounded(.down), (a1.y + 0.5).rounded(.down))  // Math.round
                ctx.lineTo((a2.x + 0.5).rounded(.down), (a2.y + 0.5).rounded(.down))
                if KP.Current.modifiedMeta {
                    ctx.strokeStyle = .css(KP.Colors.randomColor())
                } else if KP.Current.modifiedCtrl {
                    ctx.strokeStyle = .css(Int(i) % 2 != 0 ? KP.Current.color : KP.Current.altColor)
                } else {
                    ctx.strokeStyle = .css(KP.Current.color)
                }
                ctx.stroke()
                ctx.closePath()
                i += 1
            }
        }

        func mousedown(_ ev: Ev) {
            KP.Sounds.xyStart()
            points.append((x: ev._x, y: ev._y))
        }

        func mousemove(_ ev: Ev) {
            KP.Display.clearTmp()
            let ctx = KP.Display.context
            if points.count == 1 {
                KP.Sounds.xyDuring()
                ctx.beginPath()
                ctx.moveTo((points[0].x + 0.5).rounded(.down), (points[0].y + 0.5).rounded(.down))
                ctx.lineTo(ev._x, ev._y)
                ctx.strokeStyle = .css(stroke())
                ctx.lineWidth = size
                ctx.stroke()
                ctx.closePath()
            } else if points.count == 2 {
                KP.Sounds.xyDuring()
                drawAstroid(points[0], points[1], (x: ev._x, y: ev._y))
            }
        }

        func mouseup(_ ev: Ev) {
            if points.count == 3 {
                KP.Sounds.xyEnd()
                KP.Display.clearTmp()
                drawAstroid(points[0], points[1], (x: ev._x, y: ev._y))
                points = []
                KP.Display.saveMain()
            }
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let Astroid = Toolbox.Astroid()
}
