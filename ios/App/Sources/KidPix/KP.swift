// JS Kid Pix's core, carried into Swift under the same names (KiddoPaint.Current → KP.Current, and so on), so each tool
// file can be checked against its JavaScript original line by line. Source: github.com/vikrum/kidpix (GPL-3.0),
// js/init/kiddopaint.js, js/init/submenus.js, js/util/display.js and js/util/colors.js, at the commit in
// ios/App/KidPix/COMMIT. Every function here keeps the original's behaviour, quirks included (one undo step that
// swaps back and forth, as the Undo Guy always did).
import CoreGraphics
import Foundation

enum KP {}

/// A finger event, as Kid Pix's tools see it: where on the canvas, and which of down, move or up.
struct Ev {
    var type: String
    var _x: Double
    var _y: Double
    /// 1 for a normal press. (A mouse's right button, 3, picked the second colour; the iPad has no such thing.)
    var which = 1
}

/// What every tool answers to. Most tools only use some of the three.
protocol KPTool: AnyObject {
    func mousedown(_ ev: Ev)
    func mousemove(_ ev: Ev)
    func mouseup(_ ev: Ev)
}

extension KPTool {
    func mousedown(_ ev: Ev) {}
    func mousemove(_ ev: Ev) {}
    func mouseup(_ ev: Ev) {}
}

// MARK: The web page's clock and dice

enum JS {
    nonisolated(unsafe) private static var timers: [Int: Timer] = [:]
    nonisolated(unsafe) private static var nextID = 1

    /// Math.random()
    static func random() -> Double { Double.random(in: 0..<1) }
    /// Date.now(), in milliseconds.
    static func now() -> Double { Date().timeIntervalSince1970 * 1000 }

    @discardableResult
    static func setTimeout(_ f: @escaping () -> Void, _ ms: Double) -> Int {
        let id = nextID; nextID += 1
        let t = Timer(timeInterval: max(0.001, ms / 1000), repeats: false) { _ in
            timers[id] = nil
            f()
        }
        timers[id] = t
        RunLoop.main.add(t, forMode: .common)
        return id
    }

    @discardableResult
    static func setInterval(_ f: @escaping () -> Void, _ ms: Double) -> Int {
        let id = nextID; nextID += 1
        let t = Timer(timeInterval: max(0.004, ms / 1000), repeats: true) { _ in f() }
        timers[id] = t
        RunLoop.main.add(t, forMode: .common)
        return id
    }

    static func clearInterval(_ id: Int?) {
        guard let id else { return }
        timers[id]?.invalidate()
        timers[id] = nil
    }

    static func clearTimeout(_ id: Int?) { clearInterval(id) }

    /// Timers still waiting (checks wait for these to finish).
    static var pending: Int { timers.count }
}

// MARK: KiddoPaint.Current

extension KP {
    enum Current {
        nonisolated(unsafe) static var color = "rgb(0, 0, 0)"
        nonisolated(unsafe) static var altColor = "rgb(0, 0, 0)"
        nonisolated(unsafe) static var terColor = "rgb(0, 0, 0)"
        nonisolated(unsafe) static var tool: KPTool = KP.Tools.Pencil
        nonisolated(unsafe) static var globalAlpha = 1.0
        nonisolated(unsafe) static var scaling = 1.0
        nonisolated(unsafe) static var modified = false
        nonisolated(unsafe) static var modifiedAlt = false
        nonisolated(unsafe) static var modifiedCtrl = false
        nonisolated(unsafe) static var modifiedToggle = false
        nonisolated(unsafe) static var modifiedMeta = false
        nonisolated(unsafe) static var modifiedTilde = false
        nonisolated(unsafe) static var velToggle = false
        nonisolated(unsafe) static var multiplier = 1
        nonisolated(unsafe) static var modifiedRange = 0.0
        nonisolated(unsafe) static var modifiedAltRange = 0.0
        nonisolated(unsafe) static var modifiedCtrlRange = 0.0
        nonisolated(unsafe) static var prevEv: Ev?
        nonisolated(unsafe) static var prevEvTs = JS.now()
        nonisolated(unsafe) static var velocity = 0.0
        nonisolated(unsafe) static var velocityMultiplier = 1.0
        nonisolated(unsafe) static var ev: Ev?
    }
}

