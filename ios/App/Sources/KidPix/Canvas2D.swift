// The web page canvas's drawing commands (fillStyle, arc, drawImage, getImageData, createPattern…), written on Core
// Graphics, so JS Kid Pix's tools can be carried into Swift line by line and draw the same pictures. Only what Kid
// Pix uses. Coordinates run from the top left, y down, as on the web; one canvas pixel is one iPad point.
import CoreGraphics
import CoreText
import Foundation
import ImageIO

// MARK: Colours written the CSS way

enum CSS {
    nonisolated(unsafe) private static var cache: [String: RGBA] = [:]

    static let named: [String: UInt32] = [
        "black": 0x000000, "white": 0xffffff, "red": 0xff0000, "orange": 0xffa500, "yellow": 0xffff00,
        "green": 0x008000, "blue": 0x0000ff, "purple": 0x800080, "violet": 0xee82ee, "pink": 0xffc0cb,
        "gray": 0x808080, "grey": 0x808080, "cyan": 0x00ffff, "magenta": 0xff00ff, "brown": 0xa52a2a,
        "gold": 0xffd700, "silver": 0xc0c0c0, "lime": 0x00ff00, "navy": 0x000080, "teal": 0x008080,
        "maroon": 0x800000, "olive": 0x808000, "indigo": 0x4b0082, "aqua": 0x00ffff, "fuchsia": 0xff00ff,
        "lightblue": 0xadd8e6, "lightgray": 0xd3d3d3, "lightgrey": 0xd3d3d3, "darkgray": 0xa9a9a9, "darkgrey": 0xa9a9a9,
        "skyblue": 0x87ceeb, "darkgreen": 0x006400, "darkred": 0x8b0000, "darkblue": 0x00008b,
    ]

    /// Any CSS colour Kid Pix writes: names, #rgb, #rrggbb, rgb(), rgba(), hsl(), hsla(). Unknown → black.
    static func color(_ s: String) -> RGBA {
        if let c = cache[s] { return c }
        let c = parse(s) ?? RGBA(r: 0, g: 0, b: 0)
        if cache.count > 4000 { cache.removeAll() }
        cache[s] = c
        return c
    }

    static func parse(_ raw: String) -> RGBA? {
        let s = raw.trimmingCharacters(in: .whitespaces).lowercased()
        if s == "transparent" { return RGBA(r: 0, g: 0, b: 0, a: 0) }
        if let v = named[s] { return hex(v) }
        if s.hasPrefix("#") {
            let h = String(s.dropFirst())
            guard let v = UInt64(h, radix: 16) else { return nil }
            switch h.count {
            case 3: return RGBA(r: Double((v >> 8) & 0xf) / 15, g: Double((v >> 4) & 0xf) / 15, b: Double(v & 0xf) / 15)
            case 4: return RGBA(r: Double((v >> 12) & 0xf) / 15, g: Double((v >> 8) & 0xf) / 15, b: Double((v >> 4) & 0xf) / 15, a: Double(v & 0xf) / 15)
            case 6: return hex(UInt32(v))
            case 8: return RGBA(r: Double((v >> 24) & 0xff) / 255, g: Double((v >> 16) & 0xff) / 255, b: Double((v >> 8) & 0xff) / 255, a: Double(v & 0xff) / 255)
            default: return nil
            }
        }
        guard let open = s.firstIndex(of: "("), let close = s.lastIndex(of: ")") else { return nil }
        let fn = s[..<open].trimmingCharacters(in: .whitespaces)
        let parts = s[s.index(after: open)..<close]
            .replacingOccurrences(of: "/", with: " ")
            .split(whereSeparator: { $0 == "," || $0 == " " })
            .map { String($0) }
        func num(_ i: Int, _ scale: Double) -> Double {
            guard i < parts.count else { return i == 3 ? 1 : 0 }
            let p = parts[i]
            if p.hasSuffix("%") { return (Double(p.dropLast()) ?? 0) / 100 * scale }
            return Double(p) ?? 0
        }
        func alpha() -> Double { parts.count > 3 ? max(0, min(1, num(3, 1))) : 1 }
        if fn.hasPrefix("rgb") {
            return RGBA(r: clamp01(num(0, 255) / 255), g: clamp01(num(1, 255) / 255), b: clamp01(num(2, 255) / 255), a: alpha())
        }
        if fn.hasPrefix("hsl") {
            let h = (Double(parts.first?.replacingOccurrences(of: "deg", with: "") ?? "0") ?? 0) / 360
            let sat = clamp01(num(1, 1)), light = clamp01(num(2, 1))
            let (r, g, b) = hsl(h, sat, light)
            return RGBA(r: r, g: g, b: b, a: alpha())
        }
        return nil
    }

