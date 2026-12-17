// The Brushes group's check: picks every choice in the Wacky Brush's row (KP.Submenu.wackybrush) and the spray can's
// row (KP.Submenu.spray), draws with each through ev_canvas as a finger would, checks by machine what can be checked,
// and saves sheets of strokes to .cache/check/Brushes/ to be looked at. Every sheet also writes the same steps for
// tools/ref/draw.mjs (tools/ref/steps/Brushes/<sheet>.json), so the original JS Kid Pix can draw the same strokes
// for a side-by-side comparison.
import CoreGraphics
import Foundation

// MARK: Steps, done here and written down for draw.mjs

private var brSteps: [[String: Any]] = []
private var brCovered = Set<String>()

/// The same press, moves and lift as stroke(), with a wait before each move and before the lift, so timers (the
/// Fuzzer, the Leaky Pen, Bubbly, Splatter Paint) get to run between moves, as they do under a real finger.
/// draw.mjs has no such step, so the sheet's first step defines it in the page.
private let brSlowJS = """
window.slow = async (pts, ms) => { const E = (type, x, y) => ev_canvas({ type, offsetX: x, offsetY: y, which: 1 }); \
const sleep = t => new Promise(r => setTimeout(r, t)); E('mousedown', pts[0][0], pts[0][1]); \
for (let i = 1; i < pts.length; i++) { const [x0, y0] = pts[i - 1], [x1, y1] = pts[i]; \
const n = Math.max(1, Math.floor(Math.hypot(x1 - x0, y1 - y0) / 6)); \
for (let k = 1; k <= n; k++) { await sleep(ms); E('mousemove', Math.round(x0 + (x1 - x0) * k / n), Math.round(y0 + (y1 - y0) * k / n)); } } \
await sleep(ms); const l = pts[pts.length - 1]; E('mouseup', l[0], l[1]); }
"""

private func brJSON(_ pts: [(Double, Double)]) -> [[Int]] { pts.map { [Int($0.0), Int($0.1)] } }

private func brColor(_ n: Int) {
    KP.Current.color = KP.Colors.currentPalette()[n]
    brSteps.append(["color": n])
}

/// The toolbar's Brush button (init/kiddopaint.js): the row of choices, with Leaky Pen picked.
private func brBrushButton() {
    reset_ranges()
    show_generic_submenu("wackybrush")
    KP.Submenu.wackybrush[0].handler(false)
    brSteps.append(["tool": "brush"])
}

/// A choice in the row showing now. A long press is Kid Pix's Ctrl-click.
private func brMenu(_ name: String, long: Bool = false) {
    let row = KP.Submenu.shown == "spray" ? KP.Submenu.spray : KP.Submenu.wackybrush
    guard let item = row.first(where: { $0.name == name }) else { check(false, "Brushes: menu choice \(name)"); return }
    item.handler(long)
    brCovered.insert(name)
    if long {
        brSteps.append(["key": "Control", "down": true])
        brSteps.append(["menu": name])
        brSteps.append(["key": "Control", "down": false])
    } else {
        brSteps.append(["menu": name])
    }
}

private func brMods(meta: Bool = false, ctrl: Bool = false, alt: Bool = false, shift: Bool = false, toggle: Bool = false) {
    KP.Current.modifiedMeta = meta
    KP.Current.modifiedCtrl = ctrl
    KP.Current.modifiedAlt = alt
    KP.Current.modified = shift
    KP.Current.scaling = shift ? 2 : 1
    KP.Current.modifiedToggle = toggle
    brSteps.append(["eval": "Object.assign(KiddoPaint.Current, { modifiedMeta: \(meta), modifiedCtrl: \(ctrl), "
                    + "modifiedAlt: \(alt), modified: \(shift), scaling: \(shift ? 2 : 1), modifiedToggle: \(toggle) })"])
}

private func brStroke(_ pts: [(Double, Double)]) {
    stroke(pts)
    brSteps.append(["stroke": brJSON(pts)])
}

