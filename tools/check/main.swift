// The Mac mini's check of the Swift Kid Pix (no iPad needed): draws with the ported tools exactly as a finger would,
// through ev_canvas, saves what the screen would show, and checks what can be checked by machine. Pictures go to
// .cache/check/ to be looked at. Built and run by tools/check.sh.
import CoreGraphics
import Foundation

let root = URL(fileURLWithPath: CommandLine.arguments[1])          // the repo
let tag = CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : "all"
let out = root.appendingPathComponent(".cache/check/" + tag)
try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
KPImage.root = root.appendingPathComponent("ios/App/KidPix")

var failures = 0
func check(_ ok: Bool, _ what: String) {
    if !ok { failures += 1; print("FAIL: \(what)") }
}

/// Records each sound asked for, and fails if its file isn't in the app.
final class Ears: KPAudio {
    var heard: [String] = []
    func play(_ file: String) { hear(file) }
    func playFresh(_ file: String) { hear(file) }
    func play(_ file: String, then: @escaping () -> Void) { hear(file); then() }
    private func hear(_ file: String) {
        heard.append(file)
        check(FileManager.default.fileExists(atPath: KPImage.root.appendingPathComponent(file).path), "sound file \(file) exists")
    }
}
let ears = Ears()
KP.Sounds.player = ears

let W = 1094, H = 732   // the canvas on an 11-inch iPad Pro, in points
KP.Display.setup(width: W, height: H)
init_kiddo_defaults()

/// What the screen shows: white page, then the five layers.
func screen() -> Canvas2D {
    let c = Canvas2D(W, H)
    c.fillStyle = "white"
    c.fillRect(0, 0, Double(W), Double(H))
    for l in KP.Display.layers { c.drawImage(l, 0, 0) }
    return c
}

func save(_ c: Canvas2D, _ name: String) {
    try? c.png()?.write(to: out.appendingPathComponent(name + ".png"))
}

func ev(_ type: String, _ x: Double, _ y: Double) -> Ev { Ev(type: type, _x: x.rounded(), _y: y.rounded()) }

/// A finger stroke through the points, with moves in between every few pixels.
func stroke(_ pts: [(Double, Double)]) {
    guard let first = pts.first else { return }
    ev_canvas(ev("mousedown", first.0, first.1))
    var last = first
    for p in pts.dropFirst() {
        let steps = max(1, Int(hypot(p.0 - last.0, p.1 - last.1) / 6))
        for s in 1...steps {
            let t = Double(s) / Double(steps)
            ev_canvas(ev("mousemove", last.0 + (p.0 - last.0) * t, last.1 + (p.1 - last.1) * t))
        }
        last = p
    }
    ev_canvas(ev("mouseup", last.0, last.1))
}

func wave(x0: Double, y: Double, w: Double) -> [(Double, Double)] {
    (0...12).map { i in (x0 + w * Double(i) / 12, y + 10 * sin(Double(i))) }
}

func pick(_ menu: [MenuItem], _ name: String) {
    guard let item = menu.first(where: { $0.name == name }) else { check(false, "menu item \(name)"); return }
    item.handler(false)
}

func pixel(_ c: Canvas2D, _ x: Int, _ y: Int) -> (Int, Int, Int, Int) {
    let d = c.getImageData(x, y, 1, 1).data
    return (Int(d[0]), Int(d[1]), Int(d[2]), Int(d[3]))
}

/// Runs the clock, so timers (the dynamite, the doorbell…) get to fire.
func wait(_ seconds: Double) { RunLoop.main.run(until: Date().addingTimeInterval(seconds)) }

/// A blank page and Kid Pix's starting settings, for each group's checks to begin from.
func fresh() {
    for l in KP.Display.layers { l.clearRect(0, 0, Double(W), Double(H)); l.globalAlpha = 1; l.globalCompositeOperation = "source-over" }
    KP.Display.undoData = nil
    init_kiddo_defaults()
}