    static func hex(_ v: UInt32) -> RGBA {
        RGBA(r: Double((v >> 16) & 0xff) / 255, g: Double((v >> 8) & 0xff) / 255, b: Double(v & 0xff) / 255)
    }

    static func hsl(_ h: Double, _ s: Double, _ l: Double) -> (Double, Double, Double) {
        if s == 0 { return (l, l, l) }
        func hue(_ p: Double, _ q: Double, _ t0: Double) -> Double {
            var t = t0
            if t < 0 { t += 1 }
            if t > 1 { t -= 1 }
            if t < 1.0 / 6 { return p + (q - p) * 6 * t }
            if t < 1.0 / 2 { return q }
            if t < 2.0 / 3 { return p + (q - p) * (2.0 / 3 - t) * 6 }
            return p
        }
        let hh = h - floor(h)
        let q = l < 0.5 ? l * (1 + s) : l + s - l * s
        let p = 2 * l - q
        return (hue(p, q, hh + 1.0 / 3), hue(p, q, hh), hue(p, q, hh - 1.0 / 3))
    }

    static func clamp01(_ v: Double) -> Double { max(0, min(1, v)) }
}

// MARK: Pictures from the app's folder

/// A picture Kid Pix loads by file name ("img/kp-m_27.png").
final class KPImage: ImageSource {
    let cgImage: CGImage?
    var width: Int { cgImage?.width ?? 0 }
    var height: Int { cgImage?.height ?? 0 }
    init(_ img: CGImage?) { cgImage = img }

    nonisolated(unsafe) static var root: URL = Bundle.main.resourceURL!.appendingPathComponent("KidPix")
    nonisolated(unsafe) private static var cache: [String: KPImage] = [:]

    static func named(_ path: String) -> KPImage {
        if let i = cache[path] { return i }
        let url = root.appendingPathComponent(path)
        var img: CGImage?
        if let src = CGImageSourceCreateWithURL(url as CFURL, nil) { img = CGImageSourceCreateImageAtIndex(src, 0, nil) }
        let k = KPImage(img)
        cache[path] = k
        return k
    }
}

protocol ImageSource: AnyObject {
    var cgImage: CGImage? { get }
    var width: Int { get }
    var height: Int { get }
}

// MARK: Styles

final class CanvasPattern {
    /// Stored upside down, so tiling it in the turned context draws it the right way up.
    let image: CGImage
    let w: Int, h: Int
    let repeats: Bool
    init?(_ src: ImageSource, _ repetition: String) {
        guard let img = src.cgImage, img.width > 0, img.height > 0 else { return nil }
        w = img.width; h = img.height
        repeats = repetition != "no-repeat"
        let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                          space: Bitmap.space, bitmapInfo: Bitmap.info)!
        c.translateBy(x: 0, y: CGFloat(h))
        c.scaleBy(x: 1, y: -1)
        c.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
        image = c.makeImage()!
    }
}

final class CanvasGradient {
    enum Kind { case linear(CGPoint, CGPoint), radial(CGPoint, CGFloat, CGPoint, CGFloat) }
    let kind: Kind
    var stops: [(Double, RGBA)] = []
    init(_ k: Kind) { kind = k }
    func addColorStop(_ offset: Double, _ color: String) { stops.append((max(0, min(1, offset)), CSS.color(color))) }

    var cg: CGGradient? {
        let s = stops.sorted { $0.0 < $1.0 }
        guard !s.isEmpty else { return nil }
        let colors = s.map { $0.1.cg } as CFArray
        var locs = s.map { CGFloat($0.0) }
        return CGGradient(colorsSpace: Bitmap.space, colors: colors, locations: &locs)
    }
}

enum Style: ExpressibleByStringLiteral {
    case color(RGBA)
    case pattern(CanvasPattern)
    case gradient(CanvasGradient)

    init(stringLiteral s: String) { self = .color(CSS.color(s)) }
    static func css(_ s: String) -> Style { .color(CSS.color(s)) }
    static func pat(_ p: CanvasPattern?) -> Style { p.map { .pattern($0) } ?? .color(RGBA(r: 0, g: 0, b: 0)) }
}