private func brSlowStroke(_ pts: [(Double, Double)], _ ms: Double) {
    ev_canvas(ev("mousedown", pts[0].0, pts[0].1))
    var last = pts[0]
    for p in pts.dropFirst() {
        let n = max(1, Int(hypot(p.0 - last.0, p.1 - last.1) / 6))
        for k in 1...n {
            wait(ms / 1000)
            let t = Double(k) / Double(n)
            ev_canvas(ev("mousemove", last.0 + (p.0 - last.0) * t, last.1 + (p.1 - last.1) * t))
        }
        last = p
    }
    wait(ms / 1000)
    ev_canvas(ev("mouseup", last.0, last.1))
    let pj = brJSON(pts).map { "[\($0[0]), \($0[1])]" }.joined(separator: ", ")
    brSteps.append(["eval": "slow([\(pj)], \(Int(ms)))"])
}

private func brTap(_ x: Double, _ y: Double) {
    ev_canvas(ev("mousedown", x, y))
    ev_canvas(ev("mouseup", x, y))
    brSteps.append(["tap": [Int(x), Int(y)]])
}

/// Three thick pencil lines, for the tools that work on what is already there (Fuzzer, Magnifying Glass, Inverter).
private func brBackdrop(_ ox: Double, _ oy: Double) {
    KP.Current.tool = KP.Tools.Pencil
    reset_ranges()
    KP.Tools.Pencil.size = 7                                      // the pencil as a fresh page has it
    KP.Tools.Pencil.texture = { color in KP.Textures.Solid(color) }
    brSteps.append(["tool": "pencil"])
    for (i, c) in [7, 17, 12].enumerated() {
        brColor(c)
        let y = oy + 130 + Double(i) * 53
        brStroke([(ox + 40, y), (ox + 180, y + 20), (ox + 320, y)])
    }
}

// MARK: The sheets: six choices each, in a 3 × 2 grid of cells 364 × 366

private enum BrHow {
    case zigzag
    case slow(Double)                     // the zigzag, slowly (ms between moves)
    case path([(Double, Double)])         // within the cell
    case slowPath([(Double, Double)], Double)
    case taps([(Double, Double)])
}

private struct BrCell {
    let name: String
    let color: Int
    var how: BrHow = .zigzag
    var meta = false, ctrl = false, alt = false, shift = false, toggle = false
    var backdrop = false
    var viaSpray = false                  // a nozzle in the spray row: long press on Spray Paint first
    var label: String { name + (meta ? " +Meta" : "") + (ctrl ? " +Ctrl" : "") + (alt ? " +Alt" : "") + (shift ? " +Shift" : "") + (toggle ? " +Space" : "") }
}

// The Mac mini fires timers about every 170 ms whatever they ask for (even a 30 ms sleep takes ~125 ms there), so a
// slow stroke gets one timer tick per move at most. Only the Fuzzer (which draws on its timer alone), Bubbly and the
// Leaky Pen held still use one; the Leaky Pen's growing is also checked without the clock (brUnits).

/// The sound each choice should ask for (a piece of its file name); nil: none.
private let brSounds: [String: String] = [
    "Leaky Pen": "leaky-pen", "Zig Zag": "zigzag", "Dots": "brush-dots", "Bubbly": "bubbly", "Pies": "pies",
    "Echoes": "owl", "Northern Lights": "northern", "Fuzzer": "fuzzer", "Magnifying Glass": "zoom",
    "Spray Paint": "spraypaint", "Pine Needles": "pines", "Kaliediscope": "kaliediscope", "Connect The Dots": "twirly",
    "Swirl": "twirly", "Rotating Dots": "rollingdots", "Inverter": "inverter", "Geometry": "guilloche",
    "XY to XY": "xy-end", "Tree": "tree", "Splatter Paint": "bubbly", "Starburst": "line-end",
    "A Galaxy of Stars": "stars", "Lots of Hugs and Xs": "xos", "A Full Deck of Cards": "cards",
    "Shapes and More Shapes": "shapes", "Paw Prints": "prints",
]

