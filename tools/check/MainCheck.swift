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

// The tricks (Groups/Main/Tricks.swift), the iPad's stand-in for the keyboard: each tool's buttons, each a picture.
// Every switch must change what its tool draws (a button that does nothing is worse than none), a trick must not
// outlive its tool, and Save and Undo must not read a trick as a key.
func checkTricks() {
    KP.Submenu.registerAll()
    func settle() {
        let deadline = Date().addingTimeInterval(3)
        while JS.pending > 0 && Date() < deadline { wait(0.05) }
    }
    /// What one gesture leaves on the screen with a tool, with these tricks on.
    func drawn(_ m: MainButton, _ on: [Trick], setup: () -> Void = {}, _ gesture: () -> Void) -> Data {
        fresh()
        Tricks.press(m)
        setup()
        for t in on { Tricks.tap(t) }
        gesture()
        settle()
        return screen().snapshot()
    }
    let drag = { stroke([(150, 150), (420, 230)]) }
    let squiggle = { stroke(wave(x0: 150, y: 300, w: 500)) }
    let tap = { stroke([(300, 300)]) }
    let blackPage = {
        KP.Display.main_canvas.fillStyle = "black"
        KP.Display.main_canvas.fillRect(0, 0, Double(W), Double(H))
    }
    let twoBoxes = {
        let c = KP.Display.main_canvas
        c.strokeStyle = "black"; c.lineWidth = 4
        c.strokeRect(100, 100, 200, 200); c.strokeRect(500, 100, 200, 200)
    }
    let letterR = { KP.Tools.Stamp.stamp = "R" }
    let sticker = { Tricks.tap(.stickers); KP.Submenu.stickers[0].handler(false) }
    let cases: [(MainButton, Trick, () -> Void, () -> Void)] = [
        (.pencil, .fade, {}, squiggle), (.line, .straight, {}, drag), (.square, .square, {}, drag),
        (.circle, .circle, {}, drag), (.circle, .middle, {}, drag), (.brush, .bigger, {}, squiggle),
        (.eraser, .bigger, blackPage, squiggle), (.flood, .everywhere, twoBoxes, { stroke([(200, 200)]) }),
        (.alphabet, .bigger, letterR, tap), (.alphabet, .flip, letterR, tap), (.alphabet, .upsideDown, letterR, tap),
        (.stamp, .giant, {}, tap), (.stamp, .flip, {}, tap), (.stamp, .upsideDown, {}, tap),
        (.stamp, .flip, sticker, tap), (.stamp, .upsideDown, sticker, tap),
    ]
    var covered = Set<Trick>()
    for (m, t, setup, gesture) in cases {
        let plain = drawn(m, [], setup: setup, gesture)
        let tricked = drawn(m, [t], setup: setup, gesture)
        check(Tricks.list().contains(t), "the \(m.rawValue) tool shows the \(t.rawValue) button")
        check(plain != tricked, "the \(t.rawValue) button changes what the \(m.rawValue) tool draws")
        covered.insert(t)
    }
    check(covered.union([.stickers]) == Set(Trick.allCases), "every trick is tried")

    // The sticker button shows the sticker sheet, and a sticker drops the size trick it can't do.
    fresh(); Tricks.press(.stamp); Tricks.tap(.giant)
    check(KP.Current.modifiedCtrl, "giant holds down Ctrl")
    Tricks.tap(.stickers)
    check(KP.Submenu.shown == "stickers", "the stickers button shows the sticker sheet")
    KP.Submenu.stickers[0].handler(false); Tricks.apply()
    check(!Tricks.list().contains(.giant) && !KP.Current.modifiedCtrl, "a sticker has no giant button, and Ctrl lets go")

    // A trick lasts while its tool is chosen, even when a menu lets go of the keys, and ends with the tool.
    fresh(); Tricks.press(.stamp); Tricks.tap(.upsideDown)
    show_generic_submenu("sprites")                     // a menu change runs reset_ranges, which lets go of Meta
    Tricks.apply()                                      // what the screen does after every button
    check(KP.Current.modifiedMeta, "upside down stays on after the stamp row changes")
    Tricks.press(.line)
    check(Tricks.on.isEmpty && !KP.Current.modifiedMeta && !KP.Current.modified, "picking another tool lets go of the tricks")
    Tricks.press(.circle); Tricks.tap(.circle); Tricks.tap(.middle)
    check(Tricks.on == [.middle], "perfect circle and from the middle don't stay on together")

    // Save and Undo with a trick on: no keys down while they run (Alt trims the saved picture), the trick back after.
    fresh(); Tricks.press(.stamp); Tricks.tap(.flip); tap(); settle()
    var savedWidth = 0
    KP.MainBar.onSave = { c in savedWidth = c.width }
    Tricks.press(.save)
    check(savedWidth == W, "save with flip on saves the whole picture (\(savedWidth) wide)")
    check(Tricks.on == [.flip] && KP.Current.modifiedAlt, "flip is still on after saving")
    Tricks.press(.undo)
    check(Tricks.on == [.flip] && KP.Current.modifiedAlt, "flip is still on after undo")

    // The pictures: one row per tool, as the buttons show them, to look at in tricks.png.
    let rows: [(MainButton, () -> Void)] = [(.pencil, {}), (.line, {}), (.square, {}), (.circle, {}), (.brush, {}),
                                            (.flood, {}), (.alphabet, letterR), (.stamp, {}), (.stamp, sticker)]
    let sheet = Canvas2D(4 * 100, rows.count * 110)
    sheet.fillStyle = "rgb(239, 239, 239)"
    sheet.fillRect(0, 0, Double(sheet.width), Double(sheet.height))
    for (r, (m, setup)) in rows.enumerated() {
        fresh(); Tricks.press(m); setup(); Tricks.apply()
        for (i, t) in Tricks.list().enumerated() {
            guard let img = Tricks.picture(t, scale: 2) else { check(false, "picture of \(t.rawValue)"); continue }
            let one = Canvas2D(img.width, img.height)
            one.drawImage(KPImage(img), 0, 0)
            let alpha = one.getImageData(0, 0, img.width, img.height).data.enumerated().filter { $0.offset % 4 == 3 && $0.element > 0 }.count
            check(alpha > img.width * img.height / 50, "the \(t.rawValue) picture for \(m.rawValue) has something in it")
            sheet.strokeStyle = "rgb(118, 118, 118)"
            sheet.strokeRect(Double(i * 100) + 0.5, Double(r * 110) + 0.5, 99, 109)
            sheet.drawImage(KPImage(img), Double(i * 100 + 4), Double(r * 110 + 9))
        }
    }
    save(sheet, "tricks")
    fresh()
}