// MARK: KiddoPaint.Display: the canvases, stacked bottom to top: main, bnim, anim, preview, tmp

extension KP {
    enum Display {
        nonisolated(unsafe) static var main_canvas = Canvas2D(1, 1)
        nonisolated(unsafe) static var bnimCanvas = Canvas2D(1, 1)
        nonisolated(unsafe) static var animCanvas = Canvas2D(1, 1)
        nonisolated(unsafe) static var previewCanvas = Canvas2D(1, 1)
        /// "canvas" and "context" in Kid Pix are the scratch layer on top, where a stroke is drawn before it's kept.
        nonisolated(unsafe) static var canvas = Canvas2D(1, 1)

        static var main_context: Canvas2D { main_canvas }
        static var context: Canvas2D { canvas }
        static var previewContext: Canvas2D { previewCanvas }
        static var animContext: Canvas2D { animCanvas }
        static var bnimContext: Canvas2D { bnimCanvas }
        static var layers: [Canvas2D] { [main_canvas, bnimCanvas, animCanvas, previewCanvas, canvas] }

        nonisolated(unsafe) static var step = 0
        nonisolated(unsafe) static var undoData: Data?
        nonisolated(unsafe) static var undoOn = true
        nonisolated(unsafe) static var allowClearTmp = true
        /// Where the picture is kept between launches (Kid Pix used the browser's local storage).
        nonisolated(unsafe) static var store: ((Canvas2D) -> Void)?

        /// Makes the five canvases (init_kiddo_paint), all the same size.
        static func setup(width: Int, height: Int) {
            main_canvas = Canvas2D(width, height)
            bnimCanvas = Canvas2D(width, height)
            animCanvas = Canvas2D(width, height)
            previewCanvas = Canvas2D(width, height)
            canvas = Canvas2D(width, height)
            for c in layers { c.imageSmoothingEnabled = false }
        }

        static func clearAll() {
            _ = saveUndo()
            clearPreview()
            clearTmp()
            clearMain()
            clearLocalStorage()
        }

        static func clearMain() { main_context.clearRect(0, 0, Double(main_canvas.width), Double(main_canvas.height)) }

        static func clearTmp() {
            if allowClearTmp { context.clearRect(0, 0, Double(canvas.width), Double(canvas.height)) }
        }

        static func clearPreview() { previewContext.clearRect(0, 0, Double(canvas.width), Double(canvas.height)) }
        static func clearAnim() { animContext.clearRect(0, 0, Double(canvas.width), Double(canvas.height)) }
        static func clearBnim() { bnimContext.clearRect(0, 0, Double(canvas.width), Double(canvas.height)) }

        static func clearBeforeSaveMain() {
            if saveUndo() {
                clearMain()
                main_context.drawImage(canvas, 0, 0)
                clearTmp()
                saveToLocalStorage()
            }
        }

        static func saveMainGco(_ op: String) {
            if saveUndo() {
                let prev = main_context.globalCompositeOperation
                main_context.globalCompositeOperation = op
                main_context.drawImage(canvas, 0, 0)
                main_context.globalCompositeOperation = prev
                clearTmp()
                saveToLocalStorage()
            }
        }

        static func saveMainGcoSkipUndo(_ op: String) {
            let prev = main_context.globalCompositeOperation
            main_context.globalCompositeOperation = op
            main_context.drawImage(canvas, 0, 0)
            main_context.globalCompositeOperation = prev
            clearTmp()
            saveToLocalStorage()
        }

