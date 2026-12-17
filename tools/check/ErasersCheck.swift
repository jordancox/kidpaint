// Checks the Eraser and every choice in its row (js/submenus/eraser.js), used through ev_canvas as a finger would, on a
// picture with paint on it. Pictures go to .cache/check/Erasers/. Called from main.swift when Groups/Erasers is built.
//
// The timed ones (dynamite, doorbell, letters, fade) are caught mid-animation by what has been drawn, not by the clock:
// Claude's shell on the mini runs in the background, where macOS stretches every timer (a 20 ms one fires every
// 50-150 ms), so only "no sooner than" is checked for timing. On the iPad the timers run on time.
import CoreGraphics
import Foundation

/// A red box and two thick blue pencil lines: something for the erasers to erase.
private func paintPicture() {
    KP.Current.tool = KP.Tools.Square
    pick(KP.Submenu.square, "Solid")
    KP.Current.color = KP.Colors.currentPalette()[7]
    stroke([(100, 100), (500, 400)])
    KP.Current.tool = KP.Tools.Pencil
    pick(KP.Submenu.pencil, "Solid")
    KP.Tools.Pencil.size = 25
    KP.Current.color = KP.Colors.currentPalette()[17]
    stroke([(60, 480), (300, 560), (560, 470), (800, 600), (1040, 500)])
    stroke([(650, 80), (1000, 420)])
}

/// Runs the clock, one pass at a time, until `cond` holds or `limit` seconds pass, so a picture can be taken just
/// after the timer that made it true. True if it came true.
private func waitFor(_ limit: Double, _ cond: () -> Bool) -> Bool {
    let end = Date().addingTimeInterval(limit)
    while !cond() && Date() < end { RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.002)) }
    return cond()
}

/// Runs the clock until no timer is left, or `limit` seconds pass. True if they all finished.
private func waitForTimers(_ limit: Double) -> Bool { waitFor(limit) { JS.pending == 0 } }

private func blank(_ c: Canvas2D) -> Bool { c.snapshot().allSatisfy { $0 == 0 } }

/// How many pixels of the whole canvas are see-through.
private func clearPixels(_ c: Canvas2D) -> Int {
    let d = c.getImageData(0, 0, c.width, c.height).data
    var n = 0
    var i = 3
    while i < d.count { if d[i] == 0 { n += 1 }; i += 4 }
    return n
}

private func tap(_ x: Double, _ y: Double) {
    ev_canvas(ev("mousedown", x, y))
    ev_canvas(ev("mouseup", x, y))
}

private func isRed(_ p: (Int, Int, Int, Int)) -> Bool { p.0 > 200 && p.1 < 40 && p.2 < 40 && p.3 == 255 }

/// After an eraser that clears the page: every timer done, every layer blank, and Undo brings the picture back
/// (and a second Undo swaps the blank page back, as the Undo Guy does).
private func checkClearedAndUndo(_ what: String, picture: Data) {
    check(waitForTimers(30), "\(what): every timer finished (\(JS.pending) left)")
    check(KP.Display.undoOn, "\(what): undo is on again")
    for (name, l) in [("main", KP.Display.main_canvas), ("bnim", KP.Display.bnimCanvas), ("anim", KP.Display.animCanvas),
                      ("preview", KP.Display.previewCanvas), ("tmp", KP.Display.canvas)] {
        check(blank(l), "\(what): \(name) layer blank afterwards")
    }
    KP.Display.undo(true)
    check(KP.Display.main_canvas.snapshot() == picture, "\(what): undo brings the picture back")
    KP.Display.undo(true)
    check(blank(KP.Display.main_canvas), "\(what): undo again gives the blank page back")
}

