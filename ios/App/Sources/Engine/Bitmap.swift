// The picture itself: a block of RGBA pixels that Core Graphics draws into and the tools also change pixel by pixel.
// Only CoreGraphics, CoreText and ImageIO, so every tool runs the same on the mini (tools/render) as on the iPad.
import CoreGraphics
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// A colour, each part 0...1.
struct RGBA: Equatable, Codable {
    var r: Double, g: Double, b: Double, a: Double = 1

    var cg: CGColor { CGColor(srgbRed: r, green: g, blue: b, alpha: a) }
    func alpha(_ a: Double) -> RGBA { RGBA(r: r, g: g, b: b, a: a) }

    /// Lighter (amount > 0) or darker (amount < 0).
    func shade(_ amount: Double) -> RGBA {
        if amount >= 0 { return RGBA(r: r + (1 - r) * amount, g: g + (1 - g) * amount, b: b + (1 - b) * amount, a: a) }
        let k = 1 + amount
        return RGBA(r: r * k, g: g * k, b: b * k, a: a)
    }

    static func hsb(_ h: Double, _ s: Double, _ v: Double) -> RGBA {
        let h6 = (h - floor(h)) * 6
        let i = Int(h6) % 6, f = h6 - floor(h6)
        let p = v * (1 - s), q = v * (1 - s * f), t = v * (1 - s * (1 - f))
        switch i {
        case 0: return RGBA(r: v, g: t, b: p)
        case 1: return RGBA(r: q, g: v, b: p)
        case 2: return RGBA(r: p, g: v, b: t)
        case 3: return RGBA(r: p, g: q, b: v)
        case 4: return RGBA(r: t, g: p, b: v)
        default: return RGBA(r: v, g: p, b: q)
        }
    }

    var hue: Double {
        let mx = max(r, g, b), mn = min(r, g, b), d = mx - mn
        if d < 1e-6 { return 0 }
        var h: Double
        if mx == r { h = (g - b) / d } else if mx == g { h = 2 + (b - r) / d } else { h = 4 + (r - g) / d }
        h /= 6
        return h < 0 ? h + 1 : h
    }

    /// The packed pixel (premultiplied, bytes R G B A in memory).
    var pixel: UInt32 {
        let A = max(0, min(1, a))
        func c(_ v: Double) -> UInt32 { UInt32((max(0, min(1, v)) * A * 255).rounded()) }
        return c(r) | c(g) << 8 | c(b) << 16 | UInt32((A * 255).rounded()) << 24
    }

    static let white = RGBA(r: 1, g: 1, b: 1)
    static let black = RGBA(r: 0, g: 0, b: 0)
}

/// Pixels in rows from the top; the drawing context is turned so y grows downward, as on the iPad's screen.
final class Bitmap {
    let width: Int, height: Int
    let px: UnsafeMutablePointer<UInt32>
    let ctx: CGContext
    var count: Int { width * height }
    var bounds: CGRect { CGRect(x: 0, y: 0, width: width, height: height) }

    static let space = CGColorSpace(name: CGColorSpace.sRGB)!
    static let info = CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue

    init(width: Int, height: Int, fill: RGBA? = .white) {
        self.width = max(1, width)
        self.height = max(1, height)
        px = .allocate(capacity: self.width * self.height)
        px.initialize(repeating: 0, count: self.width * self.height)
        ctx = CGContext(data: px, width: self.width, height: self.height, bitsPerComponent: 8,
                        bytesPerRow: self.width * 4, space: Bitmap.space, bitmapInfo: Bitmap.info)!
        ctx.translateBy(x: 0, y: CGFloat(self.height))
        ctx.scaleBy(x: 1, y: -1)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.interpolationQuality = .high
        if let fill { self.fill(fill) }
    }

    deinit { px.deallocate() }

    func fill(_ c: RGBA) {
        px.update(repeating: c.pixel, count: count)
    }

    func copy(from o: Bitmap) {
        precondition(o.width == width && o.height == height)
        px.update(from: o.px, count: count)
    }

    func clone() -> Bitmap {
        let b = Bitmap(width: width, height: height, fill: nil)
        b.copy(from: self)
        return b
    }

    /// A copy of the pixels, for undo.
    func snapshot() -> Data { Data(bytes: px, count: count * 4) }

    func restore(_ d: Data) {
        guard d.count == count * 4 else { return }
        d.withUnsafeBytes { raw in
            px.update(from: raw.bindMemory(to: UInt32.self).baseAddress!, count: count)
        }
    }

    func image() -> CGImage? { ctx.makeImage() }

    /// Draws an image the right way up into a rectangle in top-down coordinates.
    func draw(_ img: CGImage, in r: CGRect, alpha: CGFloat = 1) {
        ctx.saveGState()
        ctx.translateBy(x: r.minX, y: r.maxY)
        ctx.scaleBy(x: 1, y: -1)
        ctx.setAlpha(alpha)
        ctx.draw(img, in: CGRect(x: 0, y: 0, width: r.width, height: r.height))
        ctx.restoreGState()
    }