let started = Date()
KP.Display.clearMain()

// 1. The pencil: every size, then every texture, in a few colours.
KP.Current.tool = KP.Tools.Pencil
let pencilMenu = KP.Submenu.pencil
var y = 20.0
for (i, item) in pencilMenu.prefix(6).enumerated() {
    item.handler(false)
    KP.Current.color = KP.Colors.currentPalette()[6 + i * 3]
    stroke(wave(x0: 20, y: y, w: 300))
    y += 26
}
check(pixel(KP.Display.main_canvas, 20, 20).3 > 0, "pencil left paint where it started")
check(pixel(KP.Display.context, 20, 20).3 == 0, "pencil's scratch layer cleared after the stroke")
// Arcs end where Chrome ends them (Chromium's adjustEndAngle): a start after the end goes the long way round.
do {
    let c = Canvas2D(40, 40)
    c.beginPath(); c.arc(20, 20, 10, .pi * 2, 0, false); c.fill()
    check(pixel(c, 20, 20).3 == 255, "arc(x, y, r, 2π, 0) is a whole circle, as in Chrome")
    let h = Canvas2D(40, 40)
    h.beginPath(); h.arc(20, 20, 10, .pi, 0, false); h.fill()
    check(pixel(h, 20, 14).3 == 255 && pixel(h, 20, 26).3 == 0, "arc(x, y, r, π, 0) is the top half, as in Chrome")
    let a = Canvas2D(40, 40)
    a.beginPath(); a.arc(20, 20, 10, 0, .pi * 2, true); a.fill()
    check(pixel(a, 20, 20).3 == 255, "arc(x, y, r, 0, 2π, anticlockwise) is a whole circle, as in Chrome")
    let e = Canvas2D(40, 40)
    e.beginPath(); e.ellipse(20, 20, 12, 6, 0, .pi * 2, 0, false); e.fill()
    check(pixel(e, 20, 20).3 == 255, "ellipse from 2π to 0 is a whole ellipse, as in Chrome")
}
pick(pencilMenu, "Size 25") // Kid Pix names the size-13 pencil "Size 25"
check(KP.Tools.Pencil.size == 13, "the pencil menu keeps Kid Pix's names: \"Size 25\" sets size 13")
for (i, t) in KP.Textures.menuList.enumerated() {
    pick(pencilMenu, t.name)
    KP.Current.color = KP.Colors.currentPalette()[(i * 5) % 32]
    stroke(wave(x0: 340 + Double(i % 2) * 160, y: 20 + Double(i / 2) * 24, w: 140))
}
pick(pencilMenu, "Rainbow")
stroke(wave(x0: 20, y: 200, w: 300))

// 2. Lines, boxes and circles with textures.
KP.Current.tool = KP.Tools.Line
let lineMenu = KP.Submenu.line
pick(lineMenu, "Size 25")
for (i, t) in KP.Textures.menuList.prefix(8).enumerated() {
    pick(lineMenu, t.name)
    KP.Current.color = KP.Colors.currentPalette()[(i * 7 + 3) % 32]
    stroke([(20 + Double(i) * 40, 260), (60 + Double(i) * 40, 380)])
}
KP.Current.tool = KP.Tools.Square
for (i, t) in ["None", "Solid", "Bubbles", "Brick", "Houndstooth", "Texture ?"].enumerated() {
    pick(KP.Submenu.square, t)
    KP.Current.color = KP.Colors.currentPalette()[(i * 5 + 7) % 32]
    stroke([(360 + Double(i) * 80, 250), (420 + Double(i) * 80, 330)])
}
KP.Current.tool = KP.Tools.Circle
for (i, t) in ["None", "Solid", "Diamond", "Cross", "Chevron", "Texture ?"].enumerated() {
    pick(KP.Submenu.circle, t)
    KP.Current.color = KP.Colors.currentPalette()[(i * 5 + 9) % 32]
    stroke([(360 + Double(i) * 80, 350), (420 + Double(i) * 80, 420)])
}

