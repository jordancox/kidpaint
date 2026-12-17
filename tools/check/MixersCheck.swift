// The Electric Mixer's checks (Groups/Mixers): draws a colourful picture with the core's tools, then uses every
// choice in KP.Submenu.jumble on a fresh copy of it, through ev_canvas as a finger would, and every whole-picture
// effect no button reaches. Each result is saved to .cache/check/Mixers/<name>.png under the same name as the
// reference picture from the real JS Kid Pix (tools/ref/steps/Mixers/<name>.json → .cache/ref/Mixers/<name>.png).
// Checked by machine: the picture changed (or, for the choices Kid Pix never finished, didn't), undo brings it back,
// timers finish, every menu picture loads, and a few pixels each effect must get right. Each whole-picture effect's
// moves are timed; over 100 ms a frame is flagged.
import CoreGraphics
import Foundation


/// The test picture: four filled boxes, three filled circles and two pencil lines (the same steps as the reference's).
fileprivate func mixersPicture() {
    let pal = KP.Colors.currentPalette()
    KP.Current.tool = KP.Tools.Square
    KP.Tools.Square.texture = { _, _ in KP.Textures.Solid(KP.Current.color) }
    for (c, a, b) in [(7, (60.0, 60.0), (400.0, 300.0)), (17, (300, 200), (700, 500)), (9, (650, 80), (1000, 350)),
                      (13, (100, 420), (380, 680))] {
        KP.Current.color = pal[c]
        stroke([a, b])
    }
    KP.Current.tool = KP.Tools.Circle
    KP.Tools.Circle.texture = { _, _ in KP.Textures.Solid(KP.Current.color) }
    for (c, a, b) in [(23, (720.0, 400.0), (940.0, 620.0)), (29, (450, 40), (610, 200)), (19, (860, 560), (1060, 720))] {
        KP.Current.color = pal[c]
        stroke([a, b])
    }
    KP.Current.tool = KP.Tools.Pencil
    KP.Tools.Pencil.texture = { color in KP.Textures.Solid(color) }
    KP.Tools.Pencil.size = 25
    KP.Current.color = pal[0]
    stroke(wave(x0: 40, y: 380, w: 1000))
    KP.Tools.Pencil.size = 13
    KP.Current.color = pal[21]
    stroke(wave(x0: 420, y: 660, w: 400))
}

/// stroke(), with each move through ev_canvas timed: how long the slowest and the average took, in ms.
fileprivate func timedStroke(_ a: (Double, Double), _ b: (Double, Double)) -> (max: Double, mean: Double, n: Int) {
    var times: [Double] = []
    func timed(_ e: Ev) {
        let t0 = Date()
        ev_canvas(e)
        times.append(Date().timeIntervalSince(t0) * 1000)
    }
    timed(ev("mousedown", a.0, a.1))
    let steps = max(1, Int(hypot(b.0 - a.0, b.1 - a.1) / 6))
    for s in 1...steps {
        let t = Double(s) / Double(steps)
        timed(ev("mousemove", a.0 + (b.0 - a.0) * t, a.1 + (b.1 - a.1) * t))
    }
    ev_canvas(ev("mouseup", b.0, b.1))
    return (times.max() ?? 0, times.reduce(0, +) / Double(max(1, times.count)), times.count)
}

/// Runs the clock until no timer is left, or `limit` seconds; true if they all finished.
fileprivate func waitForTimers(_ limit: Double) -> Bool {
    let end = Date().addingTimeInterval(limit)
    while JS.pending > 0 && Date() < end { wait(0.02) }
    return JS.pending == 0
}

fileprivate func rows(_ c: Canvas2D, _ y: Int) -> [UInt8] { c.getImageData(0, y, c.width, 1).data }

/// Two rows of pixels the same, but for a step or two where a half-see-through edge pixel went round the
/// unpremultiply-premultiply trip (getImageData, then putImageData), which loses a little, on the web too.
fileprivate func sameRow(_ a: [UInt8], _ b: [UInt8]) -> Bool {
    a.count == b.count && zip(a, b).allSatisfy { abs(Int($0) - Int($1)) <= 3 }
}