        static func saveMain() {
            if saveUndo() {
                main_context.drawImage(canvas, 0, 0)
                clearTmp()
                saveToLocalStorage()
            }
        }

        static func saveMainSkipUndo() {
            main_context.drawImage(canvas, 0, 0)
            clearTmp()
            saveToLocalStorage()
        }

        static func pauseUndo() { undoOn = false }
        static func resumeUndo() { undoOn = true }
        static func toggleUndo() { undoOn.toggle() }

        @discardableResult
        static func saveUndo() -> Bool {
            if undoOn { undoData = main_canvas.snapshot() }
            return undoOn
        }

        /// The Undo Guy: swaps the picture with the one before the last change (press again to swap back).
        static func undo(_ doClearMain: Bool) {
            guard let back = undoData else { return }
            let next = main_canvas.snapshot()
            if doClearMain {
                main_canvas.restore(snapshot: back)
            } else {
                // Without clearing, the old picture is drawn over the new one.
                let old = Canvas2D(main_canvas.width, main_canvas.height)
                old.restore(snapshot: back)
                main_context.drawImage(old, 0, 0)
            }
            undoData = next
            saveToLocalStorage()
        }

        static func clearLocalStorage() { store?(main_canvas) }
        static func saveToLocalStorage() { store?(main_canvas) }

        /// The saved picture, or the first-day splash (static/splash.png), as loadFromLocalStorage did.
        static func loadFromLocalStorage(_ saved: CGImage?) {
            clearMain()
            if let saved {
                main_context.drawImage(KPImage(saved), 0, 0)
            } else {
                main_context.drawImage(KPImage.named("static/splash.png"), 0, 0)
            }
        }

        static func canvasToImageData(_ c: Canvas2D) -> ImageData { c.getImageData(0, 0, c.width, c.height) }

        static func imageTypeToCanvas(_ imageData: ImageData) -> Canvas2D {
            let c = Canvas2D(imageData.width, imageData.height)
            c.putImageData(imageData, 0, 0)
            return c
        }
    }
}

// MARK: KiddoPaint.Colors