// 3. The bucket: a closed circle, filled inside; the outside must stay white.
KP.Current.tool = KP.Tools.Circle
pick(KP.Submenu.circle, "None")
KP.Current.color = "rgb(0, 0, 0)"
stroke([(120, 470), (260, 610)])   // a circle 99 across, centred on (190, 540)
KP.Current.tool = KP.Tools.Flood
pick(KP.Submenu.flood, "Solid")
KP.Current.color = KP.Colors.currentPalette()[7]
ev_canvas(ev("mousedown", 190, 540)); ev_canvas(ev("mouseup", 190, 540))
let inside = pixel(KP.Display.main_canvas, 190, 540), outsideBefore = pixel(KP.Display.main_canvas, 190, 700)
check(inside.3 == 255 && inside.0 > 200 && inside.1 < 40, "bucket filled the circle red (got \(inside))")
check(outsideBefore.3 == 0, "bucket stayed inside the circle (got \(outsideBefore))")
pick(KP.Submenu.flood, "Bubbles")
KP.Current.color = KP.Colors.currentPalette()[17]
KP.Current.tool = KP.Tools.Circle
KP.Current.color = "rgb(0, 0, 0)"
stroke([(360, 470), (500, 610)])
KP.Current.tool = KP.Tools.Flood
KP.Current.color = KP.Colors.currentPalette()[17]
ev_canvas(ev("mousedown", 430, 540)); ev_canvas(ev("mouseup", 430, 540))
save(screen(), "1-pencil-line-box-circle-bucket")

// 4. The Undo Guy swaps the last change back, and back again.
let beforeUndo = KP.Display.main_canvas.snapshot()
KP.Display.undo(true)
check(KP.Display.main_canvas.snapshot() != beforeUndo, "undo changed the picture")
KP.Display.undo(true)
check(KP.Display.main_canvas.snapshot() == beforeUndo, "undo twice gives the picture back")

// 5. Menu samples: every icon each menu draws, in a strip, as the iPad will show them.
func strip(_ items: [MenuItem]) -> Canvas2D {
    let c = Canvas2D(50 * max(1, items.count), 50)
    c.fillStyle = "rgb(240, 240, 240)"
    c.fillRect(0, 0, Double(c.width), 50)
    for (i, it) in items.enumerated() {
        let x = Double(i * 50)
        c.strokeStyle = "rgb(160, 160, 160)"
        c.strokeRect(x + 0.5, 0.5, 49, 49)
        switch it.icon {
        case .img(let p): c.drawImage(KPImage.named(p), x + 7, 7, 36, 36)
        case .js(let f): if let img = f() { c.drawImage(KPImage(img), x, 0) }
        default: break
        }
    }
    return c
}
for (name, menu) in [("pencil", KP.Submenu.pencil), ("line", KP.Submenu.line), ("square", KP.Submenu.square),
                     ("circle", KP.Submenu.circle), ("flood", KP.Submenu.flood)] {
    save(strip(menu), "menu-\(name)")
    for it in menu { if case .img(let p) = it.icon { check(KPImage.named(p).width > 0, "menu picture \(p) loads") } }
}

// Each group's own checks (tools/check/<Group>Check.swift), when its folder is built.
#if CHECK_BRUSHES
fresh(); checkBrushes()
#endif
#if CHECK_ERASERS
fresh(); checkErasers()
#endif
#if CHECK_MIXERS
fresh(); checkMixers()
#endif
#if CHECK_STAMPS
fresh(); checkStamps()
#endif
#if CHECK_MAIN
fresh(); checkMain()
fresh(); checkTricks()
#endif

check(!ears.heard.isEmpty, "tools asked for sounds")
print(String(format: "check: %d sounds heard, %.1f s", ears.heard.count, Date().timeIntervalSince(started)))
if failures > 0 { print("\(failures) check(s) failed"); exit(1) }
print("all checks passed; pictures in \(out.path)")
