// js/tools/trees.js: Tree. A press grows a whole branching tree up from the finger: brown-green branches, bright
// green twigs.
import Foundation

// this & maze can be refactored to a generic tool that takes a lambda
extension KP.Tools.Toolbox {
    final class Tree: KPTool {
        var isDown = false

        func mousedown(_ ev: Ev) {
            isDown = true
            KP.Sounds.brushtree()
            drawTree(ev._x, ev._y, 32 * KP.Current.scaling, -Double.pi / 2, 12, 15)
        }

        func mousemove(_ ev: Ev) {}

        func mouseup(_ ev: Ev) {
            if isDown {
                isDown = false
                KP.Display.saveMain()
            }
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let Tree = Toolbox.Tree()
}

// https://github.com/PavlyukVadim/amadev/tree/master/RecursiveTree
func drawTree(_ startX: Double, _ startY: Double, _ length: Double, _ angle: Double, _ depth: Double, _ branchWidth0: Double) {
    let rand = JS.random
    let maxBranch = 3.0, maxAngle = 2 * Double.pi / 6
    var branchWidth = branchWidth0

    let ctx = KP.Display.context
    ctx.beginPath()
    ctx.moveTo(startX, startY)
    let endX = startX + length * cos(angle)
    let endY = startY + length * sin(angle)
    ctx.lineCap = "round"
    ctx.lineWidth = branchWidth
    ctx.lineTo(endX, endY)

    // (x >> 0 drops the fraction.)
    if depth <= 2 {
        ctx.strokeStyle = .css("rgb(0," + String(Int((rand() * 64) + 128)) + ",0)")
    } else {
        ctx.strokeStyle = .css("rgb(0," + String(Int((rand() * 64) + 64)) + ",20)")
    }
    ctx.stroke()
    let newDepth = depth - 1

    if newDepth == 0 {
        return
    }
    let subBranches = (rand() * (maxBranch - 1)) + 1
    branchWidth *= 0.7

    var i = 0.0
    while i < subBranches {
        let newAngle = angle + rand() * maxAngle - maxAngle * 0.5
        let newLength = length * (0.7 + rand() * 0.3)
        drawTree(endX, endY, newLength, newAngle, newDepth, branchWidth)
        i += 1
    }
}
