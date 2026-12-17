// Not from the JavaScript: the iPad's stand-in for the keyboard. Kid Pix read Shift, Alt, Ctrl and the other keys
// while you drew (document.onkeydown in js/init/kiddopaint.js); a tablet has none, and a column of key switches meant
// nothing to a child. So each tool shows its own few tricks instead, as picture buttons under the colours, only while
// that tool is chosen. Each trick holds down the key that tool reads. Tricks nobody would find are left out (the
// pencil's gap filling, the TNT that never goes off, the Moving Van's keys, Undo's redo).
import CoreGraphics
import CoreText
import Foundation

enum Trick: String, CaseIterable {
    case straight, square, circle, middle, fade, bigger, giant, flip, upsideDown, everywhere, stickers

    /// What it's called, for VoiceOver.
    var name: String {
        switch self {
        case .straight: return "Straight across or up and down"
        case .square: return "Perfect square"
        case .circle: return "Perfect circle"
        case .middle: return "From the middle"
        case .fade: return "Fading line"
        case .bigger: return "Bigger"
        case .giant: return "Giant"
        case .flip: return "Flip sideways"
        case .upsideDown: return "Upside down"
        case .everywhere: return "Everywhere at once"
        case .stickers: return "Stickers"
        }
    }

    /// A trick that's switched on and off. Stickers is a button: it shows the sticker sheet.
    var isSwitch: Bool { self != .stickers }
}

enum Tricks {
    /// The main button the tricks belong to: the last one pressed that picks a tool.
    nonisolated(unsafe) static var main: MainButton = .pencil
    /// The tricks switched on. They go off when another tool is picked, as keys were let go.
    nonisolated(unsafe) static var on: Set<Trick> = []

    /// The tricks shown with the tool in use.
    static func list() -> [Trick] {
        switch main {
        case .pencil: return [.fade]
        case .line: return [.straight]
        case .square: return [.square]
        case .circle: return [.circle, .middle]
        case .brush, .eraser: return [.bigger]
        case .flood: return [.everywhere]
        case .alphabet: return [.bigger, .flip, .upsideDown]
        case .stamp:
            // A sticker (Placer) is drawn at its own size: only turning it works.
            return KP.Current.tool === KP.Tools.Placer ? [.flip, .upsideDown, .stickers] : [.giant, .flip, .upsideDown, .stickers]
        default: return []
        }
    }

    /// Holds down the keys the switched-on tricks stand for, and lets go of the rest. Called after every button, so a
    /// menu choice that let go of keys (reset_ranges) doesn't turn a trick off behind the child's back.
    static func apply() {
        on.formIntersection(list())
        KP.Current.modified = !on.isDisjoint(with: [.straight, .square, .circle, .bigger])
        KP.Current.scaling = KP.Current.modified ? 2 : 1                            // as Shift's keydown did
        KP.Current.modifiedAlt = !on.isDisjoint(with: [.flip, .everywhere])
        KP.Current.modifiedCtrl = on.contains(.giant)
        KP.Current.modifiedMeta = !on.isDisjoint(with: [.middle, .upsideDown])
        KP.Current.modifiedTilde = on.contains(.fade)
        KP.Current.modifiedToggle = false
    }

    /// Lets go of every key.
    static func release() {
        KP.Current.modified = false
        KP.Current.scaling = 1
        KP.Current.modifiedAlt = false
        KP.Current.modifiedCtrl = false
        KP.Current.modifiedMeta = false
        KP.Current.modifiedTilde = false
        KP.Current.modifiedToggle = false
    }

    /// A main button. Picking a tool lets go of the tricks first, so the stamp button never finds Ctrl down. Save and
    /// Undo keep the tool and its tricks, but run with no keys down: Alt would trim the saved picture or skip the redo.
    static func press(_ m: MainButton) {
        if m != .save && m != .undo {
            main = m
            on = []
        }
        release()
        KP.MainBar.press(m)
        apply()
    }

    /// A trick button.
    static func tap(_ t: Trick) {
        KP.Sounds.submenuoption()
        if t == .stickers {
            show_generic_submenu("stickers")          // what the stamp button did with Ctrl down
        } else if on.contains(t) {
            on.remove(t)
        } else {
            on.insert(t)
            if t == .circle { on.remove(.middle) }    // the circle tool reads only one of them
            if t == .middle { on.remove(.circle) }
        }
        apply()
    }

    /// What the button's picture depends on, so the screen redraws it only when that changes.
    static func look() -> String {
        let img = stampImage().map { "\(ObjectIdentifier($0 as AnyObject))" } ?? "-"
        return "\(main.rawValue) \(list().map(\.rawValue)) \(img) \(KP.Tools.Stamp.stamp)"
    }

    // MARK: Pictures