/// What getImageData gives: bytes R G B A per pixel, not premultiplied, as on the web.
final class ImageData {
    let width: Int, height: Int
    var data: [UInt8]
    init(_ w: Int, _ h: Int) { width = max(1, w); height = max(1, h); data = [UInt8](repeating: 0, count: width * height * 4) }
}

struct TextMetrics { let width: Double }

// MARK: The canvas

final class Canvas2D: ImageSource {
    private(set) var px: UnsafeMutablePointer<UInt32>
    private(set) var cg: CGContext
    private var w: Int, h: Int
    /// Set by every drawing command; the screen clears it when it shows the canvas.
    var dirty = true

    struct State {
        var fillStyle: Style = .color(RGBA(r: 0, g: 0, b: 0))
        var strokeStyle: Style = .color(RGBA(r: 0, g: 0, b: 0))
        var lineWidth = 1.0
        var lineCap = "butt"
        var lineJoin = "miter"
        var globalAlpha = 1.0
        var globalCompositeOperation = "source-over"
        var transform = CGAffineTransform.identity
        var font = "10px sans-serif"
        var textAlign = "start"
        var textBaseline = "alphabetic"
        var imageSmoothingEnabled = true
        var lineDash: [Double] = []
        var lineDashOffset = 0.0
        var shadowBlur = 0.0
        var shadowColor = "rgba(0, 0, 0, 0)"
        var shadowOffsetX = 0.0
        var shadowOffsetY = 0.0
    }
    private var state = State()
    private var stack: [State] = []
    private var path = CGMutablePath()

    init(_ width: Int, _ height: Int) {
        w = max(1, width); h = max(1, height)
        (px, cg) = Canvas2D.make(w, h)
    }

    deinit { px.deallocate() }

    private static func make(_ w: Int, _ h: Int) -> (UnsafeMutablePointer<UInt32>, CGContext) {
        let p = UnsafeMutablePointer<UInt32>.allocate(capacity: w * h)
        p.initialize(repeating: 0, count: w * h)
        let c = CGContext(data: p, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                          space: Bitmap.space, bitmapInfo: Bitmap.info)!
        c.translateBy(x: 0, y: CGFloat(h))
        c.scaleBy(x: 1, y: -1)
        return (p, c)
    }

    /// Setting either size, even to the same value, clears the canvas and its settings, as on the web.
    var width: Int {
        get { w }
        set { resize(newValue, h) }
    }
    var height: Int {
        get { h }
        set { resize(w, newValue) }
    }

    func resize(_ nw: Int, _ nh: Int) {
        px.deallocate()
        w = max(1, nw); h = max(1, nh)
        (px, cg) = Canvas2D.make(w, h)
        state = State(); stack = []; path = CGMutablePath()
        dirty = true
    }

    func getContext(_ kind: String = "2d") -> Canvas2D { self }
    var canvas: Canvas2D { self }
    var cgImage: CGImage? { cg.makeImage() }

    // Settings, by their web names.
    var fillStyle: Style { get { state.fillStyle } set { state.fillStyle = newValue } }
    var strokeStyle: Style { get { state.strokeStyle } set { state.strokeStyle = newValue } }
    var lineWidth: Double { get { state.lineWidth } set { if newValue > 0 && newValue.isFinite { state.lineWidth = newValue } } }
    var lineCap: String { get { state.lineCap } set { state.lineCap = newValue } }
    var lineJoin: String { get { state.lineJoin } set { state.lineJoin = newValue } }
    var globalAlpha: Double { get { state.globalAlpha } set { if newValue >= 0 && newValue <= 1 { state.globalAlpha = newValue } } }
    var globalCompositeOperation: String {
        get { state.globalCompositeOperation }
        set { if Canvas2D.blend(newValue) != nil { state.globalCompositeOperation = newValue } }
    }
    var font: String { get { state.font } set { state.font = newValue } }
    var textAlign: String { get { state.textAlign } set { state.textAlign = newValue } }
    var textBaseline: String { get { state.textBaseline } set { state.textBaseline = newValue } }
    var imageSmoothingEnabled: Bool { get { state.imageSmoothingEnabled } set { state.imageSmoothingEnabled = newValue } }
    var shadowBlur: Double { get { state.shadowBlur } set { state.shadowBlur = newValue } }
    var shadowColor: String { get { state.shadowColor } set { state.shadowColor = newValue } }
    var shadowOffsetX: Double { get { state.shadowOffsetX } set { state.shadowOffsetX = newValue } }
    var shadowOffsetY: Double { get { state.shadowOffsetY } set { state.shadowOffsetY = newValue } }
    var lineDashOffset: Double { get { state.lineDashOffset } set { state.lineDashOffset = newValue } }
    func setLineDash(_ d: [Double]) { state.lineDash = d.count % 2 == 1 ? d + d : d }
    func getLineDash() -> [Double] { state.lineDash }

