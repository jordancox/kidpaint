// The main column of buttons and the screenshot demo (Groups/Main), with every group built. Each of the thirteen
// buttons is pressed as the iPad screen presses it, and the row of choices it shows is drawn icon by icon, as the
// screen draws it; then the demo the cloud screenshots use (-demo YES -tool X) runs with each tool. All are timed: a
// press over 0.3 s, or a demo over 1 s, fails, because on the iPad the screen would freeze that long.
import Foundation

func checkMain() {
    KP.Submenu.registerAll()
    var saved = 0
    KP.MainBar.onSave = { _ in saved += 1 }

    var slowest = (name: "", s: 0.0)
    for b in MainButton.allCases {
        let t0 = Date()
        KP.MainBar.press(b)
        let shown = KP.Submenu.shown
        let row = KP.Submenu.menus[shown]?() ?? []
        if !row.isEmpty { save(strip(row), "main-\(b.rawValue)-row") }
        let s = Date().timeIntervalSince(t0)
        if s > slowest.s { slowest = (b.rawValue, s) }
        check(s < 0.3, String(format: "main button %@ answers in %.0f ms", b.rawValue, s * 1000))
        check(KPImage.named(b.image).width > 0, "main button picture \(b.image) loads")
        if b != .save && b != .undo && b != .jumble {
            check(!shown.isEmpty, "main button \(b.rawValue) shows a row of choices")
        }
    }
    check(saved == 1, "the save button hands the picture to the screen once")
    print(String(format: "main: slowest button %@, %.0f ms", slowest.name, slowest.s * 1000))

    // The demo the cloud screenshots draw, with each tool they show.
    for tool in ["pencil", "brush", "jumble", "eraser", "stamp", "alphabet", "truck"] {
        fresh()
        KP.Submenu.registerAll()
        let t0 = Date()
        KidPixDemo.run(tool: tool)
        let s = Date().timeIntervalSince(t0)
        check(s < 1, String(format: "demo with %@ draws in %.0f ms", tool, s * 1000))
        let deadline = Date().addingTimeInterval(5)
        while JS.pending > 0 && Date() < deadline { wait(0.05) }
        check(JS.pending == 0, "demo with \(tool): no timers left running")
        save(KP.Display.main_canvas, "demo-\(tool)")
        print(String(format: "main: demo with %@, %.0f ms", tool, s * 1000))
    }
}