private let brZig: [(Double, Double)] = (0...7).map { (i: Int) -> (Double, Double) in
    let x: Double = 42 + Double(i) * 40
    let y: Double = i % 2 == 0 ? 133 : 233
    return (x, y)
}
private let brSpiral: [(Double, Double)] = [(182, 183), (222, 160), (262, 200), (232, 250), (190, 230), (250, 300)]
private let brAcross: [(Double, Double)] = [(100, 183), (260, 183)]
private let brShort: [(Double, Double)] = [(150, 183), (214, 183)]

private let brSheets: [(String, [BrCell])] = [
    ("1", [BrCell(name: "Leaky Pen", color: 17), BrCell(name: "Zig Zag", color: 7),
           BrCell(name: "Dots", color: 12), BrCell(name: "Bubbly", color: 20, how: .slow(10)),
           BrCell(name: "Pies", color: 29), BrCell(name: "Echoes", color: 22)]),
    ("2", [BrCell(name: "Northern Lights", color: 19),
           BrCell(name: "Fuzzer", color: 0, how: .slowPath(brAcross, 40), backdrop: true),
           BrCell(name: "Magnifying Glass", color: 0, how: .path([(140, 160), (182, 183)]), backdrop: true),
           BrCell(name: "Spray Paint", color: 25), BrCell(name: "Pine Needles", color: 11),
           BrCell(name: "3-D", color: 17)]),
    ("3", [BrCell(name: "Kaliediscope", color: 23, how: .path(brSpiral)), BrCell(name: "Connect The Dots", color: 0),
           BrCell(name: "Swirl", color: 14), BrCell(name: "Rotating Dots", color: 28),
           BrCell(name: "Inverter", color: 0, backdrop: true), BrCell(name: "Geometry", color: 16, how: .path(brShort))]),
    ("4", [BrCell(name: "XY to XY", color: 20, how: .taps([(40, 60), (182, 320), (324, 60)])),
           BrCell(name: "Tree", color: 0, how: .taps([(182, 340)])),
           BrCell(name: "Splatter Paint", color: 0), BrCell(name: "Starburst", color: 7),
           BrCell(name: "The Looper", color: 19), BrCell(name: "A Galaxy of Stars", color: 30)]),
    ("5", [BrCell(name: "Lots of Hugs and Xs", color: 7), BrCell(name: "A Full Deck of Cards", color: 0),
           BrCell(name: "Shapes and More Shapes", color: 17), BrCell(name: "Paw Prints", color: 28),
           BrCell(name: "Connect The Dots", color: 7, meta: true), BrCell(name: "A Galaxy of Stars", color: 23, shift: true)]),
    ("6-spray", (2...7).map { i in BrCell(name: "Spray Paint \(i)", color: [7, 17, 12, 20, 29, 0][i - 2], viaSpray: true) }),
    ("7-switches", [BrCell(name: "Dots", color: 12, meta: true), BrCell(name: "Pies", color: 29, meta: true),
                    BrCell(name: "Rotating Dots", color: 28, ctrl: true), BrCell(name: "Paw Prints", color: 28, meta: true),
                    BrCell(name: "Splatter Paint", color: 0, meta: true),
                    BrCell(name: "Echoes", color: 22, meta: true)]),
    ("8-switches", [BrCell(name: "Zig Zag", color: 7, meta: true), BrCell(name: "3-D", color: 17, alt: true),
                    BrCell(name: "Kaliediscope", color: 23, how: .path(brSpiral), alt: true),
                    BrCell(name: "Geometry", color: 16, how: .path(brShort), meta: true),
                    BrCell(name: "Northern Lights", color: 19, alt: true), BrCell(name: "Dots", color: 12, shift: true)]),
    ("9-switches", [BrCell(name: "3-D", color: 7, ctrl: true), BrCell(name: "3-D", color: 12, meta: true),
                    BrCell(name: "3-D", color: 20, toggle: true),
                    BrCell(name: "XY to XY", color: 17, how: .taps([(40, 60), (182, 320), (324, 60)]), ctrl: true),
                    BrCell(name: "Starburst", color: 22, shift: true),
                    // pressed and held still: the blot grows
                    BrCell(name: "Leaky Pen", color: 17, how: .slowPath([(182, 183), (182, 183)], 600))]),
]