    /// The button's picture: what the trick does, drawn with the stamp or letter in use. size is in points.
    static func picture(_ t: Trick, size s: Double = 46, scale: Double = 3) -> CGImage? {
        let px = Int(s * scale)
        guard let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.translateBy(x: 0, y: CGFloat(px))
        ctx.scaleBy(x: CGFloat(scale), y: CGFloat(-scale))                          // points, y down
        ctx.scaleBy(x: CGFloat(s / 46), y: CGFloat(s / 46))                         // drawn on a 46-point square
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        draw(t, ctx)
        return ctx.makeImage()
    }

    private static let ink = CGColor(red: 0.2, green: 0.2, blue: 0.2, alpha: 1)
    private static let paint = CGColor(red: 0.24, green: 0.48, blue: 0.88, alpha: 1)
    private static let arrow = CGColor(red: 0.9, green: 0.28, blue: 0.3, alpha: 1)

    private static func draw(_ t: Trick, _ c: CGContext) {
        switch t {
        case .straight:
            c.setStrokeColor(ink); c.setLineWidth(3.5)
            c.strokeLineSegments(between: [CGPoint(x: 8, y: 23), CGPoint(x: 38, y: 23), CGPoint(x: 23, y: 8), CGPoint(x: 23, y: 38)])
            c.setFillColor(ink)
            head(c, CGPoint(x: 42, y: 23), 0); head(c, CGPoint(x: 4, y: 23), .pi)
            head(c, CGPoint(x: 23, y: 42), .pi / 2); head(c, CGPoint(x: 23, y: 4), -.pi / 2)
        case .square:
            shape(c, CGPath(rect: CGRect(x: 10, y: 10, width: 26, height: 26), transform: nil))
        case .circle:
            shape(c, CGPath(ellipseIn: CGRect(x: 8, y: 8, width: 30, height: 30), transform: nil))
        case .middle:
            c.setFillColor(paint.copy(alpha: 0.35)!)
            c.fillEllipse(in: CGRect(x: 5, y: 5, width: 36, height: 36))
            c.setStrokeColor(ink); c.setLineWidth(2.5)
            c.strokeEllipse(in: CGRect(x: 5, y: 5, width: 36, height: 36))
            c.setFillColor(ink); c.fillEllipse(in: CGRect(x: 19.5, y: 19.5, width: 7, height: 7))
            let tip = CGPoint(x: 23 + 17 * cos(-0.6), y: 23 + 17 * sin(-0.6))
            c.setStrokeColor(arrow); c.setLineWidth(3)
            c.strokeLineSegments(between: [CGPoint(x: 23, y: 23), CGPoint(x: tip.x - 4 * cos(-0.6), y: tip.y - 4 * sin(-0.6))])
            c.setFillColor(arrow); head(c, tip, -0.6)
        case .fade:
            c.setLineWidth(7)
            let n = 24
            for i in 0..<n {
                let a = Double(i) / Double(n), b = Double(i + 1) / Double(n)
                let p = { (u: Double) in CGPoint(x: 5 + 36 * u, y: 23 - 9 * sin(u * 2 * .pi)) }
                c.setStrokeColor(paint.copy(alpha: CGFloat(pow(1 - a, 1.5)))!)
                c.strokeLineSegments(between: [p(a), p(b)])
            }
        case .bigger:
            if main == .alphabet {
                letter(c, CGRect(x: 1, y: 27, width: 14, height: 14), flipX: false, flipY: false)
                letter(c, CGRect(x: 14, y: 4, width: 31, height: 37), flipX: false, flipY: false)
            } else {
                c.setFillColor(paint)
                c.fillEllipse(in: CGRect(x: 4, y: 29, width: 9, height: 9))
                c.fillEllipse(in: CGRect(x: 16, y: 7, width: 27, height: 27))
            }
        case .giant:
            thing(c, CGRect(x: 1, y: 33, width: 11, height: 11), flipX: false, flipY: false)
            thing(c, CGRect(x: 13, y: 1, width: 32, height: 32), flipX: false, flipY: false)
        case .flip:
            thing(c, CGRect(x: 1, y: 3, width: 21, height: 21), flipX: false, flipY: false)
            thing(c, CGRect(x: 24, y: 3, width: 21, height: 21), flipX: true, flipY: false)
            c.setStrokeColor(arrow); c.setLineWidth(3)
            c.strokeLineSegments(between: [CGPoint(x: 10, y: 36), CGPoint(x: 36, y: 36)])
            c.setFillColor(arrow); head(c, CGPoint(x: 41, y: 36), 0); head(c, CGPoint(x: 5, y: 36), .pi)
        case .upsideDown:
            thing(c, CGRect(x: 1, y: 3, width: 21, height: 21), flipX: false, flipY: false)
            thing(c, CGRect(x: 24, y: 3, width: 21, height: 21), flipX: false, flipY: true)
            c.setStrokeColor(arrow); c.setLineWidth(3)
            c.addArc(center: CGPoint(x: 23, y: 30), radius: 11, startAngle: .pi, endAngle: 0.35, clockwise: true)
            c.strokePath()
            c.setFillColor(arrow); head(c, CGPoint(x: 34.5, y: 29), -.pi / 2)
        case .everywhere:
            shape(c, CGPath(ellipseIn: CGRect(x: 3, y: 4, width: 17, height: 17), transform: nil))
            shape(c, CGPath(rect: CGRect(x: 26, y: 5, width: 16, height: 16), transform: nil))
            let tri = CGMutablePath()
            tri.addLines(between: [CGPoint(x: 4, y: 42), CGPoint(x: 21, y: 42), CGPoint(x: 12.5, y: 27)]); tri.closeSubpath()
            shape(c, tri)
            let blob = CGMutablePath()
            blob.addLines(between: [CGPoint(x: 34, y: 26), CGPoint(x: 43, y: 34), CGPoint(x: 34, y: 43), CGPoint(x: 25, y: 34)])
            blob.closeSubpath()
            shape(c, blob)
        case .stickers:
            image(c, KPImage.named("img/kp-sticker-1.png").cgImage, CGRect(x: 2, y: 2, width: 42, height: 42),
                  flipX: false, flipY: false, pixels: false)
        }
    }