extension KP {
    enum Colors {
        enum Palette {
            static let Blank = ["rgba(0, 0, 0, 0)"]
            static let Bright = ["rgb(255,0,0)", "rgb(255,255,0)", "rgb(0,255,0)", "rgb(0,0,255)", "rgb(0,255,255)", "rgb(255,0,255)"]
            static let Basic = ["rgb(0, 0, 0)", "rgb(255, 255, 255)", "rgb(32, 32, 32)", "rgb(64, 64, 64)", "rgb(128, 128, 128)",
                                "rgb(192, 192, 192)", "rgb(128, 0, 0)", "rgb(255, 0, 0)", "rgb(128, 128, 0)", "rgb(255, 255, 1)",
                                "rgb(0, 64, 64)", "rgb(0, 100, 0)", "rgb(0, 128, 0)", "rgb(0, 255, 0)", "rgb(0, 128, 128)",
                                "rgb(128, 255, 255)", "rgb(0, 0, 128)", "rgb(0, 0, 255)", "rgb(0, 64, 128)", "rgb(0, 128, 255)",
                                "rgb(128, 0, 255)", "rgb(128, 128, 255)", "rgb(128, 0, 128)", "rgb(255, 0, 255)", "rgb(128, 0, 64)",
                                "rgb(255, 0, 128)", "rgb(73, 61, 38)", "rgb(136, 104, 67)", "rgb(128, 64, 0)", "rgb(255, 128, 64)",
                                "rgb(225, 135, 0)", "rgb(255, 195, 30)"]
            static let Endesga = ["rgb(24,20,37)", "rgb(255,255,255)", "rgb(190,74,47)", "rgb(215,118,67)", "rgb(234,212,170)",
                                  "rgb(228,166,114)", "rgb(184,111,80)", "rgb(115,62,57)", "rgb(62,39,49)", "rgb(162,38,51)",
                                  "rgb(228,59,68)", "rgb(247,118,34)", "rgb(254,174,52)", "rgb(254,231,97)", "rgb(99,199,77)",
                                  "rgb(62,137,72)", "rgb(38,92,66)", "rgb(25,60,62)", "rgb(18,78,137)", "rgb(0,153,219)",
                                  "rgb(44,232,245)", "rgb(192,203,220)", "rgb(139,155,180)", "rgb(90,105,136)", "rgb(58,68,102)",
                                  "rgb(38,43,68)", "rgb(255,0,68)", "rgb(104,56,108)", "rgb(181,80,136)", "rgb(246,117,122)",
                                  "rgb(232,183,150)", "rgb(194,133,105)"]
            static let DawnBringer = ["rgb(0, 0, 0)", "rgb(255, 255, 255)", "rgb(34,32,52)", "rgb(69,40,60)", "rgb(102,57,49)",
                                      "rgb(143,86,59)", "rgb(223,113,38)", "rgb(217,160,102)", "rgb(238,195,154)", "rgb(251,242,54)",
                                      "rgb(153,229,80)", "rgb(106,190,48)", "rgb(55,148,110)", "rgb(75,105,47)", "rgb(82,75,36)",
                                      "rgb(50,60,57)", "rgb(63,63,116)", "rgb(48,96,130)", "rgb(91,110,225)", "rgb(99,155,255)",
                                      "rgb(95,205,228)", "rgb(203,219,252)", "rgb(155,173,183)", "rgb(132,126,135)", "rgb(105,106,106)",
                                      "rgb(89,86,82)", "rgb(118,66,138)", "rgb(172,50,50)", "rgb(217,87,99)", "rgb(215,123,186)",
                                      "rgb(143,151,74)", "rgb(138,111,48)"]
            static let Pastels = ["#84dcce", "#e8a2bd", "#9dd9b3", "#e5b8e7", "#d2f5c1", "#b8abe1", "#e0d59c", "#87afd9", "#f0b097",
                                  "#7cdfea", "#f7abb0", "#5cbbb7", "#cc9dc6", "#aed09e", "#f3daff", "#baab79", "#acd6ff", "#c5a780",
                                  "#5bb8cf", "#d1a189", "#acf9ff", "#c1a4b0", "#c8fff6", "#9eadbf", "#fffbe2", "#a6ada7", "#e5fff7",
                                  "#a7af93", "#dfe5ff", "#ffdfcb", "#fff5f8", "#ffe3ed"]
            static let Pinks = ["#d170e6", "#984060", "#9d6fe8", "#e02f87", "#6d4bba", "#ea90b4", "#8a4bc8", "#e9a6db", "#9935b8",
                                "#ba749c", "#b032a2", "#d6a5f2", "#b32c7c", "#a78ad1", "#af3b70", "#785bae", "#e969a2", "#72619d",
                                "#db49af", "#864b6f", "#e97ad3", "#704889", "#c1589b", "#76409a", "#9a4876", "#9c52b5", "#8c588c",
                                "#9c3d92", "#ba76b1", "#8c468c", "#b672c7", "#9166aa"]
            static let Blues = ["#52e2ff", "#0065cd", "#83fae3", "#0e59ac", "#01ecf1", "#6d91fd", "#5cc4b1", "#596fbb", "#41ebff",
                                "#0065a6", "#8df0fd", "#6b7abc", "#00988c", "#91a6ff", "#02c0c2", "#8cb0ff", "#46adb2", "#007cc5",
                                "#02d8fd", "#476c9c", "#5ed5ff", "#006994", "#a3bdff", "#00a6c5", "#9ba6dd", "#69cae1", "#57b1ff",
                                "#009dc4", "#6ec0ff", "#588cbb", "#00aeeb", "#0098dc"]
            static let Greyscale = (0..<32).map { i -> String in
                let v = [0, 8, 16, 24, 32, 40, 48, 56, 64, 72, 80, 88, 96, 104, 112, 120, 128, 136, 144, 152, 160, 168, 176, 184,
                         192, 200, 208, 216, 224, 232, 242, 255][i]
                return "rgb(\(v), \(v), \(v))"
            }
            static let CyanMagenta = ["#22FFFF", "#44FFFF", "#2AF7FF", "#31F0FF", "#39E8FF", "#40E1FF", "#48D9FF", "#50D1FF",
                                      "#57CAFF", "#5FC2FF", "#67BAFF", "#6EB3FF", "#76ABFF", "#7DA4FF", "#859CFF", "#8D94FF",
                                      "#948DFF", "#9C85FF", "#A47DFF", "#AB76FF", "#B36EFF", "#BA67FF", "#C25FFF", "#CA57FF",
                                      "#D150FF", "#D948FF", "#E140FF", "#E839FF", "#F031FF", "#F72AFF", "#FF88FF", "#FF22FF"]
        }