func checkMixers() {
    let started = Date()
    let main = KP.Display.main_canvas
    mixersPicture()
    let base = main.snapshot()
    save(screen(), "picture")
    check(pixel(main, 100, 100) == (255, 0, 0, 255), "test picture: red box at (100, 100) (got \(pixel(main, 100, 100)))")

    let menu = KP.Submenu.jumble
    check(menu.count == 15, "the Electric Mixer has 15 choices (got \(menu.count))")
    for it in menu {
        if case .img(let p) = it.icon { check(KPImage.named(p).width > 0, "menu picture \(p) loads") }
    }
    save(strip(menu), "menu-jumble")
    for p in KP.Tools.WackyMixerPattern.patternImages {
        check(KPImage.named(p).width == 8, "pattern \(p) loads, 8 px wide")
    }

    var slow: [String] = []
    /// A fresh copy of the test picture, nothing else on any layer, and the choice picked.
    func begin(_ choice: String?) {
        for l in KP.Display.layers {
            l.clearRect(0, 0, Double(W), Double(H))
            l.globalAlpha = 1
            l.globalCompositeOperation = "source-over"
        }
        main.restore(snapshot: base)
        KP.Display.undoData = nil
        init_kiddo_defaults()
        if let choice { pick(menu, choice) }
    }
    /// Saves what the screen shows; checks the timers ended, the picture changed (or not) and undo brings it back.
    func finish(_ name: String, changed: Bool = true, timers: Double = 3) {
        check(waitForTimers(timers), "\(name): every timer finished (\(JS.pending) left)")
        save(screen(), name)
        check(pixel(KP.Display.context, 0, 0).3 == 0 && KP.Display.context.snapshot().allSatisfy { $0 == 0 },
              "\(name): the scratch layer is empty afterwards")
        if changed {
            check(main.snapshot() != base, "\(name) changed the picture")
            KP.Display.undo(true)
            check(main.snapshot() == base, "\(name): undo brings the picture back")
        } else {
            check(main.snapshot() == base, "\(name) left the picture alone")
        }
    }
    func tap(_ x: Double, _ y: Double) {
        ev_canvas(ev("mousedown", x, y))
        ev_canvas(ev("mouseup", x, y))
    }
    func hold(_ x: Double, _ y: Double, _ seconds: Double) {
        ev_canvas(ev("mousedown", x, y))
        wait(seconds)
        ev_canvas(ev("mouseup", x, y))
    }

    // Invert: inverted at once underneath, the old picture sliding apart on top for 1.4 s.
    begin("Invert")
    check(KP.Current.tool === KP.Tools.ElectricMixerInvert, "Invert picks the inverter")
    tap(500, 300)
    check(pixel(main, 100, 100) == (0, 255, 255, 255), "Invert: the red box is cyan underneath (got \(pixel(main, 100, 100)))")
    check(pixel(main, 1080, 20) == (255, 255, 255, 255), "Invert: the bare page turns white (got \(pixel(main, 1080, 20)))")
    check(JS.pending == 1, "Invert: the slide is running")
    wait(0.5)
    save(screen(), "invert-mid")
    check(pixel(KP.Display.animCanvas, 10, 100).3 == 255, "Invert: the old picture's left half is still on top half way")
    // (On the Mac mini the checks' timers fire about every 70-100 ms, not every 20 ms, so the 70 frames take seconds.)
    finish("invert", timers: 12)
    check(pixel(KP.Display.animCanvas, 10, 100).3 == 0 && pixel(KP.Display.animCanvas, 1080, 100).3 == 0,
          "Invert: the sliding halves are gone at the end")

    // Raindrops: drops of random colours while the finger is down.
    begin("Raindrops")
    check(KP.Current.tool === KP.Tools.AnimBrush, "Raindrops picks the animated brush")
    let heardBefore = ears.heard.count
    hold(500, 300, 1.0) // (about as many drops as half a second gives on the web: the checks' timers run slow)
    check(ears.heard.count - heardBefore >= 3, "Raindrops: a bubble pop for each drop (\(ears.heard.count - heardBefore))")
    finish("raindrops")

    // Checkerboard: big squares, every other one inverted.
    begin("Checkerboard")
    tap(500, 300)
    check(pixel(main, 70, 70) == (255, 0, 0, 255), "Checkerboard: a black square leaves the red alone (got \(pixel(main, 70, 70)))")
    check(pixel(main, 100, 70) == (0, 255, 255, 255), "Checkerboard: a white square inverts the red (got \(pixel(main, 100, 70)))")
    finish("checkerboard")

    // Wallpaper: a third of the picture from the finger, tiled three by three, jiggled.
    begin("Wallpaper")
    hold(200, 150, 0.3)
    check(pixel(main, 0, 0).3 == 0, "Wallpaper: the jiggle leaves the top-left pixel bare")
    let tileFrom = pixel(KP.Display.main_canvas, 104, 104)
    let src = Canvas2D(W, H)
    src.restore(snapshot: base)
    let near = (1...3).contains { j in pixel(src, 200 + 104 - j, 150 + 104 - j) == tileFrom }
    check(near, "Wallpaper: the first tile shows the picture from under the finger")
    finish("wallpaper")

    // Venetian Blinds: the picture's ten strips shuffled.
    begin("Venetian Blinds")
    hold(500, 300, 0.35)
    let strips = (0..<10).map { Int(73.2 * Double($0)) + 36 }
    var allFound = true
    for y in strips {
        let got = rows(main, y)
        if !strips.contains(where: { sameRow(rows(src, $0), got) }) { allFound = false }
    }
    check(allFound, "Venetian Blinds: every strip is one of the picture's strips")
    finish("venetian")

    // The choices Kid Pix never made: a chord, and nothing else.
    for name in ["The Outliner", "Zoom In", "Broken Glass", "The Highlighter", "Wrap Around"] {
        begin(nil)
        KP.Current.tool = KP.Tools.Pencil
        let before = ears.heard.count
        pick(menu, name)
        check(ears.heard.count == before + 1 && ears.heard.last == "sndmp3/chord.wav.mp3", "\(name) plays the not-made-yet chord")
        check(KP.Current.tool === KP.Tools.Pencil, "\(name) leaves the tool as it was")
        finish("unmade-\(name)", changed: false)
    }

    // Shadow Boxes: pieces of the picture copied about, framed in the colour, with shadows.
    begin("Shadow Boxes")
    KP.Current.color = KP.Colors.currentPalette()[7]
    hold(500, 300, 0.5)
    finish("shadowboxes")

    // Picture In A Picture: a fifth-size copy, put down with the next tap; then back to this tool.
    begin("Picture In A Picture")
    tap(100, 100)
    check(KP.Current.tool === KP.Tools.Placer, "Picture In A Picture hands over to the Placer")
    check(KP.Tools.Placer.image?.width == 218 && KP.Tools.Placer.image?.height == 146,
          "Picture In A Picture: the copy is 218 × 146 (got \(KP.Tools.Placer.image.map { "\($0.width) × \($0.height)" } ?? "none"))")
    tap(700, 500)
    check(KP.Current.tool === KP.Tools.ElectricMixerPip, "Picture In A Picture comes back after the copy is put down")
    // The copy's top left lands at (700 − 109.4, 500 − 109.4) (Kid Pix centres it as if it were square).
    check(pixel(main, 622, 422) == (255, 0, 0, 255), "Picture In A Picture: the small red box is there (got \(pixel(main, 622, 422)))")
    finish("pip")

    // Pattern Maker: one of the 25 patterns over everything.
    begin("Pattern Maker")
    tap(500, 300)
    finish("pattern")

    // The whole-picture effects: Swirl and Pancake Stack from the menu, the main button's Invert, and the rest.
    func effect(_ name: String, _ a: (Double, Double), _ b: (Double, Double)) {
        let t = timedStroke(a, b)
        print(String(format: "mixers: %@ %d frames, %.1f ms on average, %.1f ms the slowest", name, t.n, t.mean, t.max))
        if t.max > 100 { slow.append(String(format: "%@ (%.0f ms)", name, t.max)) }
        check(KP.Tools.WholeCanvasEffect.textureGfx == nil && KP.Tools.WholeCanvasEffect.mainImageData == nil,
              "\(name): the lifted picture is let go")
        finish(name)
    }
    begin("Swirl")
    check(KP.Current.tool === KP.Tools.WholeCanvasEffect && KP.Tools.WholeCanvasEffect.effect == JumbleFx.SWIRL, "Swirl picks the swirl")
    effect("swirl", (450, 350), (600, 250))
    check(pixel(main, 1000, 700) == pixel(src, 1000, 700), "Swirl: outside its circle nothing moves")
    begin("Pancake Stack")
    check(KP.Tools.WholeCanvasEffect.effect == JumbleFx.PANCAKE, "Pancake Stack picks the pancakes")
    effect("pancake", (400, 300), (560, 420))

    let others: [(String, String, (Double, Double), (Double, Double), () -> Void)] = [
        ("fx-invert", JumbleFx.INVERT, (400, 300), (650, 300), {}),
        ("fx-pinch", JumbleFx.PINCH, (500, 350), (600, 350), {}),
        ("fx-bulge", JumbleFx.PINCH, (500, 350), (900, 350), {}),
        ("fx-lensblur", JumbleFx.LENSBLUR, (400, 300), (600, 300), {}),
        ("fx-triblur", JumbleFx.TRIBLUR, (400, 300), (500, 300), {}),
        ("fx-zoom", JumbleFx.ZOOM, (500, 350), (625, 350), {}),
        ("fx-hexagon", JumbleFx.HEXAGON, (500, 350), (700, 350), {}),
        ("fx-ink", JumbleFx.INK, (400, 300), (600, 300), {}),
        ("fx-edge", JumbleFx.EDGE, (400, 300), (450, 300), {}),
        ("fx-pixelate", JumbleFx.PIXELATE, (400, 300), (650, 300), {}),
        ("fx-hue", JumbleFx.HUE, (100, 100), (800, 100), {}),
        ("fx-sat", JumbleFx.SAT, (400, 300), (500, 300), {}),
        ("fx-nightvision", JumbleFx.NIGHTVISION, (400, 300), (500, 300), {}),
        ("fx-sunshine", JumbleFx.SUNSHINE, (400, 300), (500, 300), {}),
        ("fx-dither", JumbleFx.DITHER, (400, 300), (500, 300), {}),
        ("fx-dither-bayer", JumbleFx.DITHER, (400, 300), (500, 300), { KP.Current.modifiedCtrl = true }),
        ("fx-dither-atkinson", JumbleFx.DITHER, (400, 300), (500, 300), { KP.Current.modifiedMeta = true }),
        ("fx-threshold", JumbleFx.THRESHOLD, (400, 300), (500, 300), {}),
    ]
    for (name, fxName, a, b, pre) in others {
        begin(nil)
        // As the Electric Mixer's main button does, with the effect then changed.
        KP.Tools.WholeCanvasEffect.effect = JumbleFx.INVERT
        KP.Current.tool = KP.Tools.WholeCanvasEffect
        KP.Tools.WholeCanvasEffect.effect = fxName
        pre()
        effect(name, a, b)
    }
    begin(nil)
    // Half way (250 px) the main button's invert is a half-strength one: red (255, 0, 0) → (128, 128, 128) or so.
    KP.Tools.WholeCanvasEffect.effect = JumbleFx.INVERT
    KP.Current.tool = KP.Tools.WholeCanvasEffect
    stroke([(400, 300), (650, 300)])
    let half = pixel(main, 100, 100)
    check(abs(half.0 - 128) <= 2 && abs(half.1 - 127) <= 2 && abs(half.2 - 127) <= 2,
          "the main button's invert dragged 250 px is half strength (got \(half))")
    begin(nil)

    if !slow.isEmpty { print("mixers: SLOW (over 100 ms a frame): " + slow.joined(separator: ", ")) }
    print(String(format: "mixers: checked in %.1f s", Date().timeIntervalSince(started)))
}
