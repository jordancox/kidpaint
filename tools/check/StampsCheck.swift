// Checks for the Stamps group: the rubber stamps (every sheet's rows), the stickers, the alphabet (both pages, with
// the switches and sliders) and the Moving Van (every box size, copy, put-down-again, undo), drawn through ev_canvas
// as a finger would. Each scenario saves its picture as <letter>-<name>.png; tools/ref/steps/Stamps/<same name>.json
// does the same in the original JS Kid Pix, for a side-by-side.
import CoreGraphics
import Foundation

private func tap(_ x: Double, _ y: Double) {
    ev_canvas(ev("mousedown", x, y))
    ev_canvas(ev("mouseup", x, y))
}

/// Pixels in a box of a canvas.
private func region(_ c: Canvas2D, _ x: Int, _ y: Int, _ w: Int, _ h: Int) -> ImageData { c.getImageData(x, y, w, h) }

/// How many pixels differ by more than `tol` in any channel (transparent pixels count as equal whatever their colour).
private func differing(_ a: ImageData, _ b: ImageData, tol: Int = 3) -> Int {
    guard a.width == b.width, a.height == b.height else { return Int.max }
    var n = 0
    var i = 0
    while i < a.data.count {
        let aa = Int(a.data[i + 3]), ba = Int(b.data[i + 3])
        if aa == 0 && ba == 0 { i += 4; continue }
        if abs(aa - ba) > tol || abs(Int(a.data[i]) - Int(b.data[i])) > tol || abs(Int(a.data[i + 1]) - Int(b.data[i + 1])) > tol
            || abs(Int(a.data[i + 2]) - Int(b.data[i + 2])) > tol { n += 1 }
        i += 4
    }
    return n
}

private func opaqueCount(_ d: ImageData) -> Int {
    var n = 0
    var i = 3
    while i < d.data.count { if d.data[i] > 0 { n += 1 }; i += 4 }
    return n
}

/// The box around the painted pixels of a canvas inside a search box, in canvas coordinates.
private func bbox(_ c: Canvas2D, _ x: Int, _ y: Int, _ w: Int, _ h: Int) -> (x0: Int, y0: Int, x1: Int, y1: Int)? {
    let d = c.getImageData(x, y, w, h)
    var x0 = Int.max, y0 = Int.max, x1 = Int.min, y1 = Int.min
    for row in 0..<d.height {
        for col in 0..<d.width where d.data[(row * d.width + col) * 4 + 3] > 40 {
            x0 = min(x0, col); x1 = max(x1, col); y0 = min(y0, row); y1 = max(y1, row)
        }
    }
    return x0 == Int.max ? nil : (x0 + x, y0 + y, x1 + x, y1 + y)
}

/// The most common fully opaque colour in a box.
private func mainColour(_ c: Canvas2D, _ x: Int, _ y: Int, _ w: Int, _ h: Int) -> RGBA255? {
    let d = c.getImageData(x, y, w, h)
    var counts: [Int: Int] = [:]
    var i = 0
    while i < d.data.count {
        if d.data[i + 3] == 255 { counts[Int(d.data[i]) << 16 | Int(d.data[i + 1]) << 8 | Int(d.data[i + 2]), default: 0] += 1 }
        i += 4
    }
    guard let best = counts.max(by: { $0.value < $1.value })?.key else { return nil }
    return RGBA255(r: best >> 16, g: (best >> 8) & 255, b: best & 255, a: 255)
}

private func item(_ menu: [MenuItem], _ name: String) -> MenuItem? { menu.first { $0.name == name } }

// What KP.MainBar.press (Groups/Main, not built with KP_ONLY=Stamps) does for these three buttons, as kiddopaint.js's
// listeners do: the click, then the button's own work.
private func press_stamp() { KP.Sounds.mainmenu(); reset_ranges(); stampButton() }
private func press_alphabet() -> [String] { KP.Sounds.mainmenu(); alphabetButton(); return alphabetLetters() }
private func press_truck() { KP.Sounds.mainmenu(); show_generic_submenu("truck"); KP.Current.tool = KP.Tools.Cut }