        static let All = [Palette.Basic, Palette.DawnBringer, Palette.Endesga, Palette.Pastels, Palette.Pinks, Palette.Blues,
                          Palette.CyanMagenta, Palette.Greyscale]
        nonisolated(unsafe) static var PaletteNumber = 0
        nonisolated(unsafe) static var colorStep = 0

        static func currentPalette() -> [String] { All[PaletteNumber] }

        static func rainbowPalette() -> [String] {
            if PaletteNumber == 0 { return ["red", "orange", "yellow", "green", "blue", "purple", "violet"] }
            let c = currentPalette(), o = PaletteNumber % 2
            return [c[0 + o], c[4 + o], c[8 + o], c[12 + o], c[16 + o], c[20 + o], c[30 + o]]
        }

        @discardableResult
        static func nextPalette() -> [String] {
            PaletteNumber += 1
            if PaletteNumber >= All.count { PaletteNumber = 0 }
            return currentPalette()
        }

        @discardableResult
        static func prevPalette() -> [String] {
            PaletteNumber -= 1
            if PaletteNumber < 0 { PaletteNumber = All.count - 1 }
            return currentPalette()
        }

        static func nextColor() -> String { Palette.Bright[KP.Display.step % Palette.Bright.count] }
        static func randomColor() -> String { Palette.Bright[Int(floor(JS.random() * Double(Palette.Bright.count)))] }

        static func getAndIncColorStep() -> Int {
            colorStep += 1
            return colorStep
        }

        static func nextAllColor() -> String {
            let pal = currentPalette()
            return pal[getAndIncColorStep() % pal.count]
        }

        static func randomAllColor() -> String {
            let pal = currentPalette()
            return pal[Int(floor(JS.random() * Double(pal.count)))]
        }
    }
}

/// getColorIndicesForCoord (js/util/colors.js)
func getColorIndicesForCoord(_ x: Int, _ y: Int, _ width: Int) -> [Int] {
    let red = y * (width * 4) + x * 4
    return [red, red + 1, red + 2, red + 3]
}

// MARK: Submenus (js/init/submenus.js): each tool's row of choices

enum MenuIcon {
    case img(String)                     // a picture from img/
    case js(() -> CGImage?)              // drawn by code (a texture's sample, say)
    case text(String)
    case emoji(String)
    case sprite(sheet: String, col: Int, row: Int)
    case invisible                       // a gap
}

struct MenuItem {
    var name: String
    var icon: MenuIcon
    /// The tap. `long` is a long press (the web's right click, which some choices use to go backwards).
    var handler: (_ long: Bool) -> Void
}

extension KP {
    enum Submenu {
        nonisolated(unsafe) static var menus: [String: () -> [MenuItem]] = [:]
        /// The row showing now, and what to tell when it changes (the screen redraws it).
        nonisolated(unsafe) static var shown = ""
        nonisolated(unsafe) static var onChange: (() -> Void)?
    }
}