/// The main canvas's bytes inside a rectangle, for telling whether a stroke changed it.
private func brRegion(_ c: Canvas2D, _ x0: Int, _ y0: Int, _ w: Int, _ h: Int) -> [UInt32] {
    var out: [UInt32] = []
    out.reserveCapacity(w * h)
    for y in max(0, y0)..<min(c.height, y0 + h) {
        for x in max(0, x0)..<min(c.width, x0 + w) { out.append(c.px[y * c.width + x]) }
    }
    return out
}

/// The Wacky Brush's two rows, as Groups/Main's registerAll() adds them (that folder isn't built with KP_ONLY=Brushes).
private func brRegister() {
    KP.Submenu.menus["wackybrush"] = { KP.Submenu.wackybrush }
    KP.Submenu.menus["spray"] = { KP.Submenu.spray }
}

private func brEmpty(_ c: Canvas2D) -> Bool {
    for i in 0..<(c.width * c.height) where c.px[i] != 0 { return false }
    return true
}

private func brRunSheet(_ name: String, _ cells: [BrCell]) {
    fresh()
    brRegister()
    brSteps = [["eval": brSlowJS]]
    for (k, cell) in cells.enumerated() {
        let ox = Double(k % 3) * 364, oy = Double(k / 3) * 366
        if cell.backdrop { brBackdrop(ox, oy) }
        let before = brRegion(KP.Display.main_canvas, Int(ox), Int(oy), 364, 366)
        let heard0 = ears.heard.count
        brColor(cell.color)
        brBrushButton()
        if cell.viaSpray {
            brMenu("Spray Paint", long: true)
            check(KP.Submenu.shown == "spray", "Brushes: a long press on Spray Paint shows the spray row")
        }
        brMods(meta: cell.meta, ctrl: cell.ctrl, alt: cell.alt, shift: cell.shift, toggle: cell.toggle)
        brMenu(cell.name)
        let at = { (p: [(Double, Double)]) in p.map { (ox + $0.0, oy + $0.1) } }
        switch cell.how {
        case .zigzag: brStroke(at(brZig))
        case .slow(let ms): brSlowStroke(at(brZig), ms)
        case .path(let p): brStroke(at(p))
        case .slowPath(let p, let ms): brSlowStroke(at(p), ms)
        case .taps(let ts): for t in at(ts) { brTap(t.0, t.1) }
        }
        brMods()
        if cell.viaSpray { check(KP.Submenu.shown == "spray", "Brushes: the spray row stays up after \(cell.name)") }

        let what = "Brushes sheet \(name), \(cell.label)"
        check(brRegion(KP.Display.main_canvas, Int(ox), Int(oy), 364, 366) != before, "\(what): the picture changed")
        check(brEmpty(KP.Display.canvas), "\(what): scratch layer cleared after the stroke")
        check(brEmpty(KP.Display.previewCanvas), "\(what): preview layer clear after the stroke")
        check(brEmpty(KP.Display.animCanvas), "\(what): anim layer clear after the stroke")
        check(JS.pending == 0, "\(what): no timer left running (\(JS.pending))")
        if !cell.viaSpray, let s = brSounds[cell.name] {
            check(ears.heard[heard0...].contains { $0.contains(s) }, "\(what): asked for its sound (\(s))")
        }
    }
    brEndSheet(name)
}