    /// A blue shape with a dark edge.
    private static func shape(_ c: CGContext, _ p: CGPath) {
        c.setFillColor(paint); c.addPath(p); c.fillPath()
        c.setStrokeColor(ink); c.setLineWidth(2.5); c.addPath(p); c.strokePath()
    }

    /// An arrowhead with its point at p, pointing along angle a.
    private static func head(_ c: CGContext, _ p: CGPoint, _ a: Double) {
        let l = 7.0, w = 0.55
        c.move(to: p)
        c.addLine(to: CGPoint(x: p.x - l * cos(a - w), y: p.y - l * sin(a - w)))
        c.addLine(to: CGPoint(x: p.x - l * cos(a + w), y: p.y - l * sin(a + w)))
        c.closePath(); c.fillPath()
    }

    /// The stamp in use (a stamp sheet's picture, or a sticker), or the letter with the alphabet.
    private static func thing(_ c: CGContext, _ r: CGRect, flipX: Bool, flipY: Bool) {
        if main == .alphabet { letter(c, r, flipX: flipX, flipY: flipY); return }
        if let img = stampImage()?.cgImage {
            image(c, img, r, flipX: flipX, flipY: flipY, pixels: true)
        } else {
            letter(c, r, flipX: flipX, flipY: flipY, text: "F")
        }
    }

    private static func stampImage() -> ImageSource? {
        KP.Current.tool === KP.Tools.Placer ? KP.Tools.Placer.image : KP.Tools.SpritePlacer.image
    }

    /// A picture fitted into r, keeping its shape; pixels keeps the stamp sheets' hard edges.
    private static func image(_ c: CGContext, _ img: CGImage?, _ r: CGRect, flipX: Bool, flipY: Bool, pixels: Bool) {
        guard let img else { return }
        let k = min(r.width / CGFloat(img.width), r.height / CGFloat(img.height))
        let w = CGFloat(img.width) * k, h = CGFloat(img.height) * k
        c.saveGState()
        c.interpolationQuality = pixels ? .none : .high
        c.translateBy(x: r.midX, y: r.midY)
        c.scaleBy(x: flipX ? -1 : 1, y: flipY ? 1 : -1)                             // the context is y down
        c.draw(img, in: CGRect(x: -w / 2, y: -h / 2, width: w, height: h))
        c.restoreGState()
    }

    /// The letter in use (or text), as big as fits in r.
    private static func letter(_ c: CGContext, _ r: CGRect, flipX: Bool, flipY: Bool, text: String? = nil) {
        let s = text ?? KP.Tools.Stamp.stamp
        let font = CTFontCreateWithName("Helvetica-Bold" as CFString, 100, nil)
        let attr = NSAttributedString(string: s, attributes: [
            NSAttributedString.Key(kCTFontAttributeName as String): font,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): ink])
        let line = CTLineCreateWithAttributedString(attr)
        let b = CTLineGetImageBounds(line, nil)
        guard b.width > 0, b.height > 0 else { return }
        let k = min(r.width / b.width, r.height / b.height)
        c.saveGState()
        c.translateBy(x: r.midX, y: r.midY)
        c.scaleBy(x: k * (flipX ? -1 : 1), y: k * (flipY ? 1 : -1))
        c.textPosition = CGPoint(x: -b.midX, y: -b.midY)
        CTLineDraw(line, c)
        c.restoreGState()
    }
}