func checkErasers() {
    let menu = KP.Submenu.eraser
    let heardBefore = ears.heard.count
    func heard(_ part: String) -> Bool { ears.heard.dropFirst(heardBefore).contains { $0.contains(part) } }
    func heardCount(_ part: String) -> Int { ears.heard.dropFirst(heardBefore).filter { $0.contains(part) }.count }
    let allPictures = KP.Tools.EraserHiddenPicture.hiddenPictures

    // The row: twelve choices, every picture loads.
    check(menu.count == 12, "eraser row has 12 choices (got \(menu.count))")
    for it in menu { if case .img(let p) = it.icon { check(KPImage.named(p).width > 0, "menu picture \(p) loads") } }
    save(strip(menu), "menu-eraser")

    // 1. The four plain erasers, one stroke each across the box: (choice, y, rows erased below y, first row kept).
    paintPicture()
    var picture = KP.Display.main_canvas.snapshot()
    let plain: [(Int, Double, Int, Int)] = [(0, 200, 9, 12), (1, 250, 8, 12), (2, 300, 4, 7), (3, 350, 0, 3)]
    for (i, y, inside, outside) in plain {
        menu[i].handler(false)
        let what = "\(menu[i].name) (choice \(i + 1))"
        check(KP.Current.tool === KP.Tools.Eraser, "\(what) picks the eraser")
        stroke([(150, y), (450, y)])
        let main = KP.Display.main_canvas
        check(pixel(main, 300, Int(y)).3 == 0, "\(what) erased under the stroke")
        check(pixel(main, 300, Int(y) + inside).3 == 0, "\(what) erased \(inside) px below the stroke")
        check(isRed(pixel(main, 300, Int(y) + outside)), "\(what) kept paint \(outside) px below the stroke")
        check(isRed(pixel(main, 120, Int(y))), "\(what) kept paint before the stroke's start")
        check(blank(KP.Display.canvas), "\(what) left the scratch layer clear")
    }
    save(screen(), "1-eraser-sizes")
    let erased = KP.Display.main_canvas.snapshot()
    KP.Display.undo(true)
    check(isRed(pixel(KP.Display.main_canvas, 300, 350)), "undo brings back what the last eraser stroke took")
    check(pixel(KP.Display.main_canvas, 300, 300).3 == 0, "undo only takes back the last stroke")
    KP.Display.undo(true)
    check(KP.Display.main_canvas.snapshot() == erased, "undo twice swaps back")

    // 2. The dynamite (Firecracker): fifteen rings laid on with "difference", then a blank page.
    fresh(); paintPicture(); picture = KP.Display.main_canvas.snapshot()
    pick(menu, "Firecracker")
    check(KP.Current.tool === KP.Tools.Tnt, "Firecracker picks the dynamite")
    let t0 = Date()
    tap(300, 250)
    check(heard("kidpix-tool-eraser-tnt-explosion"), "dynamite goes bang")
    check(!KP.Display.undoOn, "undo is paused while the dynamite goes off")
    let yellow = (255, 255, 0, 255), red = (255, 0, 0, 255), green = (0, 255, 0, 255), black = (0, 0, 0, 255)
    // After three rings (radius 50, 100, 150) on the red box: yellow where all three cover (red, yellow, red,
    // yellow), red where two do, yellow where only the third does.
    check(waitFor(10) { pixel(KP.Display.main_canvas, 425, 250) == yellow }, "dynamite's third ring arrives")
    let rings = [pixel(KP.Display.main_canvas, 300, 250), pixel(KP.Display.main_canvas, 375, 250), pixel(KP.Display.main_canvas, 425, 250)]
    save(screen(), "2-tnt-a-3-rings")
    check(rings[0] == yellow && rings[1] == red && rings[2] == yellow, "dynamite's three rings: yellow, red, yellow (got \(rings))")
    // After eight (radius 400): green on the white page where only the eighth covers, black where the 7th and 8th do.
    check(waitFor(10) { pixel(KP.Display.main_canvas, 675, 250) == green }, "dynamite's eighth ring arrives")
    let ring8 = pixel(KP.Display.main_canvas, 630, 250)
    save(screen(), "2-tnt-b-8-rings")
    check(ring8 == black, "dynamite's 7th and 8th rings make black on the white page (got \(ring8))")
    check(waitForTimers(20), "dynamite's timer finished")
    let took = Date().timeIntervalSince(t0)
    check(took >= 14 * 0.175 - 0.02, String(format: "dynamite lasts at least 14 × 175 ms (took %.2f s)", took))
    print(String(format: "dynamite took %.2f s (2.45 s on time)", took))
    save(screen(), "2-tnt-c-end")
    checkClearedAndUndo("dynamite", picture: picture)

    // The hidden feature: Meta held stops the dynamite after its first ring and leaves the picture.
    fresh(); paintPicture(); picture = KP.Display.main_canvas.snapshot()
    pick(menu, "Firecracker")
    KP.Current.modifiedMeta = true
    tap(300, 250)
    KP.Current.modifiedMeta = false
    check(JS.pending == 0, "dynamite with Meta stops after one ring")
    check(KP.Display.undoOn, "dynamite with Meta turns undo back on")
    check(pixel(KP.Display.main_canvas, 300, 250) == yellow, "dynamite with Meta leaves one ring on the picture")
    KP.Display.undo(true)
    check(KP.Display.main_canvas.snapshot() == picture, "undo takes back the one ring")

    // 3. Hidden Pictures: rubbing shows a big picture from behind (the fox here, so it can be compared).
    fresh(); paintPicture(); picture = KP.Display.main_canvas.snapshot()
    KP.Tools.EraserHiddenPicture.hiddenPictures = ["img/kp-h-fox.png"]
    pick(menu, "Hidden Pictures")
    KP.Tools.EraserHiddenPicture.hiddenPictures = allPictures
    check(KP.Current.tool === KP.Tools.EraserHiddenPicture, "Hidden Pictures picks its tool")
    check(KP.Tools.EraserHiddenPicture.hiddenPattern != nil, "Hidden Pictures has its picture ready")
    var rub: [(Double, Double)] = []
    for i in 0...8 { rub.append((300 + Double(i % 2) * 500, 120 + Double(i) * 60)) }
    let r0 = Date()
    stroke(rub)
    let moves = zip(rub, rub.dropFirst()).reduce(0) { $0 + max(1, Int(hypot($1.1.0 - $1.0.0, $1.1.1 - $1.0.1) / 6)) }
    print(String(format: "hidden pictures: %.2f ms a move", Date().timeIntervalSince(r0) * 1000 / Double(moves)))
    save(screen(), "3-hidden-pictures")
    let inBox = pixel(KP.Display.main_canvas, 300, 120)
    check(inBox.3 == 255 && !isRed(inBox), "Hidden Pictures covered the box where it rubbed (got \(inBox))")
    check(isRed(pixel(KP.Display.main_canvas, 120, 380)), "Hidden Pictures kept the box where it didn't rub")
    check(pixel(KP.Display.main_canvas, 30, 30).3 == 0, "Hidden Pictures left the rest of the page alone")
    check(blank(KP.Display.canvas), "Hidden Pictures left the scratch layer clear")
    // The pattern is the whole page: white, with the picture twice its size in the middle; some of the rub is black.
    let rubbed = KP.Display.main_canvas.getImageData(300, 100, 500, 500).data
    var dark = 0
    var i = 0
    while i < rubbed.count { if rubbed[i + 3] == 255 && rubbed[i] < 60 && rubbed[i + 1] < 60 && rubbed[i + 2] < 60 { dark += 1 }; i += 4 }
    check(dark > 200, "Hidden Pictures shows the picture's black lines (\(dark) px)")
    KP.Display.undo(true)
    check(KP.Display.main_canvas.snapshot() == picture, "undo takes back the hidden picture")

    // 4. White Circles: circles anywhere, one pixel bigger each move, cut out of the picture on lifting.
    fresh(); paintPicture(); picture = KP.Display.main_canvas.snapshot()
    pick(menu, "White Circles")
    check(KP.Tools.EraserWhiteCircles.size == 25, "White Circles starts at 25")
    let holesBefore = clearPixels(KP.Display.main_canvas)
    ev_canvas(ev("mousedown", 300, 250))
    for k in 1...30 { ev_canvas(ev("mousemove", 300 + Double(k) * 6, 250)) }
    save(screen(), "4-white-circles-a-down")
    check(clearPixels(KP.Display.canvas) < W * H, "White Circles drew circles on the scratch layer")
    ev_canvas(ev("mouseup", 480, 250))
    check(KP.Tools.EraserWhiteCircles.size == 25 + 32, "White Circles grew one pixel a move (got \(KP.Tools.EraserWhiteCircles.size))")
    check(clearPixels(KP.Display.main_canvas) > holesBefore, "White Circles cut holes in the picture")
    check(blank(KP.Display.canvas), "White Circles left the scratch layer clear")
    check(heard("bubble-pop"), "White Circles pops bubbles")
    save(screen(), "4-white-circles-b-up")
    KP.Display.undo(true)
    check(KP.Display.main_canvas.snapshot() == picture, "undo takes back the white circles")

    // 5. Slip-Sliding Away (the doorbell): the picture opens like two doors onto a hidden picture, which opens too.
    // (The test player says the ding-dong has ended at once, so the doors start at the tap.)
    fresh(); paintPicture(); picture = KP.Display.main_canvas.snapshot()
    pick(menu, "Slip-Sliding Away")
    check(KP.Current.tool === KP.Tools.Doorbell, "Slip-Sliding Away picks the doorbell")
    KP.Tools.EraserHiddenPicture.hiddenPictures = ["img/kp-h-fox.png"]
    let faces = KP.Tools.Doorbell.centerGraphic
    KP.Tools.Doorbell.centerGraphic = [faces[0]]
    let d0 = Date()
    tap(300, 250)
    KP.Tools.EraserHiddenPicture.hiddenPictures = allPictures
    KP.Tools.Doorbell.centerGraphic = faces
    check(heard("kidpix-eraser-doorbell-ding-dong"), "doorbell rings")
    check(heard("kidpix-eraser-doorbell-door-creak"), "doors creak")
    check(blank(KP.Display.main_canvas), "doorbell clears the picture underneath at once")
    save(screen(), "5-doorbell-a-start")
    let step = (Double(W) / 2) / 107
    check(isRed(pixel(KP.Display.animCanvas, 300 - Int(step), 250)), "left door carries the box, one step left")
    check(pixel(KP.Display.animCanvas, W / 2, 250).3 == 0, "the doors part in the middle")
    // Halfway: each door has moved about 270 px.
    check(waitFor(30) { pixel(KP.Display.animCanvas, W / 2 - 270, 250).3 == 0 }, "doors open halfway")
    save(screen(), "5-doorbell-b-half-open")
    // Behind the doors: the hidden picture in negative (its white page turned black), the face in the middle.
    check(pixel(KP.Display.bnimCanvas, 3, 3) == black, "behind the doors, the hidden picture is in negative")
    // The second doors, halfway too.
    check(waitFor(30) { heard("wwoooowwww") && pixel(KP.Display.animCanvas, W / 2 - 270, 250).3 == 0 }, "second doors open halfway")
    save(screen(), "5-doorbell-c-second-doors")
    check(blank(KP.Display.bnimCanvas), "the hidden picture moved to the second doors")
    check(waitForTimers(30), "doorbell's timers finished")
    let dt = Date().timeIntervalSince(d0)
    check(dt >= (106 + 66) * 0.020 - 0.02, String(format: "doorbell's doors take at least 172 × 20 ms (took %.2f s)", dt))
    print(String(format: "doorbell took %.2f s (3.44 s on time)", dt))
    save(screen(), "5-doorbell-d-end")
    checkClearedAndUndo("doorbell", picture: picture)

    // 6. #$%!*!!: letters rain while the finger is down; lifting clears the page.
    fresh(); paintPicture(); picture = KP.Display.main_canvas.snapshot()
    pick(menu, "#$%!*!!")
    check(KP.Current.tool === KP.Tools.EraserLetters, "#$%!*!! picks the letters")
    let shadow = "electric-mixer-shadow-boxes", before = heardCount(shadow)
    ev_canvas(ev("mousedown", 300, 250))
    check(waitFor(20) { heardCount(shadow) - before >= 30 }, "30 letters fall while the finger is down")
    save(screen(), "6-letters-a-30-held")
    let covered = W * H - clearPixels(KP.Display.animCanvas)
    check(covered > W * H / 10, "letters covered part of the page (\(covered) px)")
    ev_canvas(ev("mouseup", 300, 250))
    checkClearedAndUndo("letters", picture: picture)

    // 7. Fade Away: white screens a quarter at a time, then a blank page.
    fresh(); paintPicture(); picture = KP.Display.main_canvas.snapshot()
    pick(menu, "Fade Away")
    check(KP.Current.tool === KP.Tools.EraserFadeAway, "Fade Away picks its tool")
    let f0 = Date()
    tap(300, 250)
    let white = (255, 255, 255, 255)
    check(waitFor(10) { pixel(KP.Display.canvas, 0, 0) == white }, "Fade Away's first screen comes")
    save(screen(), "7-fade-a-quarter")
    let quarter = W * H - clearPixels(KP.Display.canvas)
    check(quarter == (W / 2) * (H / 2), "Fade Away's first screen whitens one pixel in four (\(quarter) of \(W * H))")
    check(pixel(KP.Display.canvas, 1, 0).3 == 0 && pixel(KP.Display.canvas, 0, 1).3 == 0, "Fade Away's first screen is every other pixel")
    check(waitFor(10) { pixel(KP.Display.canvas, 0, 1) == white }, "Fade Away's second screens come")
    save(screen(), "7-fade-b-three-quarters")
    check(W * H - clearPixels(KP.Display.canvas) == 3 * quarter, "Fade Away's second step whitens three in four")
    // The last screen (at 1.9 s) is only 0.1 s before the page clears; when the stretched timers fire together, the
    // all-white moment can't be caught, and its second clunk shows it came.
    if waitFor(10, { pixel(KP.Display.canvas, 1, 0) == white || JS.pending == 0 }), JS.pending > 0 {
        check(clearPixels(KP.Display.canvas) == 0, "Fade Away's last screen whitens all")
    }
    check(waitForTimers(10), "Fade Away's timers finished")
    check(heardCount("eraser-tool-fade-2") == 1 && heardCount("electric-mixer-pip-drum-crash") == 2,
          "Fade Away goes clunk, fade, clunk")
    check(Date().timeIntervalSince(f0) >= 1.98, "Fade Away clears no sooner than 2 s")
    checkClearedAndUndo("fade away", picture: picture)

    // 8. Black Hole and Count Down: not built in Kid Pix; the eraser as it was, and a chord.
    for name in ["Black Hole", "Count Down"] {
        fresh(); paintPicture()
        let n = ears.heard.count
        KP.Current.tool = KP.Tools.Pencil
        pick(menu, name)
        check(KP.Current.tool === KP.Tools.Eraser, "\(name) gives the eraser")
        check(ears.heard.dropFirst(n).contains { $0.hasSuffix("chord.wav.mp3") }, "\(name) plays the 'not built' chord")
        stroke([(150, 200), (450, 200)])
        check(pixel(KP.Display.main_canvas, 300, 200).3 == 0, "\(name)'s eraser erases")
    }

    check(JS.pending == 0, "no eraser timers left running")
}