/// Saves what the screen shows and writes the sheet's steps for draw.mjs.
private func brEndSheet(_ name: String) {
    save(screen(), "brushes-\(name)")
    let lines = brSteps.map { s -> String in
        let d = try! JSONSerialization.data(withJSONObject: s, options: [.sortedKeys, .withoutEscapingSlashes])
        return String(decoding: d, as: UTF8.self)
    }
    let json = "[\n" + lines.joined(separator: ",\n") + "\n]\n"
    let url = root.appendingPathComponent("tools/ref/steps/Brushes/\(name).json")
    try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try? json.write(to: url, atomically: true, encoding: .utf8)
}

// MARK: Geometry with its random curve fixed, so the picture can be matched with the original's line for line

private let brGuilFixed: [(outradius: Double, inradius: Double, r: Double, Q: Double, m: Double, n: Double)] = [
    (41, 21, -0.1, 0, 0.3, 1), (105, 63, -5, 7, 5, 10), (70, 40, -2.5, 3.5, 2.5, 5),
    (80, 30, -1, 5, 1, 2), (60, 50, -4, 2, 4, 8), (100, 25, -0.5, 6, 0.8, 9),
]

private func brGeometryFixed() {
    fresh()
    brSteps = []
    let t = KP.Tools.Guilloche
    for (k, rs) in brGuilFixed.enumerated() {
        let x = Double(k % 3) * 364 + 182, y = Double(k / 3) * 366 + 183
        brColor([16, 7, 12, 20, 22, 0][k])
        let meta = k == 5
        if meta { brMods(meta: true) }
        t.isDown = true
        t.previousEv = nil
        t.randomSettings = rs
        t.mousemove(Ev(type: "mousemove", _x: x, _y: y))
        t.mouseup(Ev(type: "mouseup", _x: x, _y: y))
        brSteps.append(["eval": "(() => { const t = KiddoPaint.Tools.Guilloche; t.isDown = true; t.previousEv = null; "
                        + "t.randomSettings = { outradius: \(rs.outradius), inradius: \(rs.inradius), r: \(rs.r), Q: \(rs.Q), "
                        + "m: \(rs.m), n: \(rs.n) }; t.mousemove({ _x: \(Int(x)), _y: \(Int(y)) }); "
                        + "t.mouseup({ _x: \(Int(x)), _y: \(Int(y)) }); })()"])
        if meta { brMods() }
    }
    check(!brEmpty(KP.Display.main_canvas), "Brushes: Geometry with fixed curves drew")
    brEndSheet("10-geometry-fixed")
}

// MARK: The brushes and builders no menu uses in this version of Kid Pix, and rules checked without the clock

private func brUnits() {
    // The Leaky Pen grows 0.15 a tick while the pen rests (no move yet, or under 2 pixels) and starts again at 3
    // when it moves; a size-3 blot sits on a canvas 13 across (3 × 4.5, cut to a whole number).
    check(KP.Brushes.LeakyPen("red", 10).brush.width == 13, "Brushes: the Leaky Pen starts at size 3 once it moves")
    var w = 0
    for _ in 0..<20 { w = KP.Brushes.LeakyPen("red", nil).brush.width }
    check(w == 27, "Brushes: the Leaky Pen grows to size 6 after 20 ticks held still (canvas \(w), want 27)")
    _ = KP.Brushes.LeakyPen("red", 1.5)
    check(KP.Brushes.LeakyPen("red", 1.9).brush.width == 28, "Brushes: the Leaky Pen grows on moves under 2 pixels")
    for _ in 0..<300 { w = KP.Brushes.LeakyPen("red", nil).brush.width }
    check(w == 115, "Brushes: the Leaky Pen stops growing at π × 3 × e (canvas \(w), want 115)")
    check(KP.Brushes.LeakyPen("red", 6).brush.width == 13, "Brushes: the Leaky Pen shrinks back when it moves")

    // Prints colours an emoji: every inked pixel of the paw print comes out in the colour asked for.
    let paw = KP.Builders.Prints("rgb(255, 0, 0)", "🐾").brush
    let d = paw.getImageData(0, 0, paw.width, paw.height).data
    var solid = 0, off = 0
    var i = 0
    while i < d.count {
        if d[i + 3] == 255 { solid += 1; if d[i] != 255 || d[i + 1] != 0 || d[i + 2] != 0 { off += 1 } }
        i += 4
    }
    check(solid > 100 && off == 0, "Brushes: the paw print is printed in red (\(solid) solid pixels, \(off) not red)")
    check(paw.width < 60 && paw.height < 60, "Brushes: the paw print is cut down to its ink (\(paw.width) × \(paw.height))")
    let dot = KP.Brushes.ConnectTheDots("black", 7).brush
    check(dot.width < 30 && dot.height < 20, "Brushes: \"• 7\" is cut down to its ink (\(dot.width) × \(dot.height))")
    let blank = trimCanvas3(Canvas2D(40, 40))
    check(blank.width == 1 && blank.height == 1, "Brushes: trimming an empty canvas leaves one pixel")
}