    @inline(__always) func at(_ x: Int, _ y: Int) -> UInt32 { px[y * width + x] }

    /// Every pixel the same colour (within a little), for checks.
    func isPlain(_ c: RGBA) -> Bool {
        let p = c.pixel
        for i in 0..<count where !Bitmap.near(px[i], p, 3) { return false }
        return true
    }

    @inline(__always) static func near(_ a: UInt32, _ b: UInt32, _ tol: Int) -> Bool {
        let d0 = abs(Int(a & 0xff) - Int(b & 0xff))
        let d1 = abs(Int((a >> 8) & 0xff) - Int((b >> 8) & 0xff))
        let d2 = abs(Int((a >> 16) & 0xff) - Int((b >> 16) & 0xff))
        let d3 = abs(Int(a >> 24) - Int(b >> 24))
        return d0 <= tol && d1 <= tol && d2 <= tol && d3 <= tol
    }

    // MARK: Saving

    func png() -> Data? {
        guard let img = image() else { return nil }
        return Bitmap.png(img)
    }

    static func png(_ img: CGImage) -> Data? {
        let out = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(out, UTType.png.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(dest, img, nil)
        return CGImageDestinationFinalize(dest) ? out as Data : nil
    }

    static func load(_ data: Data) -> CGImage? {
        guard let src = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(src, 0, nil)
    }

    /// Puts a saved picture back, stretched to this size if the screen changed.
    func put(_ img: CGImage) {
        fill(.white)
        draw(img, in: bounds)
    }
}

/// Small, repeatable randomness, so a check or a screenshot draws the same thing every time.
struct Dice {
    var state: UInt64
    init(_ seed: UInt64 = 0x5ca7ab0cc410) { state = seed == 0 ? 1 : seed }
    mutating func next() -> UInt64 {
        state ^= state << 13; state ^= state >> 7; state ^= state << 17
        return state
    }
    /// 0..<1
    mutating func unit() -> Double { Double(next() >> 11) / Double(1 << 53) }
    mutating func range(_ a: Double, _ b: Double) -> Double { a + (b - a) * unit() }
    mutating func int(_ n: Int) -> Int { Int(next() % UInt64(max(1, n))) }
    mutating func chance(_ p: Double) -> Bool { unit() < p }
    mutating func pick<T>(_ a: [T]) -> T { a[int(a.count)] }
}

extension CGPoint {
    static func + (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x + b.x, y: a.y + b.y) }
    static func - (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x - b.x, y: a.y - b.y) }
    static func * (a: CGPoint, k: CGFloat) -> CGPoint { CGPoint(x: a.x * k, y: a.y * k) }
    var length: CGFloat { (x * x + y * y).squareRoot() }
    func dist(_ o: CGPoint) -> CGFloat { (self - o).length }
    func lerp(_ o: CGPoint, _ t: CGFloat) -> CGPoint { CGPoint(x: x + (o.x - x) * t, y: y + (o.y - y) * t) }
    var unit: CGPoint { let l = length; return l < 1e-6 ? CGPoint(x: 1, y: 0) : CGPoint(x: x / l, y: y / l) }
    var perp: CGPoint { CGPoint(x: -y, y: x) }
}

extension CGRect {
    /// A square around a point.
    init(around p: CGPoint, radius r: CGFloat) { self.init(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2) }
}

/// Text and emoji, drawn the right way up in the turned context.
enum Glyphs {
    static func emojiFont(_ size: CGFloat) -> CTFont { CTFontCreateWithName("AppleColorEmoji" as CFString, size, nil) }

    /// Letter stamps: Arial Rounded Bold, which both the iPad and the Mac have.
    static func roundedFont(_ size: CGFloat) -> CTFont { CTFontCreateWithName("ArialRoundedMTBold" as CFString, size, nil) }

    /// Draws a string centred on a point (top-down coordinates), turned by `angle` radians.
    /// `outline`: a rim colour and its width as a percentage of the letter size.
    static func draw(_ s: String, font: CTFont, colour: RGBA?, outline: (RGBA, CGFloat)? = nil, at p: CGPoint,
                     angle: CGFloat = 0, in ctx: CGContext) {
        var attrs: [NSAttributedString.Key: Any] = [NSAttributedString.Key(kCTFontAttributeName as String): font]
        if let colour { attrs[NSAttributedString.Key(kCTForegroundColorAttributeName as String)] = colour.cg }
        if let (c, w) = outline {
            attrs[NSAttributedString.Key(kCTStrokeColorAttributeName as String)] = c.cg
            attrs[NSAttributedString.Key(kCTStrokeWidthAttributeName as String)] = -w   // negative: fill and rim
        }
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: attrs))
        let b = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
        ctx.saveGState()
        ctx.translateBy(x: p.x, y: p.y)
        ctx.rotate(by: angle)
        ctx.scaleBy(x: 1, y: -1)
        ctx.textPosition = CGPoint(x: -b.midX, y: -b.midY)
        CTLineDraw(line, ctx)
        ctx.restoreGState()
    }
}