/// show_generic_submenu: shows a tool's row of choices.
func show_generic_submenu(_ name: String) {
    guard KP.Submenu.menus[name] != nil else { return }
    reset_ranges()
    KP.Submenu.shown = name
    KP.Submenu.onChange?()
}

func reset_ranges() {
    KP.Current.multiplier = 1
    KP.Current.modifiedRange = 0
    KP.Current.modifiedAltRange = 0
    KP.Current.modifiedCtrlRange = 0
    KP.Current.modifiedToggle = false
    KP.Current.velToggle = false
    KP.Current.modifiedMeta = false
    KP.Current.modifiedTilde = false
}

func init_kiddo_defaults() {
    KP.Current.color = KP.Colors.currentPalette()[0]
    KP.Current.altColor = KP.Colors.currentPalette()[0]
    KP.Current.terColor = KP.Colors.currentPalette()[0]
    KP.Current.tool = KP.Tools.Pencil
    KP.Current.globalAlpha = 1.0
    KP.Current.scaling = 1
    KP.Display.step = 0
    KP.Current.modified = false
    KP.Current.modifiedAlt = false
    KP.Current.modifiedCtrl = false
    KP.Current.modifiedToggle = false
    KP.Current.modifiedMeta = false
    KP.Current.modifiedTilde = false
    KP.Current.velToggle = false
    KP.Alphabet.page = 1
    KP.Stamps.page = 0
    KP.Sprite.page = 0
    KP.Current.multiplier = 1
    KP.Current.prevEv = nil
    KP.Current.prevEvTs = JS.now()
    KP.Current.velocity = 0
    KP.Current.velocityMultiplier = 1
    reset_ranges()
}

// MARK: Events (ev_canvas, common_ev_proc)

/// Every finger event goes through here to the current tool, as in Kid Pix.
func ev_canvas(_ e: Ev) {
    var ev = e
    KP.Display.step += 1
    KP.Display.clearPreview()
    KP.Current.ev = ev
    let tool = KP.Current.tool
    switch ev.type {
    case "mousedown": tool.mousedown(ev)
    case "mousemove": tool.mousemove(ev)
    case "mouseup": tool.mouseup(ev)
    default: break
    }
    ev.type = e.type
    common_ev_proc(ev)
    KP.Current.prevEv = ev
    KP.Current.prevEvTs = JS.now()
}

func common_ev_proc(_ ev: Ev) {
    guard let prev = KP.Current.prevEv else { return }
    let dist = distanceBetween(prev, ev)
    let tsdelta = (JS.now() - KP.Current.prevEvTs) + 1
    let velocity = dist / tsdelta * 1000.0
    KP.Current.velocity = velocity
    KP.Current.velocityMultiplier = velocity > 1000 ? velocity / 1000 : 1.0
    if KP.Current.velToggle { KP.Current.scaling = KP.Current.velocityMultiplier }
}

// MARK: Namespaces the tool files add to (KiddoPaint.Brushes, .Builders, .Stamps, .Alphabet, .Sprite)

extension KP {
    enum Brushes {}
    enum Builders {}
    enum Stamps {}
    enum Alphabet {}
    enum Sprite {
        /// The row of the sprite sheet the stamp menu shows (submenus/sprites.js pages through it).
        nonisolated(unsafe) static var page = 0
    }
}

/// What a brush function gives the brush tools: a picture to stamp, and where. Kid Pix's brushes return
/// { brush: canvas, offset: n } (stamp centred, offset back by n), { brush, abspos: {x, y} } (stamp at a fixed place)
/// or { brush, inplace: true }. An offset of 0 counts as no offset, as `if (brushFill.offset)` does in JavaScript.
struct BrushFill {
    var brush: Canvas2D
    var offset: Double = 0
    var abspos: CGPoint? = nil
    var inplace = false
}