/// lightMix (gco.js) draws its lights with arc(x, y, r, 2π, 0), which Chrome draws as a whole circle (the core's
/// arc check, in main.swift); the Mean Streak brush is made of them.
private func brCoreArc() {
    check(!brEmpty(lightMix()), "Brushes: lightMix shows its three lights")
}

/// Each unused brush and builder drawn once into its own cell, here and (the same calls) in the original.
private func brUnused() {
    fresh()
    brSteps = []
    var js: [String] = []
    let m = KP.Display.main_context
    func at(_ k: Int) -> (Double, Double) { (Double(k % 4) * 273 + 136, Double(k / 4) * 244 + 122) }
    func put(_ bf: BrushFill, _ k: Int, _ call: String, dx: Double = 0, dy: Double = 0) {
        let (x, y) = at(k)
        check(!brEmpty(bf.brush), "Brushes: \(call) drew something")
        m.drawImage(bf.brush, x + dx - bf.offset, y + dy - bf.offset)
        js.append("put(\(call), \(Int(x + dx)), \(Int(y + dy)))")
    }
    func place(_ c: Canvas2D, _ k: Int, _ call: String) {
        let (x, y) = at(k)
        check(!brEmpty(c), "Brushes: \(call) drew something")
        m.drawImage(c, x - 21, y - 21)
        js.append("m.drawImage(\(call), \(Int(x) - 21), \(Int(y) - 21))")
    }
    put(KP.Brushes.Dumbbell("rgb(0,0,255)"), 0, "B.Dumbbell('rgb(0,0,255)')")
    put(KP.Brushes.Icy("rgb(0,128,128)"), 1, "B.Icy('rgb(0,128,128)')", dy: -60)
    put(KP.Brushes.MeanStreak(30), 2, "B.MeanStreak(30)")
    put(KP.Brushes.RainbowBall(), 3, "B.RainbowBall()")
    put(KP.Brushes.RainbowBar(), 4, "B.RainbowBar()")
    put(KP.Brushes.RainbowDoughnut(), 5, "B.RainbowDoughnut()")
    for s in stride(from: 0, to: 257, by: 8) { put(KP.Brushes.Rose("rgb(128,0,128)", Double(s)), 6, "B.Rose('rgb(128,0,128)', \(s))") }
    put(KP.Brushes.Spray("rgb(255,0,0)", "rgb(0,0,255)"), 7, "B.Spray('rgb(255,0,0)', 'rgb(0,0,255)')", dx: -40)
    KP.Current.modifiedToggle = true; KP.Current.modifiedMeta = true
    js.append("Object.assign(KiddoPaint.Current, { modifiedToggle: true, modifiedMeta: true })")
    put(KP.Brushes.Spray("rgb(255,0,0)", "rgb(0,0,255)"), 7, "B.Spray('rgb(255,0,0)', 'rgb(0,0,255)')", dx: 40)
    KP.Current.modifiedToggle = false; KP.Current.modifiedMeta = false
    js.append("Object.assign(KiddoPaint.Current, { modifiedToggle: false, modifiedMeta: false })")
    place(KP.Builders.Arrow("rgb(0,100,0)", 0.5), 8, "KiddoPaint.Builders.Arrow('rgb(0,100,0)', 0.5)")
    place(KP.Builders.Rail(nil, 0.3), 9, "KiddoPaint.Builders.Rail(undefined, 0.3)")
    place(KP.Builders.Road("rgb(64,64,64)", "rgb(64,64,64)", 1.2), 10, "KiddoPaint.Builders.Road('rgb(64,64,64)', 'rgb(64,64,64)', 1.2)")
    place(KP.Builders.Road("rgb(64,64,64)", nil, 0), 11, "KiddoPaint.Builders.Road('rgb(64,64,64)', undefined, 0)")
    // trimAndFlattenCanvas: a ring on an empty canvas comes back cut to the ring, on white.
    let ring = Canvas2D(100, 100)
    ring.beginPath(); ring.arc(60, 40, 20, 0, 2 * .pi); ring.lineWidth = 4; ring.stroke()
    let flat = trimAndFlattenCanvas(ring)
    check(flat.width == 44 && flat.height == 44 && pixel(flat, 22, 22) == (255, 255, 255, 255),
          "Brushes: trimAndFlattenCanvas cuts to the ring and fills white (\(flat.width) × \(flat.height))")
    brSteps.append(["eval": "(() => { const B = KiddoPaint.Brushes, m = KiddoPaint.Display.main_context; "
                    + "const put = (bf, x, y) => m.drawImage(bf.brush, x - (bf.offset || 0), y - (bf.offset || 0)); "
                    + js.joined(separator: "; ") + "; })()"])
    brEndSheet("11-unused")
}