/// A menu's buttons in a row, each picture drawn as the web page drew it (an image filling a 36-pixel button picture, a
/// sprite cell at 32 pixels, an emoji as text).
private func menuStrip(_ items: [MenuItem], button: Int = 44) -> Canvas2D {
    let c = Canvas2D(button * max(1, items.count), button)
    c.fillStyle = "rgb(240, 240, 240)"
    c.fillRect(0, 0, Double(c.width), Double(button))
    let b = Double(button)
    for (i, it) in items.enumerated() {
        let x = Double(i * button)
        c.strokeStyle = "rgb(160, 160, 160)"
        c.strokeRect(x + 0.5, 0.5, b - 1, b - 1)
        switch it.icon {
        case .img(let p): c.drawImage(KPImage.named(p), x + (b - 36) / 2, (b - 36) / 2, 36, 36)
        case .sprite(let sheet, let col, let row):
            c.imageSmoothingEnabled = false
            c.drawImage(extractSprite(KPImage.named(sheet), 32, col, row, 0), x + (b - 32) / 2, (b - 32) / 2)
        case .emoji(let e):
            c.font = "24px sans-serif"
            c.fillStyle = "black"
            c.fillText(e, x + 8, b - 12)
        default: break
        }
    }
    return c
}

func checkStamps() {
    // This group's rows (Groups/Main's registerAll adds them in the app).
    KP.Submenu.menus["sprites"] = { KP.Submenu.sprites }
    KP.Submenu.menus["stickers"] = { KP.Submenu.stickers }
    KP.Submenu.menus["truck"] = { KP.Submenu.truck }
    let reds = KP.Colors.currentPalette()

    // MARK: A. Rubber stamps: every sprite on eight rows, moving through pages and sheets with the arrows (a long
    // press goes back), each put down twice its size, centred on the finger.
    KP.Sprite.page = 0
    KP.Sprite.sheetPage = 0
    ears.heard.removeAll()
    press_stamp()
    check(KP.Submenu.shown == "sprites", "stamp button shows the sprites row (got \(KP.Submenu.shown))")
    check(KP.Current.tool === KP.Tools.SpritePlacer, "stamp button picks the sprite placer")
    check(KP.Submenu.sprites.count == 16, "sprites row has 14 stamps and two arrows (got \(KP.Submenu.sprites.count))")
    check(ears.heard.first?.contains("menu-click-main-tools") ?? false, "stamp button clicks")
    // Each row: which arrow presses come before it (name, long press).
    let navs: [[(String, Bool)]] = [
        [],
        [("Next Page", false)],
        [("Next Stamp Pack", false)],
        [("Next Stamp Pack", false), ("Next Stamp Pack", false)],
        [("Next Page", true)],
        [("Next Stamp Pack", true), ("Next Stamp Pack", true), ("Next Stamp Pack", true), ("Next Stamp Pack", true)],
        [("Next Page", true)],
        [("Next Stamp Pack", false)],
    ]
    let expectRows: [(sheet: Int, page: Int)] = [(0, 0), (0, 1), (1, 1), (3, 1), (3, 0), (9, 0), (9, 7), (0, 7)]
    var placed: [(x: Int, y: Int, sheet: Int, row: Int, col: Int)] = []
    for (r, nav) in navs.enumerated() {
        for (name, long) in nav { item(KP.Submenu.sprites, name)?.handler(long) }
        check(KP.Sprite.sheetPage == expectRows[r].sheet && KP.Sprite.page == expectRows[r].page,
              "sprite row \(r): sheet \(expectRows[r].sheet) row \(expectRows[r].page) (got \(KP.Sprite.sheetPage), \(KP.Sprite.page))")
        let y = 40 + 88 * r
        for j in 0..<14 {
            KP.Submenu.sprites[j].handler(false)
            let x = 45 + 72 * j
            let before = ears.heard.count
            tap(Double(x), Double(y))
            check(ears.heard.count > before && ears.heard.last!.contains("stamp0"), "sprite tap plays the stamp sound")
            placed.append((x, y, KP.Sprite.sheetPage, KP.Sprite.page, j))
        }
    }
    save(screen(), "A-sprites")
    var wrongSprites = 0
    for p in placed {
        let want = scaleImageDataCanvasAPIPixelated(extractSprite(KPImage.named(KP.Sprite.sheets[p.sheet]), 32, p.col, p.row, 0), 2)
        let got = region(KP.Display.main_canvas, p.x - 32, p.y - 32, 64, 64)
        if differing(got, want.getImageData(0, 0, 64, 64)) > 0 { wrongSprites += 1 }
        // Nothing just outside the 64-pixel box (the gaps between stamps stay blank).
        if opaqueCount(region(KP.Display.main_canvas, p.x - 36, p.y - 32, 4, 64)) > 0 { wrongSprites += 1 }
    }
    check(wrongSprites == 0, "every sprite landed centred on the finger, 64 pixels, the right cell (\(wrongSprites) wrong)")
    check(KP.Display.context.getImageData(0, 0, W, H).data.allSatisfy { $0 == 0 }, "sprite scratch layer cleared")
    // The arrows wrap round: eight pages, ten sheets.
    let (p0, s0) = (KP.Sprite.page, KP.Sprite.sheetPage)
    for _ in 0..<8 { item(KP.Submenu.sprites, "Next Page")?.handler(false) }
    for _ in 0..<10 { item(KP.Submenu.sprites, "Next Stamp Pack")?.handler(false) }
    check(KP.Sprite.page == p0 && KP.Sprite.sheetPage == s0, "sprite arrows wrap round")
    // Undo takes the last stamp away.
    let beforeLast = KP.Display.main_canvas.snapshot()
    KP.Submenu.sprites[3].handler(false)
    tap(500, 700)
    check(KP.Display.main_canvas.snapshot() != beforeLast, "a sprite changes the picture")
    KP.Display.undo(true)
    check(KP.Display.main_canvas.snapshot() == beforeLast, "undo takes the last sprite away")

    // Every cell of every sheet loads and has a picture in it; the whole menu, every row of every sheet, on one page.
    var emptyCells: [String] = []
    for (s, sheet) in KP.Sprite.sheets.enumerated() {
        check(KPImage.named(sheet).width >= 448 && KPImage.named(sheet).height >= 256, "sprite sheet \(sheet) loads")
        for row in 0..<8 {
            for col in 0..<14 where opaqueCount(extractSprite(KPImage.named(sheet), 32, col, row, 0).getImageData(0, 0, 32, 32)) == 0 {
                emptyCells.append("\(s)/\(row)/\(col)")
            }
        }
    }
    check(emptyCells.isEmpty, "every sprite cell has a picture (empty: \(emptyCells))")
    let allMenus = Canvas2D(2 * 16 * 44 + 20, 5 * 8 * 44 + 4 * 12)
    allMenus.fillStyle = "white"
    allMenus.fillRect(0, 0, Double(allMenus.width), Double(allMenus.height))
    let keep = (KP.Sprite.page, KP.Sprite.sheetPage)
    for s in 0..<KP.Sprite.sheets.count {
        for row in 0..<8 {
            KP.Sprite.sheetPage = s
            KP.Sprite.page = row
            init_sprites_submenu()
            let strip = menuStrip(KP.Submenu.sprites)
            allMenus.drawImage(strip, Double((s / 5) * (16 * 44 + 20)), Double((s % 5) * (8 * 44 + 12) + row * 44))
        }
    }
    (KP.Sprite.page, KP.Sprite.sheetPage) = keep
    init_sprites_submenu()
    save(allMenus, "menu-sprites-every-sheet")

    // MARK: B. Rubber stamps with the switches: Shift (twice), Ctrl (three times), both (six times), mirror, upside down.
    fresh()
    KP.Sprite.page = 0
    KP.Sprite.sheetPage = 0
    press_stamp()
    tap(100, 100)
    KP.Current.modified = true; KP.Current.scaling = 2
    tap(250, 100)
    KP.Current.modified = false; KP.Current.scaling = 1
    KP.Current.modifiedCtrl = true
    tap(480, 130)
    KP.Current.modified = true; KP.Current.scaling = 2
    tap(850, 250)
    KP.Current.modified = false; KP.Current.scaling = 1
    KP.Current.modifiedCtrl = false
    KP.Submenu.sprites[2].handler(false)
    tap(100, 250)
    KP.Current.modifiedAlt = true
    tap(100, 350)
    KP.Current.modifiedAlt = false
    KP.Current.modifiedMeta = true
    tap(250, 350)
    KP.Current.modifiedAlt = true
    tap(400, 350)
    KP.Current.modifiedAlt = false
    KP.Current.modifiedMeta = false
    save(screen(), "B-sprites-switches")
    for (x, y, size) in [(100, 100, 64), (250, 100, 128), (480, 130, 192), (850, 250, 384)] {
        let b = bbox(KP.Display.main_canvas, x - size / 2 - 4, y - size / 2 - 4, size + 8, size + 8)
        check(b != nil && b!.x0 >= x - size / 2 && b!.x1 < x + size / 2 && b!.y0 >= y - size / 2 && b!.y1 < y + size / 2
              && b!.x1 - b!.x0 > size / 3, "sprite at \(size) px sits in its box centred on the finger (got \(String(describing: b)))")
    }
    let dog = region(KP.Display.main_canvas, 100 - 32, 250 - 32, 64, 64)
    let mirrored = region(KP.Display.main_canvas, 100 - 32, 350 - 32, 64, 64)
    var mirrorOK = true
    for row in 0..<64 {
        for col in 0..<64 where dog.data[(row * 64 + col) * 4 + 3] != mirrored.data[(row * 64 + 63 - col) * 4 + 3] { mirrorOK = false }
    }
    check(mirrorOK, "Alt mirrors the stamp")

    // MARK: C. Stickers: Ctrl + stamp button shows them; each is put down at its own size, centred on the finger.
    fresh()
    KP.Current.tool = KP.Tools.Pencil
    KP.Current.modifiedCtrl = true
    press_stamp()
    KP.Current.modifiedCtrl = false
    check(KP.Submenu.shown == "stickers", "Ctrl + stamp button shows the stickers (got \(KP.Submenu.shown))")
    check(KP.Current.tool === KP.Tools.Pencil, "the tool stays the same until a sticker is picked")
    let stickers = KP.Submenu.stickers
    check(stickers.count == 6, "six stickers")
    let stickerSpots: [(n: Int, x: Double, y: Double)] = [(1, 140, 135), (2, 410, 135), (3, 680, 135), (4, 950, 135), (5, 140, 400)]
    for s in stickerSpots {
        stickers[s.n - 1].handler(false)
        check(KP.Current.tool === KP.Tools.Placer, "sticker \(s.n) picks the placer")
        tap(s.x, s.y)
        check(KP.Current.tool is PlacerNoTool, "after a sticker the tool is Kid Pix's empty {}")
        let img = KPImage.named("img/kp-sticker-\(s.n).png")
        let want = Canvas2D(img.width, img.height)
        want.drawImage(img, 0, 0)
        let got = region(KP.Display.main_canvas, Int(s.x) - 125, Int(s.y) - 125, 250, 250)
        check(differing(got, want.getImageData(0, 0, 250, 250)) < 20, "sticker \(s.n) put down whole, centred on the finger")
    }
    // A tap now does nothing, as in Kid Pix (the empty tool).
    let afterStickers = KP.Display.main_canvas.snapshot()
    tap(300, 650)
    check(KP.Display.main_canvas.snapshot() == afterStickers, "a tap after a sticker does nothing")
    // Half size with the size slider.
    stickers[0].handler(false)
    KP.Current.modifiedRange = -50
    tap(410, 400)
    check(KP.Current.modifiedRange == 0, "the placer resets the sliders when the finger lifts")
    if let b = bbox(KP.Display.main_canvas, 330, 320, 160, 160) {
        check(b.x0 >= 410 - 63 && b.x1 <= 410 + 63 && b.y0 >= 400 - 63 && b.y1 <= 400 + 63 && b.x1 - b.x0 > 80,
              "sticker at half size (got \(b))")
    } else { check(false, "half-size sticker drawn") }
    // Dragging leaves a trail of copies.
    stickers[5].handler(false)
    stroke([(600, 400), (700, 400)])
    // Upside down with Ctrl (the web's Control key).
    stickers[2].handler(false)
    KP.Current.modifiedMeta = true
    tap(950, 600)
    check(!KP.Current.modifiedMeta, "the placer's reset_ranges lets go of the upside-down switch")
    save(screen(), "C-stickers")
    save(menuStrip(KP.Submenu.stickers), "menu-stickers")
    for it in KP.Submenu.stickers { if case .img(let p) = it.icon { check(KPImage.named(p).width == 250, "sticker picture \(p) loads") } }

    // MARK: D. The alphabet: every letter of both pages in colours, the arrow, then the switches and sliders.
    fresh()
    KP.Alphabet.page = 1
    KP.Cache.StampSettings = [:]
    ears.heard.removeAll()
    let page1 = press_alphabet()
    check(page1 == KP.Alphabet.english.letters(1) && KP.Tools.Stamp.stamp == "A", "alphabet button shows A to Z, A ready")
    check(KP.Submenu.shown == "alphabettoolbar", "alphabet button shows the letter row")
    check(KP.Current.tool === KP.Tools.Stamp && KP.Tools.Stamp.useColor, "alphabet button picks the stamp, in colour")
    let colours = [7, 17, 12, 23, 29, 0, 20, 6, 14, 28, 9, 16, 25]
    func stampRow(_ letters: ArraySlice<String>, _ y: Double) {
        for (i, l) in letters.enumerated() {
            alphabetLetterTap(l)
            KP.Current.color = reds[colours[i % colours.count]]
            tap(20 + 80 * Double(i), y)
        }
    }
    stampRow(page1[0..<13], 90)
    stampRow(page1[13..<26], 180)
    check(ears.heard.contains { $0.contains("alpha-z") }, "the Z key says Z")
    let page2 = alphabetNextPage()
    check(page2 == KP.Alphabet.english.letters(2) && KP.Tools.Stamp.stamp == "!", "the arrow shows the second page, ! ready")
    stampRow(page2[0..<13], 270)
    stampRow(page2[13..<26], 360)
    check(alphabetNextPage() == page1 && KP.Tools.Stamp.stamp == "A", "the arrow comes back round to A")
    // Letters: baseline at the finger, left edge at the finger, capital height about 46 px, in the chosen colour.
    for (i, l) in page1[0..<13].enumerated() {
        let x = 20 + 80 * i
        guard let b = bbox(KP.Display.main_canvas, x - 4, 90 - 80, 78, 100) else { check(false, "letter \(l) drawn"); continue }
        check(b.x0 >= x && b.x0 <= x + 10, "letter \(l) starts at the finger (got x \(b.x0) for \(x))")
        check(b.y1 >= 87 && b.y1 <= 91, "letter \(l) sits on the finger's line (bottom \(b.y1))")
        check(b.y1 - b.y0 >= 43 && b.y1 - b.y0 <= 50, "letter \(l) is 64-px type (height \(b.y1 - b.y0))")
        let want = color2json(reds[colours[i]])
        let got = mainColour(KP.Display.main_canvas, b.x0, b.y0, b.x1 - b.x0 + 1, b.y1 - b.y0 + 1)
        check(got.map { abs($0.r - want.r) <= 1 && abs($0.g - want.g) <= 1 && abs($0.b - want.b) <= 1 } ?? false,
              "letter \(l) in its colour (got \(String(describing: got)), want \(want))")
    }
    // Switches and sliders (baseline 520).
    func letter(_ l: String, _ colour: Int, _ x: Double, y: Double = 520, _ setup: () -> Void, _ done: () -> Void = {}) {
        alphabetLetterTap(l)
        KP.Current.color = reds[colour]
        setup()
        tap(x, y)
        done()
    }
    let shiftOn = { KP.Current.modified = true; KP.Current.scaling = 2 }
    let shiftOff = { KP.Current.modified = false; KP.Current.scaling = 1 }
    letter("K", 17, 20, shiftOn, shiftOff)
    letter("R", 7, 150, { KP.Current.modifiedAlt = true }, { KP.Current.modifiedAlt = false })
    letter("G", 12, 230, { KP.Current.modifiedMeta = true }, { KP.Current.modifiedMeta = false })
    letter("F", 23, 310, { KP.Current.modifiedAlt = true; KP.Current.modifiedMeta = true },
           { KP.Current.modifiedAlt = false; KP.Current.modifiedMeta = false })
    letter("B", 29, 400, { shiftOn(); KP.Current.modifiedRange = 20 }, shiftOff)
    letter("C", 7, 560, { KP.Current.modifiedCtrlRange = 50 })
    letter("B", 20, 700, shiftOn, shiftOff)
    letter("C", 7, 830, {})
    // Several at once (a number key): seven Ms along the bottom, spread by the stamp's own dice.
    letter("M", 23, 547, y: 700, { KP.Tools.Stamp.seed = 5; KP.Current.multiplier = 3 }, {})
    save(screen(), "D-alphabet")
    if let k = bbox(KP.Display.main_canvas, 16, 520 - 150, 130, 156) {
        check(k.y1 - k.y0 >= 98 && k.y1 - k.y0 <= 108 && k.y1 >= 516 && k.y1 <= 521, "Shift letter is 144-px type (got \(k))")
    } else { check(false, "Shift letter drawn") }
    let b1 = bbox(KP.Display.main_canvas, 396, 520 - 140, 130, 146), b2 = bbox(KP.Display.main_canvas, 696, 520 - 140, 130, 146)
    check(b1 != nil && b2 != nil && b1!.y1 - b1!.y0 == b2!.y1 - b2!.y0 && b1!.y1 - b1!.y0 > 85 && b1!.y1 - b1!.y0 < 100,
          "B remembers the size slider's 132 px (\(String(describing: b1)) / \(String(describing: b2)))")
    check(KP.Cache.getStampSettings("B").altSize == 132 && KP.Cache.getStampSettings("C").hueShift == 0.5, "stamp settings kept")
    let c1 = mainColour(KP.Display.main_canvas, 560, 470, 60, 52), c2 = mainColour(KP.Display.main_canvas, 830, 470, 60, 52)
    check(c1 != nil && c1 == c2 && c1!.r < 40 && c1!.g > 200 && c1!.b > 200, "C's colour is turned half round the wheel, both times (got \(String(describing: c1)))")
    // srng must give JavaScript's numbers (the number keys place stamp copies by them). It once wrapped its seed
    // round, which moved every copy after the second (17 Dec 2026).
    let r = srng(5), js = [0.414094, 0.477728, 0.864247, 0.841621, 0.483384, 0.006363]
    let mine = (0..<6).map { _ in r.next() }
    check(!zip(mine, js).contains(where: { abs($0 - $1) > 1e-5 }),
          "srng(5) gives JavaScript's numbers (got \(mine.map { String(format: "%.6f", $0) }))")

    // MARK: E. The Moving Van: a picture of stamps, then every box size moves a piece down; copy with Ctrl; put the
    // last load down again with Space; undo.
    fresh()
    KP.Sprite.page = 0
    KP.Sprite.sheetPage = 1
    init_sprites_submenu()
    for r in 0..<3 {
        for j in 0..<14 {
            KP.Submenu.sprites[j].handler(false)
            tap(Double(45 + 72 * j), Double(40 + 72 * r))
        }
        item(KP.Submenu.sprites, "Next Page")?.handler(false)
    }
    ears.heard.removeAll()
    press_truck()
    check(KP.Current.tool === KP.Tools.Cut && KP.Submenu.shown == "truck", "truck button picks the Moving Van and its row")
    let truck = KP.Submenu.truck
    check(truck.count == 14, "14 truck choices")
    for k in 0..<13 {
        truck[k].handler(false)
        let (px, py) = (Double(45 + 72 * k), Double(40 + 72 * (k % 3)))
        let (dx, dy) = (px, Double(300 + 130 * (k % 3)))
        let sx = Int(KP.Tools.Cut.size().x), sy = Int(KP.Tools.Cut.size().y)
        let load = region(KP.Display.main_canvas, Int(px) - sx, Int(py) - sy, 2 * sx, 2 * sy)
        stroke([(px, py), (dx, dy)])
        let landed = region(KP.Display.main_canvas, Int(dx) - sx, Int(dy) - sy, 2 * sx, 2 * sy)
        check(opaqueCount(load) > 0 && differing(load, landed) == 0, "truck \(k + 1) (\(2 * sx)×\(2 * sy)) moved its load to the finger")
        check(opaqueCount(region(KP.Display.main_canvas, Int(px) - sx, Int(py) - sy, 2 * sx, 2 * sy)) == 0,
              "truck \(k + 1) left a blank where it picked up")
    }
    check(ears.heard.contains { $0.contains("truckin.wav") } && ears.heard.contains { $0.contains("truckin-go") }
          && ears.heard.contains { $0.contains("skid") }, "the truck starts, drives and skids")
    check(KP.Display.animContext.getImageData(0, 0, W, H).data.allSatisfy { $0 == 0 }, "the white cut preview is cleared")
    let (keepL, keepW) = (KP.Tools.Cut.length, KP.Tools.Cut.width)
    let heardBefore = ears.heard.count
    truck[13].handler(false)
    check(ears.heard.count == heardBefore + 1 && ears.heard.last!.contains("chord"), "the last truck choice plays the not-yet chord")
    check(KP.Tools.Cut.length == keepL && KP.Tools.Cut.width == keepW, "the last truck choice changes nothing")
    // Copy with Ctrl (the web's Control key): the picked-up place stays as it was.
    pick(truck, "Truck 1")
    let copied = region(KP.Display.main_canvas, 621 - 50, 112 - 50, 100, 100)
    KP.Current.modifiedMeta = true
    stroke([(621, 112), (900, 660)])
    KP.Current.modifiedMeta = false
    check(differing(copied, region(KP.Display.main_canvas, 621 - 50, 112 - 50, 100, 100)) == 0, "Ctrl copies: the original stays")
    check(differing(copied, region(KP.Display.main_canvas, 850, 610, 100, 100)) == 0, "Ctrl copies: the copy lands at the finger")
    // Mid-drag picture: the white box where the load came from, the load under the finger.
    ev_canvas(ev("mousedown", 189, 184))
    for i in 1...10 { ev_canvas(ev("mousemove", 189 + 10 * Double(i), 184 + 18 * Double(i))) }
    save(screen(), "E-truck-mid-drag")
    let atFinger = pixel(KP.Display.animContext, 189, 184)
    check(atFinger == (255, 255, 255, 255), "while dragging, a white box covers where the load came from")
    ev_canvas(ev("mouseup", 289, 364))
    // Space: the last load put down again where the finger presses.
    let beforeAgain = KP.Display.main_canvas.snapshot()
    let lastLoad = KP.Tools.Cut.selectedData!
    KP.Current.modifiedToggle = true
    tap(200, 680)
    KP.Current.modifiedToggle = false
    check(differing(lastLoad, region(KP.Display.main_canvas, 150, 630, 100, 100)) == 0, "Space puts the last load down again")
    save(screen(), "E-truck")
    let afterAgain = KP.Display.main_canvas.snapshot()
    KP.Display.undo(true)
    check(KP.Display.main_canvas.snapshot() == beforeAgain, "undo takes the last truck move back")
    KP.Display.undo(true)
    check(KP.Display.main_canvas.snapshot() == afterAgain, "undo again puts it back")
    save(menuStrip(KP.Submenu.truck), "menu-truck")
    for it in KP.Submenu.truck { if case .img(let p) = it.icon { check(KPImage.named(p).width > 0, "truck picture \(p) loads") } }
    // The sprites row as it shows after the stamp button (sheet 0, row 0).
    KP.Sprite.page = 0
    KP.Sprite.sheetPage = 0
    init_sprites_submenu()
    save(menuStrip(KP.Submenu.sprites), "menu-sprites")
}