    func save() {
        stack.append(state)
        cg.saveGState()
    }

    func restore() {
        guard let s = stack.popLast() else { return }
        state = s
        cg.restoreGState()
    }

    // MARK: Transforms (applied to points as paths are built, as on the web)

    func translate(_ x: Double, _ y: Double) { state.transform = CGAffineTransform(translationX: x, y: y).concatenating(state.transform) }
    func rotate(_ a: Double) { state.transform = CGAffineTransform(rotationAngle: a).concatenating(state.transform) }
    func scale(_ x: Double, _ y: Double) { state.transform = CGAffineTransform(scaleX: x, y: y).concatenating(state.transform) }
    func setTransform(_ a: Double, _ b: Double, _ c: Double, _ d: Double, _ e: Double, _ f: Double) {
        state.transform = CGAffineTransform(a: a, b: b, c: c, d: d, tx: e, ty: f)
    }
    func resetTransform() { state.transform = .identity }
    func transform(_ a: Double, _ b: Double, _ c: Double, _ d: Double, _ e: Double, _ f: Double) {
        state.transform = CGAffineTransform(a: a, b: b, c: c, d: d, tx: e, ty: f).concatenating(state.transform)
    }

    private func T(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y).applying(state.transform) }

    // MARK: Paths

    func beginPath() { path = CGMutablePath() }
    func moveTo(_ x: Double, _ y: Double) { path.move(to: T(x, y)) }
    func lineTo(_ x: Double, _ y: Double) {
        if path.isEmpty { path.move(to: T(x, y)) } else { path.addLine(to: T(x, y)) }
    }
    func closePath() { if !path.isEmpty { path.closeSubpath() } }
    func quadraticCurveTo(_ cx: Double, _ cy: Double, _ x: Double, _ y: Double) {
        if path.isEmpty { path.move(to: T(cx, cy)) }
        path.addQuadCurve(to: T(x, y), control: T(cx, cy))
    }
    func bezierCurveTo(_ c1x: Double, _ c1y: Double, _ c2x: Double, _ c2y: Double, _ x: Double, _ y: Double) {
        if path.isEmpty { path.move(to: T(c1x, c1y)) }
        path.addCurve(to: T(x, y), control1: T(c1x, c1y), control2: T(c2x, c2y))
    }
    func rect(_ x: Double, _ y: Double, _ rw: Double, _ rh: Double) {
        path.addRect(CGRect(x: x, y: y, width: rw, height: rh), transform: state.transform)
    }
    /// Angles in radians; anticlockwise as on the web (y runs down, so "clockwise" turns the way a clock does).
    /// Where an arc really ends, as Chrome works it out (adjustEndAngle in Chromium's canvas path code): a sweep of a
    /// whole turn or more is one full circle, and an end "behind" the start goes round the long way. So
    /// arc(x, y, r, 2π, 0) is a whole circle, as on the web; Core Graphics alone draws nothing.
    private func adjustEndAngle(_ start: Double, _ end: Double, _ anticlockwise: Bool) -> Double {
        let twoPi = 2 * Double.pi
        if !anticlockwise, end - start >= twoPi { return start + twoPi }
        if anticlockwise, start - end >= twoPi { return start - twoPi }
        if !anticlockwise, start > end { return start + (twoPi - fmod(start - end, twoPi)) }
        if anticlockwise, start < end { return start - (twoPi - fmod(end - start, twoPi)) }
        return end
    }
    func arc(_ x: Double, _ y: Double, _ r: Double, _ start: Double, _ end: Double, _ anticlockwise: Bool = false) {
        guard r >= 0, r.isFinite else { return }
        let e = adjustEndAngle(start, end, anticlockwise)
        path.addArc(center: CGPoint(x: x, y: y), radius: r, startAngle: start, endAngle: e, clockwise: anticlockwise,
                    transform: state.transform)
    }
    func ellipse(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double, _ rot: Double, _ start: Double, _ end: Double, _ anticlockwise: Bool = false) {
        guard rx >= 0, ry >= 0 else { return }
        let t = CGAffineTransform(scaleX: max(rx, 1e-9), y: max(ry, 1e-9))
            .concatenating(CGAffineTransform(rotationAngle: rot))
            .concatenating(CGAffineTransform(translationX: x, y: y))
            .concatenating(state.transform)
        let e = adjustEndAngle(start, end, anticlockwise)
        path.addArc(center: .zero, radius: 1, startAngle: start, endAngle: e, clockwise: anticlockwise, transform: t)
    }

    func fill(_ rule: String = "nonzero") { paint(path, fill: true, evenOdd: rule == "evenodd") }
    func stroke() { paint(path, fill: false) }
    func clip() {
        cg.addPath(path)
        cg.clip()
    }

    func fillRect(_ x: Double, _ y: Double, _ rw: Double, _ rh: Double) {
        let p = CGMutablePath()
        p.addRect(CGRect(x: x, y: y, width: rw, height: rh).standardized, transform: state.transform)
        paint(p, fill: true)
    }

    func strokeRect(_ x: Double, _ y: Double, _ rw: Double, _ rh: Double) {
        let p = CGMutablePath()
        p.addRect(CGRect(x: x, y: y, width: rw, height: rh).standardized, transform: state.transform)
        paint(p, fill: false)
    }

    func clearRect(_ x: Double, _ y: Double, _ rw: Double, _ rh: Double) {
        if state.transform.isIdentity, x <= 0, y <= 0, x + rw >= Double(w), y + rh >= Double(h) {
            px.update(repeating: 0, count: w * h)
            dirty = true
            return
        }
        cg.saveGState()
        cg.setBlendMode(.clear)
        cg.addPath(CGPath(rect: CGRect(x: x, y: y, width: rw, height: rh).standardized, transform: [state.transform]))
        cg.fillPath()
        cg.restoreGState()
        dirty = true
    }

    // MARK: Painting a path

    static func blend(_ op: String) -> CGBlendMode? {
        switch op {
        case "source-over": return .normal
        case "lighter": return .plusLighter
        case "destination-out": return .destinationOut
        case "destination-over": return .destinationOver
        case "source-atop": return .sourceAtop
        case "source-in": return .sourceIn
        case "source-out": return .sourceOut
        case "destination-in": return .destinationIn
        case "destination-atop": return .destinationAtop
        case "xor": return .xor
        case "copy": return .copy
        case "multiply": return .multiply
        case "screen": return .screen
        case "overlay": return .overlay
        case "darken": return .darken
        case "lighten": return .lighten
        case "color-dodge": return .colorDodge
        case "color-burn": return .colorBurn
        case "hard-light": return .hardLight
        case "soft-light": return .softLight
        case "difference": return .difference
        case "exclusion": return .exclusion
        case "hue": return .hue
        case "saturation": return .saturation
        case "color": return .color
        case "luminosity": return .luminosity
        default: return nil
        }
    }

    /// Alpha, blend and shadow for the next thing drawn.
    private func compositing() {
        cg.setAlpha(state.globalAlpha)
        cg.setBlendMode(Canvas2D.blend(state.globalCompositeOperation) ?? .normal)
        let sc = CSS.color(state.shadowColor)
        if sc.a > 0, state.shadowBlur > 0 || state.shadowOffsetX != 0 || state.shadowOffsetY != 0 {
            cg.setShadow(offset: CGSize(width: state.shadowOffsetX, height: -state.shadowOffsetY), blur: state.shadowBlur, color: sc.cg)
        }
    }

    private func lineSettings() {
        cg.setLineWidth(state.lineWidth)
        cg.setLineCap(state.lineCap == "round" ? .round : state.lineCap == "square" ? .square : .butt)
        cg.setLineJoin(state.lineJoin == "round" ? .round : state.lineJoin == "bevel" ? .bevel : .miter)
        if state.lineDash.isEmpty { cg.setLineDash(phase: 0, lengths: []) } else {
            cg.setLineDash(phase: state.lineDashOffset, lengths: state.lineDash.map { CGFloat($0) })
        }
    }

    /// The whole-canvas blends ("source-in" and the like) wipe what lies outside the shape on the web; Core Graphics
    /// leaves it. For those, the shape is drawn on its own layer and laid over the whole canvas.
    private var wholeCanvasBlend: Bool {
        ["source-in", "source-out", "destination-in", "destination-atop", "copy"].contains(state.globalCompositeOperation)
    }

    private func paint(_ p: CGPath, fill: Bool, evenOdd: Bool = false) {
        if p.isEmpty { return }
        if wholeCanvasBlend {
            let layer = Canvas2D(w, h)
            layer.state = state
            layer.state.globalCompositeOperation = "source-over"
            layer.state.globalAlpha = 1
            layer.path = CGMutablePath()
            layer.path.addPath(p)
            if fill { layer.fill(evenOdd ? "evenodd" : "nonzero") } else { layer.stroke() }
            let keepT = state.transform
            state.transform = .identity
            drawImage(layer, 0, 0)
            state.transform = keepT
            return
        }
        let style = fill ? state.fillStyle : state.strokeStyle
        cg.saveGState()
        compositing()
        let t = state.transform
        switch style {
        case .color(let c):
            if fill {
                cg.setFillColor(c.cg)
                cg.addPath(p)
                cg.fillPath(using: evenOdd ? .evenOdd : .winding)
            } else {
                cg.setStrokeColor(c.cg)
                strokePath(p, t)
            }
        case .pattern, .gradient:
            if fill {
                cg.addPath(p)
                cg.clip(using: evenOdd ? .evenOdd : .winding)
            } else {
                cg.concatenate(t)
                addUntransformed(p, t)
                lineSettings()
                cg.replacePathWithStrokedPath()
                cg.concatenate(t.inverted())
                cg.clip()
            }
            cg.concatenate(t)
            if case .pattern(let pat) = style {
                if pat.repeats {
                    let bounds = p.boundingBoxOfPath.applying(t.inverted())
                    // Tile only what the shape covers, from the pattern's own grid.
                    let x0 = floor(bounds.minX / CGFloat(pat.w)) * CGFloat(pat.w)
                    let y0 = floor(bounds.minY / CGFloat(pat.h)) * CGFloat(pat.h)
                    cg.translateBy(x: x0, y: y0)
                    cg.draw(pat.image, in: CGRect(x: 0, y: 0, width: pat.w, height: pat.h), byTiling: true)
                } else {
                    cg.draw(pat.image, in: CGRect(x: 0, y: 0, width: pat.w, height: pat.h))
                }
            } else if case .gradient(let g) = style, let grad = g.cg {
                switch g.kind {
                case .linear(let a, let b):
                    cg.drawLinearGradient(grad, start: a, end: b, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
                case .radial(let a, let r0, let b, let r1):
                    cg.drawRadialGradient(grad, startCenter: a, startRadius: r0, endCenter: b, endRadius: r1,
                                          options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
                }
            }
        }
        cg.restoreGState()
        dirty = true
    }

    /// Adds a path built in canvas space to a context that has `t` applied, so it lands in the same place.
    private func addUntransformed(_ p: CGPath, _ t: CGAffineTransform) {
        var inv = t.inverted()
        if let q = p.copy(using: &inv) { cg.addPath(q) }
    }

    /// Strokes in the transform's own space, so a line drawn after scale(2, 2) is twice as thick, as on the web.
    private func strokePath(_ p: CGPath, _ t: CGAffineTransform) {
        if t.isIdentity {
            cg.addPath(p)
        } else {
            cg.concatenate(t)
            addUntransformed(p, t)
        }
        lineSettings()
        cg.strokePath()
    }

    // MARK: Gradients and patterns

    func createLinearGradient(_ x0: Double, _ y0: Double, _ x1: Double, _ y1: Double) -> CanvasGradient {
        CanvasGradient(.linear(CGPoint(x: x0, y: y0), CGPoint(x: x1, y: y1)))
    }
    func createRadialGradient(_ x0: Double, _ y0: Double, _ r0: Double, _ x1: Double, _ y1: Double, _ r1: Double) -> CanvasGradient {
        CanvasGradient(.radial(CGPoint(x: x0, y: y0), r0, CGPoint(x: x1, y: y1), r1))
    }
    func createPattern(_ src: ImageSource, _ repetition: String) -> CanvasPattern? { CanvasPattern(src, repetition) }

    // MARK: Images

    func drawImage(_ src: ImageSource, _ dx: Double, _ dy: Double) {
        drawImage(src, 0, 0, Double(src.width), Double(src.height), dx, dy, Double(src.width), Double(src.height))
    }

    func drawImage(_ src: ImageSource, _ dx: Double, _ dy: Double, _ dw: Double, _ dh: Double) {
        drawImage(src, 0, 0, Double(src.width), Double(src.height), dx, dy, dw, dh)
    }

    func drawImage(_ src: ImageSource, _ sx0: Double, _ sy0: Double, _ sw0: Double, _ sh0: Double,
                   _ dx0: Double, _ dy0: Double, _ dw0: Double, _ dh0: Double) {
        guard let img = src.cgImage, sw0 != 0, sh0 != 0, dw0 != 0, dh0 != 0 else { return }
        // Clip the source to the picture, moving the destination with it, as the web does.
        var sx = sx0, sy = sy0, sw = sw0, sh = sh0, dx = dx0, dy = dy0, dw = dw0, dh = dh0
        if sw < 0 { sx += sw; sw = -sw }
        if sh < 0 { sy += sh; sh = -sh }
        if dw < 0 { dx += dw; dw = -dw }
        if dh < 0 { dy += dh; dh = -dh }
        let kx = dw / sw, ky = dh / sh
        if sx < 0 { dx -= sx * kx; dw += sx * kx; sw += sx; sx = 0 }
        if sy < 0 { dy -= sy * ky; dh += sy * ky; sh += sy; sy = 0 }
        if sx + sw > Double(img.width) { let cut = sx + sw - Double(img.width); sw -= cut; dw -= cut * kx }
        if sy + sh > Double(img.height) { let cut = sy + sh - Double(img.height); sh -= cut; dh -= cut * ky }
        guard sw > 0, sh > 0, dw > 0, dh > 0 else { return }
        let whole = sx == 0 && sy == 0 && Int(sw) == img.width && Int(sh) == img.height
        let part: CGImage
        if whole { part = img } else {
            guard let c = img.cropping(to: CGRect(x: sx, y: sy, width: sw, height: sh).integral) else { return }
            part = c
        }
        cg.saveGState()
        if wholeCanvasBlend {
            // Draw on its own layer first, then lay that over everything (see wholeCanvasBlend).
            let layer = Canvas2D(w, h)
            layer.state.transform = state.transform
            layer.state.imageSmoothingEnabled = state.imageSmoothingEnabled
            layer.drawImage(src, sx0, sy0, sw0, sh0, dx0, dy0, dw0, dh0)
            cg.restoreGState()
            if let li = layer.cgImage {
                cg.saveGState()
                cg.setAlpha(state.globalAlpha)
                cg.setBlendMode(Canvas2D.blend(state.globalCompositeOperation) ?? .normal)
                cg.translateBy(x: 0, y: CGFloat(h))
                cg.scaleBy(x: 1, y: -1)
                cg.draw(li, in: CGRect(x: 0, y: 0, width: w, height: h))
                cg.restoreGState()
            }
            dirty = true
            return
        }
        compositing()
        cg.interpolationQuality = state.imageSmoothingEnabled ? .high : .none
        cg.concatenate(state.transform)
        cg.translateBy(x: dx, y: dy + dh)
        cg.scaleBy(x: 1, y: -1)
        cg.draw(part, in: CGRect(x: 0, y: 0, width: dw, height: dh))
        cg.restoreGState()
        dirty = true
    }

    // MARK: Pixels

    func getImageData(_ x: Int, _ y: Int, _ rw: Int, _ rh: Int) -> ImageData {
        let out = ImageData(rw, rh)
        out.data.withUnsafeMutableBufferPointer { d in
            for row in 0..<out.height {
                let sy = y + row
                guard sy >= 0, sy < h else { continue }
                for col in 0..<out.width {
                    let sx = x + col
                    guard sx >= 0, sx < w else { continue }
                    let v = px[sy * w + sx]
                    let a = v >> 24
                    let o = (row * out.width + col) * 4
                    if a == 255 {
                        d[o] = UInt8(v & 0xff); d[o + 1] = UInt8((v >> 8) & 0xff); d[o + 2] = UInt8((v >> 16) & 0xff); d[o + 3] = 255
                    } else if a > 0 {
                        d[o] = UInt8(min(255, (v & 0xff) * 255 / a))
                        d[o + 1] = UInt8(min(255, ((v >> 8) & 0xff) * 255 / a))
                        d[o + 2] = UInt8(min(255, ((v >> 16) & 0xff) * 255 / a))
                        d[o + 3] = UInt8(a)
                    }
                }
            }
        }
        return out
    }

    func putImageData(_ img: ImageData, _ x: Int, _ y: Int) {
        img.data.withUnsafeBufferPointer { d in
            for row in 0..<img.height {
                let ty = y + row
                guard ty >= 0, ty < h else { continue }
                for col in 0..<img.width {
                    let tx = x + col
                    guard tx >= 0, tx < w else { continue }
                    let o = (row * img.width + col) * 4
                    let a = UInt32(d[o + 3])
                    if a == 255 {
                        px[ty * w + tx] = UInt32(d[o]) | UInt32(d[o + 1]) << 8 | UInt32(d[o + 2]) << 16 | 0xff00_0000
                    } else {
                        let r = (UInt32(d[o]) * a + 127) / 255, g = (UInt32(d[o + 1]) * a + 127) / 255, b = (UInt32(d[o + 2]) * a + 127) / 255
                        px[ty * w + tx] = r | g << 8 | b << 16 | a << 24
                    }
                }
            }
        }
        dirty = true
    }

    func createImageData(_ rw: Int, _ rh: Int) -> ImageData { ImageData(rw, rh) }

    // MARK: Text

    /// "bold 48px serif" → a Core Text font of that size; unknown families fall back to Helvetica.
    private func ctFont() -> CTFont {
        let parts = state.font.split(separator: " ").map(String.init)
        var size = 10.0
        var famStart = parts.count
        for (i, p) in parts.enumerated() where p.hasSuffix("px") {
            size = Double(p.dropLast(2)) ?? 10
            famStart = i + 1
            break
        }
        let bold = parts.contains("bold")
        let family = parts.dropFirst(famStart).joined(separator: " ").trimmingCharacters(in: CharacterSet(charactersIn: "'\" "))
        let name: String
        switch family.lowercased() {
        case "serif", "": name = bold ? "Times-Bold" : "Times-Roman"
        case "sans-serif": name = bold ? "Helvetica-Bold" : "Helvetica"
        case "monospace": name = bold ? "Courier-Bold" : "Courier"
        default: name = family
        }
        return CTFontCreateWithName(name as CFString, size, nil)
    }

    private func line(_ text: String, colour: RGBA?) -> CTLine {
        var attrs: [NSAttributedString.Key: Any] = [NSAttributedString.Key(kCTFontAttributeName as String): ctFont()]
        if let colour { attrs[NSAttributedString.Key(kCTForegroundColorAttributeName as String)] = colour.cg }
        return CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attrs))
    }

    func measureText(_ text: String) -> TextMetrics {
        TextMetrics(width: CTLineGetTypographicBounds(line(text, colour: nil), nil, nil, nil))
    }

    func fillText(_ text: String, _ x: Double, _ y: Double) { drawText(text, x, y, stroke: false) }
    func strokeText(_ text: String, _ x: Double, _ y: Double) { drawText(text, x, y, stroke: true) }

    private func drawText(_ text: String, _ x: Double, _ y: Double, stroke: Bool) {
        let style = stroke ? state.strokeStyle : state.fillStyle
        var colour = RGBA(r: 0, g: 0, b: 0)
        if case .color(let c) = style { colour = c }
        let l = line(text, colour: colour)
        var ascent: CGFloat = 0, descent: CGFloat = 0
        let width = CTLineGetTypographicBounds(l, &ascent, &descent, nil)
        var ox = 0.0
        switch state.textAlign {
        case "center": ox = -width / 2
        case "right", "end": ox = -width
        default: ox = 0
        }
        var baseline: CGFloat = 0   // where the baseline sits below y, in the web's terms
        switch state.textBaseline {
        case "top", "hanging": baseline = ascent
        case "middle": baseline = (ascent - descent) / 2
        case "bottom", "ideographic": baseline = -descent
        default: baseline = 0
        }
        cg.saveGState()
        compositing()
        cg.concatenate(state.transform)
        cg.translateBy(x: x, y: y + baseline)
        cg.scaleBy(x: 1, y: -1)
        if stroke {
            cg.setTextDrawingMode(.stroke)
            cg.setStrokeColor(colour.cg)
            cg.setLineWidth(state.lineWidth)
        }
        cg.textPosition = CGPoint(x: ox, y: 0)
        CTLineDraw(l, cg)
        cg.restoreGState()
        dirty = true
    }

    // MARK: Whole canvas

    /// A copy of the pixels (undo).
    func snapshot() -> Data { Data(bytes: px, count: w * h * 4) }

    func restore(snapshot d: Data) {
        guard d.count == w * h * 4 else { return }
        d.withUnsafeBytes { raw in px.update(from: raw.bindMemory(to: UInt32.self).baseAddress!, count: w * h) }
        dirty = true
    }

    func png() -> Data? { cgImage.flatMap(Bitmap.png) }
}