// MARK: Menu pictures

private func brStrip(_ items: [MenuItem]) -> Canvas2D {
    let c = Canvas2D(50 * max(1, items.count), 50)
    c.fillStyle = "rgb(240, 240, 240)"
    c.fillRect(0, 0, Double(c.width), 50)
    for (i, it) in items.enumerated() {
        let x = Double(i * 50)
        c.strokeStyle = "rgb(160, 160, 160)"
        c.strokeRect(x + 0.5, 0.5, 49, 49)
        switch it.icon {
        case .img(let p):
            let img = KPImage.named(p)
            check(img.width > 0, "Brushes: menu picture \(p) loads")
            c.drawImage(img, x + 7, 7, 36, 36)
        case .js(let f):
            let img = f()
            check(img != nil, "Brushes: menu picture for \(it.name) is drawn")
            if let img {
                let k = KPImage(img)
                check(!brEmpty({ let t = Canvas2D(k.width, k.height); t.drawImage(k, 0, 0); return t }()),
                      "Brushes: menu picture for \(it.name) has something in it")
                c.drawImage(k, x + 9, 9, 32, 32)
            }
        case .emoji(let e):
            c.font = "30px sans-serif"
            c.textAlign = "center"
            c.textBaseline = "middle"
            c.fillText(e, x + 25, 25)
        case .invisible: break
        default: check(false, "Brushes: menu choice \(it.name) has a picture of a kind this row shouldn't have")
        }
    }
    return c
}

// MARK: Speed: a long stroke with the heavier choices, timed per move

