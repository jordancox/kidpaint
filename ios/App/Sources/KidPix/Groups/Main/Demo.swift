// A drawing made by the app itself, for screenshots (launched with -demo YES): the picture is cleared, a few tools
// draw on it through ev_canvas as a finger would, and the tool named by -tool is left chosen with its row showing.
import Foundation

extension KP.Submenu {
    /// Every row of choices Kid Pix has, by name.
    static func registerAll() {
        registerCore()
        menus["wackybrush"] = { wackybrush }
        menus["spray"] = { spray }
        menus["eraser"] = { eraser }
        menus["jumble"] = { jumble }
        menus["truck"] = { truck }
        menus["sprites"] = { sprites }
        menus["stickers"] = { stickers }
    }
}

enum KidPixDemo {
    static func run(tool: String?) {
        KP.Display.clearMain()
        let w = Double(KP.Display.canvas.width), h = Double(KP.Display.canvas.height)
        func stroke(_ pts: [(Double, Double)]) {
            guard let first = pts.first else { return }
            ev_canvas(Ev(type: "mousedown", _x: first.0.rounded(), _y: first.1.rounded()))
            var last = first
            for p in pts.dropFirst() {
                let steps = max(1, Int(hypot(p.0 - last.0, p.1 - last.1) / 6))
                for s in 1...steps {
                    let t = Double(s) / Double(steps)
                    ev_canvas(Ev(type: "mousemove", _x: (last.0 + (p.0 - last.0) * t).rounded(), _y: (last.1 + (p.1 - last.1) * t).rounded()))
                }
                last = p
            }
            ev_canvas(Ev(type: "mouseup", _x: last.0.rounded(), _y: last.1.rounded()))
        }
        func choose(_ menu: [MenuItem], _ name: String) { menu.first { $0.name == name }?.handler(false) }
        let pal = KP.Colors.currentPalette()

        KP.MainBar.press(.square)
        choose(KP.Submenu.square, "Bubbles")
        KP.Current.color = pal[17]
        stroke([(w * 0.06, h * 0.55), (w * 0.3, h * 0.9)])
        KP.MainBar.press(.circle)
        choose(KP.Submenu.circle, "None")
        KP.Current.color = pal[0]
        stroke([(w * 0.62, h * 0.12), (w * 0.86, h * 0.48)])
        KP.MainBar.press(.flood)
        KP.Current.color = pal[9]
        stroke([(w * 0.74, h * 0.3)])
        KP.MainBar.press(.pencil)
        choose(KP.Submenu.pencil, "Size 25")
        choose(KP.Submenu.pencil, "Rainbow")
        stroke((0...24).map { i in (w * 0.05 + w * 0.5 * Double(i) / 24, h * 0.2 + 40 * sin(Double(i) / 2)) })
        KP.MainBar.press(.brush)
        for (i, name) in ["Bubbly", "Pies", "Paw Prints"].enumerated() {
            choose(KP.Submenu.wackybrush, name)
            KP.Current.color = pal[7 + i * 6]
            stroke((0...16).map { j in (w * 0.36 + w * 0.22 * Double(j) / 16, h * (0.6 + 0.1 * Double(i)) + 20 * sin(Double(j))) })
        }
        Tricks.press(tool.flatMap { MainButton(rawValue: $0) } ?? .pencil)   // through Tricks, so the screen shows its tricks
    }
}