private func brTimings() {
    fresh()
    brRegister()
    let long: [(Double, Double)] = (0...40).map { (i: Int) -> (Double, Double) in
        let x: Double = 60 + Double(i) * 24
        let y: Double = 360 + 200 * sin(Double(i) / 3)
        return (x, y)
    }
    var report: [String] = []
    for name in ["Echoes", "Kaliediscope", "Zig Zag", "Swirl", "Inverter", "Geometry", "A Galaxy of Stars", "Paw Prints",
                 "3-D", "Magnifying Glass", "Spray Paint", "Bubbly", "Fuzzer"] {
        brColor(17)
        brBrushButton()
        brMenu(name)
        // The moves of stroke(), timed one by one.
        var moves: [Double] = []
        ev_canvas(ev("mousedown", long[0].0, long[0].1))
        var last = long[0]
        for p in long.dropFirst() {
            let n = max(1, Int(hypot(p.0 - last.0, p.1 - last.1) / 6))
            for k in 1...n {
                let t = Double(k) / Double(n)
                let t0 = Date()
                ev_canvas(ev("mousemove", last.0 + (p.0 - last.0) * t, last.1 + (p.1 - last.1) * t))
                moves.append(Date().timeIntervalSince(t0) * 1000)
            }
            last = p
        }
        let t0 = Date()
        ev_canvas(ev("mouseup", last.0, last.1))
        let up = Date().timeIntervalSince(t0) * 1000
        let mean = moves.reduce(0, +) / Double(moves.count), worst = moves.max() ?? 0
        report.append(String(format: "%@ %.2f/%.1f/%.0f", name, mean, worst, up))
        // An iPad draws ~60 moves a second; the Mac is about as fast as the iPad's chip. Generous limits, to catch
        // something gone badly slow rather than to time it closely.
        check(mean < 8, "Brushes speed: \(name) averages \(String(format: "%.1f", mean)) ms a move (limit 8)")
        check(up < 100, "Brushes speed: \(name) takes \(String(format: "%.0f", up)) ms to finish (limit 100)")
    }
    let t0 = Date()
    brColor(0)
    brBrushButton()
    brMenu("Tree")
    for i in 0..<5 { brTap(100 + Double(i) * 200, 700) }
    let tree = Date().timeIntervalSince(t0) * 1000 / 5
    report.append(String(format: "Tree %.0f ms a tree", tree))
    check(tree < 400, "Brushes speed: a tree takes \(String(format: "%.0f", tree)) ms (limit 400)")
    print("Brushes speed (ms a move: mean/worst/lift): " + report.joined(separator: "; "))
    save(screen(), "brushes-speed")
}

// MARK: The check

func checkBrushes() {
    brCovered = []
    for (name, cells) in brSheets { brRunSheet(name, cells) }

    // Undo swaps the last brush stroke away and back.
    let beforeUndo = KP.Display.main_canvas.snapshot()
    KP.Display.undo(true)
    check(KP.Display.main_canvas.snapshot() != beforeUndo, "Brushes: undo took the last stroke away")
    KP.Display.undo(true)
    check(KP.Display.main_canvas.snapshot() == beforeUndo, "Brushes: undo twice gives the picture back")

    brGeometryFixed()
    brUnits()
    brCoreArc()
    brUnused()

    // A short press on Spray Paint keeps the Wacky Brush's row; only the long press opens the spray row.
    fresh()
    brRegister()
    brBrushButton()
    brMenu("Spray Paint")
    check(KP.Submenu.shown == "wackybrush", "Brushes: a short press on Spray Paint keeps the brush row")

    // Every choice in both rows was drawn with.
    for it in KP.Submenu.wackybrush + KP.Submenu.spray where it.name != "spacer" {
        check(brCovered.contains(it.name), "Brushes: \(it.name) was drawn with")
    }
    check(KP.Submenu.wackybrush.count == 28, "Brushes: the brush row has Kid Pix's 28 choices (\(KP.Submenu.wackybrush.count))")
    check(KP.Submenu.spray.count == 7, "Brushes: the spray row has 6 nozzles and a gap (\(KP.Submenu.spray.count))")
    save(brStrip(KP.Submenu.wackybrush), "menu-wackybrush")
    save(brStrip(KP.Submenu.spray), "menu-spray")

    brTimings()
}
