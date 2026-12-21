// Drawing the level maker: orange millimetre graph paper, the pieces in coloured pencil, the stick men in felt pen. Core Graphics only,
// into any context whose y grows downward (the iPad's screen, or the Mac check's pictures), so both draw the same.
// Lines wobble a little, the same way every time for each square, as if drawn by hand.
import CoreGraphics
import CoreText
import Foundation

/// What a finger draws with.
enum LevelTool: String, CaseIterable {
    case block, ladder, slide, waterslide, water, spring, trap, banana, dragon, volcano, dino, hero, start, home, eraser, hand
}

enum LevelDraw {
    /// Where the page sits on the screen: `s` points per square, the page's top left corner at (ox, oy).
    struct View: Equatable {
        var s: Double
        var ox: Double
        var oy: Double
        func pt(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: ox + x * s, y: oy + y * s) }

        /// The whole page, in the middle of `frame` and as big as fits.
        static func whole(_ page: LevelPage, in frame: CGRect) -> View {
            View(s: min(frame.width / Double(page.cols), frame.height / Double(page.rows)), ox: 0, oy: 0).kept(page, in: frame)
        }

        /// The same zoom, with the paper moved back if it has been pushed out of the way: in the middle where it's
        /// smaller than the frame (but below the Go button if there's room), and otherwise filling it from edge to
        /// edge. (It can come down a little from the top, out from under the Go button.)
        func kept(_ page: LevelPage, in frame: CGRect) -> View {
            let w = Double(page.cols) * s, h = Double(page.rows) * s
            var v = self
            v.ox = w <= frame.width ? frame.midX - w / 2 : min(frame.minX, max(frame.maxX - w, ox))
            v.oy = h <= frame.height ? max(frame.midY - h / 2, min(frame.minY + View.underGo, frame.maxY - h)) : min(frame.minY + View.underGo, max(frame.maxY - h, oy))
            return v
        }
        static let underGo = 102.0
    }

    /// Part way from one colour to another.
    static func mix(_ a: UInt32, _ b: UInt32, _ k: Double) -> CGColor {
        func ch(_ h: UInt32, _ sh: UInt32) -> Double { Double((h >> sh) & 0xff) / 255 }
        func m(_ sh: UInt32) -> CGFloat { CGFloat(ch(a, sh) + (ch(b, sh) - ch(a, sh)) * k) }
        return CGColor(srgbRed: m(16), green: m(8), blue: m(0), alpha: 1)
    }

    static func color(_ hex: UInt32, _ a: Double = 1) -> CGColor {
        CGColor(srgbRed: CGFloat((hex >> 16) & 0xff) / 255, green: CGFloat((hex >> 8) & 0xff) / 255,
                blue: CGFloat(hex & 0xff) / 255, alpha: CGFloat(a))
    }

    // A pad of millimetre graph paper: orange border, peach paper, orange lines, a bold one every centimetre (one
    // square here), a lighter one every half, and faint millimetres that show as you zoom in.
    static let desk = color(0xef9362)
    static let paper = color(0xfef1e6)
    static let line = color(0xe07f52)
    static let pencil = color(0x3a3f4a)
    static let pens: [UInt32] = [0x1d1d1f, 0x1f5fd1, 0xd12f2f, 0x1f9e4a, 0x8a3fd1, 0xe0761f]
    static let confetti: [UInt32] = [0xff5a5f, 0xffd23a, 0x3ecf6e, 0x3aa0ff, 0xb56cff, 0xff9a3a]

    /// A steady wobble in -1...1 for square (a, b), mark k.
    static func wob(_ a: Int, _ b: Int, _ k: Int) -> Double {
        var h = UInt64(bitPattern: Int64(a &* 73_856_093 ^ b &* 19_349_663 ^ k &* 83_492_791))
        h ^= h >> 33; h &*= 0xff51afd7ed558ccd; h ^= h >> 33; h &*= 0xc4ceb9fe1a85ec53; h ^= h >> 33
        return Double(h % 2001) / 1000 - 1
    }

    // MARK: Emoji

    /// Apple's colour emoji, drawn once by Core Text and cut to the picture: the banana peel, the door and the water
    /// button are emoji (chosen over the drawings, 17 Dec 2026).
    nonisolated(unsafe) private static var emojiMade: [String: CGImage] = [:]

    static func emojiImage(_ e: String) -> CGImage? {
        if let i = emojiMade[e] { return i }
        let px = 200
        guard let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: px * 4,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        let font = CTFontCreateWithName("AppleColorEmoji" as CFString, 150, nil)
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: e, attributes: [
            NSAttributedString.Key(kCTFontAttributeName as String): font]))
        ctx.textPosition = CGPoint(x: 10, y: 40)
        CTLineDraw(line, ctx)
        guard let data = ctx.data?.assumingMemoryBound(to: UInt8.self), let whole = ctx.makeImage() else { return nil }
        var x0 = px, x1 = -1, y0 = px, y1 = -1 // the picture's edges (rows from the top)
        for y in 0..<px { for x in 0..<px where data[(y * px + x) * 4 + 3] > 8 { x0 = min(x0, x); x1 = max(x1, x); y0 = min(y0, y); y1 = max(y1, y) } }
        guard x1 >= x0, let cut = whole.cropping(to: CGRect(x: x0, y: y0, width: x1 - x0 + 1, height: y1 - y0 + 1)) else { return nil }
        emojiMade[e] = cut
        return cut
    }

    /// An emoji as big as fits in `r`, keeping its shape: standing on r's bottom edge, or in its middle.
    static func emoji(_ ctx: CGContext, _ e: String, in r: CGRect, standing: Bool = true) {
        guard let img = emojiImage(e) else { return }
        let w = Double(img.width), h = Double(img.height), k = min(r.width / w, r.height / h)
        let dst = CGRect(x: r.midX - w * k / 2, y: standing ? r.maxY - h * k : r.midY - h * k / 2, width: w * k, height: h * k)
        ctx.saveGState()
        ctx.translateBy(x: dst.minX, y: dst.maxY) // the page's y grows downward; a picture's grows up
        ctx.scaleBy(x: 1, y: -1)
        ctx.interpolationQuality = .high
        ctx.draw(img, in: CGRect(origin: .zero, size: dst.size))
        ctx.restoreGState()
    }

    // MARK: The whole page

    /// `held`: the squares of what the hand is holding, which glow.
    static func draw(_ ctx: CGContext, _ world: LevelWorld, _ v: View, size: CGSize, held: [(c: Int, r: Int)] = []) {
        let page = world.page
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.setFillColor(desk)
        ctx.fill(CGRect(origin: .zero, size: size))

        let sheet = CGRect(x: v.ox, y: v.oy, width: Double(page.cols) * v.s, height: Double(page.rows) * v.s)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: 3), blur: 10, color: color(0x7a3510, 0.35))
        ctx.setFillColor(paper)
        ctx.fill(sheet)
        ctx.restoreGState()

        let c0 = max(0, Int(floor(-v.ox / v.s)) - 1), c1 = min(page.cols - 1, Int(floor((Double(size.width) - v.ox) / v.s)) + 1)
        let r0 = max(0, Int(floor(-v.oy / v.s)) - 1), r1 = min(page.rows - 1, Int(floor((Double(size.height) - v.oy) / v.s)) + 2)
        guard c0 <= c1, r0 <= r1 else { return }

        // The squares: millimetres (faint, only once they're far enough apart to see), half squares, whole squares.
        ctx.saveGState()
        ctx.clip(to: sheet)
        ctx.setStrokeColor(line)
        func fade(_ from: Double, _ to: Double) -> Double { max(0, min(1, (v.s - from) / (to - from))) }
        for (parts, width, alpha) in [(10, 0.5, 0.32 * fade(26, 44)), (2, max(0.5, min(0.9, v.s * 0.024)), 0.5 * fade(9, 16)),
                                      (1, max(0.6, min(1.4, v.s * 0.04)), v.s < 12 ? 0.5 : 0.72)] where alpha > 0.02 {
            ctx.setLineWidth(width)
            ctx.setAlpha(alpha)
            for c in c0...(c1 + 1) {
                for k in 0..<parts where parts == 1 || (k > 0 && (parts == 2 || k != 5)) {
                    let x = v.ox + (Double(c) + Double(k) / Double(parts)) * v.s
                    ctx.move(to: CGPoint(x: x, y: max(sheet.minY, 0)))
                    ctx.addLine(to: CGPoint(x: x, y: min(sheet.maxY, Double(size.height))))
                }
            }
            for r in r0...(r1 + 1) {
                for k in 0..<parts where parts == 1 || (k > 0 && (parts == 2 || k != 5)) {
                    let y = v.oy + (Double(r) + Double(k) / Double(parts)) * v.s
                    ctx.move(to: CGPoint(x: max(sheet.minX, 0), y: y))
                    ctx.addLine(to: CGPoint(x: min(sheet.maxX, Double(size.width)), y: y))
                }
            }
            ctx.strokePath()
        }
        ctx.setAlpha(1)

        // Volcanoes behind everything, then water, so slides and men sit in front of it; then everything else.
        for o in world.volcanoes { volcano(ctx, o, v, time: world.time) }
        for r in r0...r1 { for c in c0...c1 where page[c, r] == .water { water(ctx, page, c, r, v, world.time) } }
        for r in r0...r1 {
            for c in c0...c1 {
                let p = page[c, r]
                switch p {
                case .empty, .water, .start, .home, .volcano: break
                case .block: block(ctx, page, c, r, v)
                case .ladder: ladder(ctx, c, r, v)
                case .slideRight, .slideLeft, .wetRight, .wetLeft: slide(ctx, p, c, r, v, world.time)
                case .spring: spring(ctx, c, r, v, squash: world.springSquash[r * page.cols + c] ?? 0)
                case .trap: trap(ctx, c, r, v, opening: world.trapOpening[r * page.cols + c],
                                 open: world.trapOpen[r * page.cols + c], time: world.time)
                case .banana: banana(ctx, c, r, v)
                case .dragonLeft, .dragonRight:
                    dragon(ctx, c, r, p.facing, v, awake: world.busy, knocked: world.dragonNap[r * page.cols + c] != nil, time: world.time)
                case .dino:
                    if !world.busy { // asleep on its square; the one that's out is drawn with the men
                        dino(ctx, Dino(c: c, r: r, x: Double(c) + 0.5, y: Double(r + 1), dir: world.facingDoor(c)), v, world, asleep: true)
                    }
                case .hero:
                    if !world.busy {
                        var m = StickMan(id: -1, pen: 0, x: Double(c) + 0.5, y: Double(r + 1))
                        m.hero = true
                        m.stride = 0.12 // standing, feet apart
                        m.dir = page.find(.home).map { $0.c < c } ?? false ? -1 : 1
                        man(ctx, m, v, world)
                    }
                }
            }
        }
        if let d = page.find(.start) { door(ctx, d.c, d.r, v) }
        if let h = page.find(.home) { house(ctx, h.c, h.r, v, count: world.homeCount, marksLeft: h.c > page.cols - 5) }
        ctx.setFillColor(color(0xffd21f, 0.45))
        for q in held { ctx.fill(CGRect(x: v.ox + Double(q.c) * v.s, y: v.oy + Double(q.r) * v.s, width: v.s, height: v.s)) }
        ctx.restoreGState()

        for d in world.dinos { dino(ctx, d, v, world) }
        for m in world.men where !m.hero { man(ctx, m, v, world) }
        for f in world.flames { fire(ctx, f, v, world.time) }
        for m in world.men where m.hero { man(ctx, m, v, world) }
        for k in world.rocks { rock(ctx, k, v, world.time) }
        for p in world.puffs { puff(ctx, p, v) }
    }

    // MARK: Pieces

    /// A pencil line from a to b (in squares), bowed a little by the wobble of square (c, r), mark k.
    static func stroke(_ ctx: CGContext, _ v: View, _ a: (Double, Double), _ b: (Double, Double), _ c: Int, _ r: Int, _ k: Int,
                       bow most: Double = 0.05) {
        let mx = (a.0 + b.0) / 2, my = (a.1 + b.1) / 2
        let dx = b.0 - a.0, dy = b.1 - a.1
        let bow = wob(c, r, k) * most
        ctx.move(to: v.pt(a.0, a.1))
        ctx.addQuadCurve(to: v.pt(b.0, b.1), control: v.pt(mx - dy * bow, my + dx * bow))
    }

    static func block(_ ctx: CGContext, _ page: LevelPage, _ c: Int, _ r: Int, _ v: View) {
        let x = Double(c), y = Double(r)
        let cell = CGRect(x: v.ox + x * v.s, y: v.oy + y * v.s, width: v.s, height: v.s)
        ctx.setFillColor(color(0x8f99a8))
        ctx.fill(cell.insetBy(dx: -0.3, dy: -0.3))
        // Pencil strokes across it.
        ctx.saveGState()
        ctx.clip(to: cell)
        ctx.setStrokeColor(color(0x6c7584, 0.8))
        ctx.setLineWidth(max(0.6, v.s * 0.05))
        var t = -1.0 + 0.12 * wob(c, r, 1)
        var k = 0
        while t < 1.2 {
            stroke(ctx, v, (x + t, y + 1.05), (x + t + 1.1, y - 0.05), c, r, 10 + k)
            t += 0.2; k += 1
        }
        ctx.strokePath()
        ctx.restoreGState()
        // An outline only where the block meets something else. Each corner of the grid moves by its own steady
        // amount, the same for every square that shares it, so the edges of neighbouring blocks meet in one line
        // (each square jittering its own ends made the ground look choppy, 17 Dec 2026); a gentle bow between.
        ctx.setStrokeColor(pencil)
        ctx.setLineWidth(max(1, v.s * 0.07))
        func up(_ cx: Int, _ cy: Int) -> Double { 0.03 * wob(cx, cy, 2) }     // a corner's nudge, up or down
        func side(_ cx: Int, _ cy: Int) -> Double { 0.03 * wob(cx, cy, 3) }   // and left or right
        if page[c, r - 1] != .block { stroke(ctx, v, (x, y + up(c, r)), (x + 1, y + up(c + 1, r)), c, r, 4, bow: 0.02) }
        if page[c, r + 1] != .block && r + 1 < page.rows {
            stroke(ctx, v, (x, y + 1 + up(c, r + 1)), (x + 1, y + 1 + up(c + 1, r + 1)), c, r, 7, bow: 0.02)
        }
        if page[c - 1, r] != .block { stroke(ctx, v, (x + side(c, r), y), (x + side(c, r + 1), y + 1), c, r, 11, bow: 0.02) }
        if page[c + 1, r] != .block { stroke(ctx, v, (x + 1 + side(c + 1, r), y), (x + 1 + side(c + 1, r + 1), y + 1), c, r, 14, bow: 0.02) }
        ctx.strokePath()
    }

    static func water(_ ctx: CGContext, _ page: LevelPage, _ c: Int, _ r: Int, _ v: View, _ time: Double) {
        let x = Double(c), y = Double(r)
        let topOpen = page[c, r - 1] != .water
        let rise = topOpen ? 0.18 : 0
        ctx.setFillColor(color(0x7cc8f7, 0.6))
        ctx.fill(CGRect(x: v.ox + x * v.s - 0.3, y: v.oy + (y + rise) * v.s - 0.3, width: v.s + 0.6, height: (1 - rise) * v.s + 0.6))
        ctx.setStrokeColor(color(0x3a9be0, 0.7))
        ctx.setLineWidth(max(0.6, v.s * 0.05))
        for (i, f) in [0.45, 0.78].enumerated() where !(topOpen && f < rise + 0.1) {
            let a = x + 0.15 + 0.1 * wob(c, r, 20 + i)
            stroke(ctx, v, (a, y + f), (a + 0.45, y + f + 0.02), c, r, 22 + i)
        }
        ctx.strokePath()
        if topOpen {
            // The surface: a wave that rolls along slowly.
            ctx.setStrokeColor(color(0x1f7cc4))
            ctx.setLineWidth(max(1, v.s * 0.07))
            let steps = 8
            for i in 0...steps {
                let fx = Double(i) / Double(steps)
                let wy = y + rise + 0.06 * sin((x + fx) * 2 * .pi / 1.5 + time * 2.5)
                if i == 0 { ctx.move(to: v.pt(x + fx, wy)) } else { ctx.addLine(to: v.pt(x + fx, wy)) }
            }
            ctx.strokePath()
        }
    }

    static func ladder(_ ctx: CGContext, _ c: Int, _ r: Int, _ v: View) {
        let x = Double(c), y = Double(r)
        ctx.setStrokeColor(color(0x9a5b25))
        ctx.setLineWidth(max(1, v.s * 0.08))
        stroke(ctx, v, (x + 0.22, y - 0.02), (x + 0.22, y + 1.02), c, r, 30)
        stroke(ctx, v, (x + 0.78, y - 0.02), (x + 0.78, y + 1.02), c, r, 31)
        for (i, f) in [0.25, 0.75].enumerated() {
            stroke(ctx, v, (x + 0.22, y + f), (x + 0.78, y + f + 0.03 * wob(c, r, 32 + i)), c, r, 34 + i)
        }
        ctx.strokePath()
    }

    static func slide(_ ctx: CGContext, _ p: Piece, _ c: Int, _ r: Int, _ v: View, _ time: Double) {
        let x = Double(c), y = Double(r)
        let wet = p.isWet
        // A chute along the slide's top edge, from its high end to its low end, with a leg under every other square.
        let high: (Double, Double) = p.downhill > 0 ? (x, y) : (x + 1, y)
        let low: (Double, Double) = p.downhill > 0 ? (x + 1, y + 1) : (x, y + 1)
        let deep = 0.26
        ctx.setStrokeColor(color(wet ? 0x2c86c9 : 0xc4471a, 0.7))
        ctx.setLineWidth(max(0.8, v.s * 0.07))
        if (c + r) % 2 == 0 {
            let lx = x + 0.5
            stroke(ctx, v, (lx, y + 0.5 + deep), (lx, y + 1), c, r, 40)
            ctx.strokePath()
        }
        ctx.setFillColor(color(wet ? 0x8fd0ff : 0xff8a52))
        ctx.move(to: v.pt(high.0, high.1)); ctx.addLine(to: v.pt(low.0, low.1))
        ctx.addLine(to: v.pt(low.0, low.1 + deep)); ctx.addLine(to: v.pt(high.0, high.1 + deep))
        ctx.closePath()
        ctx.fillPath()
        ctx.setStrokeColor(color(wet ? 0x1f6fb8 : 0xb8361a))
        ctx.setLineWidth(max(1.2, v.s * 0.1))
        stroke(ctx, v, high, low, c, r, 41)
        ctx.strokePath()
        ctx.setLineWidth(max(0.8, v.s * 0.06))
        ctx.move(to: v.pt(high.0, high.1 + deep)); ctx.addLine(to: v.pt(low.0, low.1 + deep))
        ctx.strokePath()
        if wet {
            // Water running down it.
            ctx.setStrokeColor(color(0xffffff, 0.95))
            ctx.setLineWidth(max(0.8, v.s * 0.05))
            for i in 0..<2 {
                let f = (time * 1.6 + Double(i) * 0.5 + 0.3 * wob(c, r, 42)).truncatingRemainder(dividingBy: 1)
                let a = (high.0 + (low.0 - high.0) * f, high.1 + (low.1 - high.1) * f + deep * 0.45)
                let b = (a.0 + (low.0 - high.0) * 0.18, a.1 + (low.1 - high.1) * 0.18)
                ctx.move(to: v.pt(a.0, a.1)); ctx.addLine(to: v.pt(b.0, b.1))
            }
            ctx.strokePath()
        }
    }

    static func spring(_ ctx: CGContext, _ c: Int, _ r: Int, _ v: View, squash: Double) {
        let x = Double(c), y = Double(r)
        let top = y + 0.5 + squash * 1.2
        ctx.setFillColor(color(0x5a606b))
        ctx.fill(CGRect(x: v.ox + (x + 0.1) * v.s, y: v.oy + (y + 0.88) * v.s, width: 0.8 * v.s, height: 0.12 * v.s))
        ctx.setStrokeColor(pencil)
        ctx.setLineWidth(max(1, v.s * 0.07))
        let turns = 4
        ctx.move(to: v.pt(x + 0.5, y + 0.88))
        for i in 1...(turns * 2) {
            let f = Double(i) / Double(turns * 2)
            ctx.addLine(to: v.pt(x + (i % 2 == 0 ? 0.25 : 0.75), y + 0.88 - (y + 0.88 - top - 0.08) * f))
        }
        ctx.strokePath()
        ctx.setFillColor(color(0xe8453c))
        let plate = CGRect(x: v.ox + (x + 0.05) * v.s, y: v.oy + (top - 0.02) * v.s, width: 0.9 * v.s, height: 0.12 * v.s)
        ctx.addPath(CGPath(roundedRect: plate, cornerWidth: 0.05 * v.s, cornerHeight: 0.05 * v.s, transform: nil))
        ctx.fillPath()
    }

    static func trap(_ ctx: CGContext, _ c: Int, _ r: Int, _ v: View, opening: Double?, open: Double?, time: Double,
                     swing: Double? = nil) {
        let x = Double(c), y = Double(r)
        ctx.saveGState()
        let hinge = v.pt(x + 0.05, y + 0.1)
        ctx.translateBy(x: hinge.x, y: hinge.y)
        if let swing {
            ctx.rotate(by: swing)
        } else if open != nil {
            ctx.rotate(by: .pi / 2 * 0.95)
        } else if opening != nil {
            ctx.rotate(by: 0.06 * sin(time * 60))
        }
        let plank = CGRect(x: -0.05 * v.s, y: -0.1 * v.s, width: v.s, height: 0.22 * v.s)
        ctx.setFillColor(color(0xc9894a))
        ctx.fill(plank)
        ctx.setStrokeColor(color(0x7a4a1c))
        ctx.setLineWidth(max(0.8, v.s * 0.05))
        ctx.stroke(plank)
        ctx.move(to: CGPoint(x: 0.3 * v.s, y: -0.1 * v.s)); ctx.addLine(to: CGPoint(x: 0.3 * v.s, y: 0.12 * v.s))
        ctx.move(to: CGPoint(x: 0.65 * v.s, y: -0.1 * v.s)); ctx.addLine(to: CGPoint(x: 0.65 * v.s, y: 0.12 * v.s))
        ctx.strokePath()
        ctx.restoreGState()
        ctx.setFillColor(color(0x3a3f4a))
        ctx.fillEllipse(in: CGRect(x: hinge.x - 0.07 * v.s, y: hinge.y - 0.07 * v.s, width: 0.14 * v.s, height: 0.14 * v.s))
    }

    static func banana(_ ctx: CGContext, _ c: Int, _ r: Int, _ v: View) {
        emoji(ctx, "🍌", in: CGRect(x: v.ox + (Double(c) - 0.05) * v.s, y: v.oy + (Double(r) + 0.06) * v.s, width: 1.1 * v.s, height: 0.96 * v.s))
    }

    /// The dragon (the emoji, turned to face the way it breathes) with its mouth where its fire comes out. Asleep, it
    /// snores little z's.
    static func dragon(_ ctx: CGContext, _ c: Int, _ r: Int, _ dir: Double, _ v: View, awake: Bool, knocked: Bool, time: Double) {
        guard let img = emojiImage("🐉") else { return }
        let h = 1.9, w = h * Double(img.width) / Double(img.height) // standing on the square's floor, taller than a man
        let m = LevelWorld.mouth(c, r, dir)
        // The picture faces left with its mouth 4% in from that side and 60% of the way down.
        let left = dir < 0 ? m.x - 0.04 * w : m.x + 0.04 * w - w, top = m.y - 0.6 * h
        let box = CGRect(x: v.ox + left * v.s, y: v.oy + top * v.s, width: w * v.s, height: h * v.s)
        ctx.saveGState()
        if dir > 0 {
            ctx.translateBy(x: box.midX, y: 0); ctx.scaleBy(x: -1, y: 1); ctx.translateBy(x: -box.midX, y: 0)
        }
        emoji(ctx, "🐉", in: box)
        ctx.restoreGState()
        if knocked { stars(ctx, v.pt(m.x - dir * 0.3, m.y - 0.75), v.s, time) } else if !awake { snore(ctx, v, m.x - dir * 0.2, m.y - 0.8, dir, time) }
    }

    /// Little z's floating up from (x, y).
    static func snore(_ ctx: CGContext, _ v: View, _ x0: Double, _ y0: Double, _ dir: Double, _ time: Double) {
        ctx.setStrokeColor(pencil)
        ctx.setLineWidth(max(1, v.s * 0.05))
        for i in 0..<3 {
            let u = (time * 0.45 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
            let z = 0.1 + 0.12 * u, x = x0 + dir * 0.5 * u + 0.12 * sin(u * 6), y = y0 - 1.1 * u
            ctx.setAlpha(sin(.pi * u))
            let a = v.pt(x - z, y - z), b = v.pt(x + z, y - z), cc = v.pt(x - z, y + z), d = v.pt(x + z, y + z)
            ctx.move(to: a); ctx.addLine(to: b); ctx.addLine(to: cc); ctx.addLine(to: d)
            ctx.strokePath()
        }
        ctx.setAlpha(1)
    }

    /// A dragon's fire: blobs from the mouth outward, growing as it spreads, red outside, orange, then a yellow heart,
    /// flickering.
    static func fire(_ ctx: CGContext, _ f: Flame, _ v: View, _ time: Double) {
        guard f.length > 0.05 else { return }
        let n = max(3, Int(f.length * 5))
        for (hex, alpha, k) in [(UInt32(0xe8401c), 0.85, 1.0), (0xff9a1f, 0.9, 0.72), (0xffe14a, 0.95, 0.42)] {
            ctx.setFillColor(color(hex, alpha))
            for i in 0..<n {
                let u = Double(i) / Double(n - 1), d = u * f.length
                let flick = 0.5 + 0.5 * sin(time * 31 + Double(i) * 1.9)
                let x = f.x + f.dir * d, y = f.y - 0.12 * d + 0.06 * sin(time * 23 + Double(i) * 2.3)
                let rad = (0.12 + 0.4 * d / LevelWorld.fireReach) * k * (0.85 + 0.3 * flick) * v.s
                let p = v.pt(x, y)
                ctx.fillEllipse(in: CGRect(x: p.x - rad, y: p.y - rad, width: 2 * rad, height: 2 * rad))
            }
        }
    }

    static func door(_ ctx: CGContext, _ c: Int, _ r: Int, _ v: View) {
        emoji(ctx, "🚪", in: CGRect(x: v.ox + (Double(c) - 0.3) * v.s, y: v.oy + (Double(r) - 1) * v.s, width: 1.6 * v.s, height: 2 * v.s))
    }

    static func house(_ ctx: CGContext, _ c: Int, _ r: Int, _ v: View, count: Int, marksLeft: Bool = false) {
        let x = Double(c) + 0.5, y = Double(r) + 1
        let wall = CGRect(x: v.ox + (x - 0.8) * v.s, y: v.oy + (y - 1.3) * v.s, width: 1.6 * v.s, height: 1.3 * v.s)
        ctx.setFillColor(color(0xffe08a))
        ctx.fill(wall)
        ctx.setStrokeColor(color(0x8a5a10))
        ctx.setLineWidth(max(1, v.s * 0.06))
        ctx.stroke(wall)
        ctx.setFillColor(color(0xe8453c))
        ctx.move(to: v.pt(x - 1.05, y - 1.25)); ctx.addLine(to: v.pt(x, y - 2.2)); ctx.addLine(to: v.pt(x + 1.05, y - 1.25))
        ctx.closePath()
        ctx.drawPath(using: .fillStroke)
        ctx.setFillColor(color(0x5a3612))
        ctx.fill(CGRect(x: v.ox + (x - 0.3) * v.s, y: v.oy + (y - 0.95) * v.s, width: 0.6 * v.s, height: 0.95 * v.s))
        // A flag on the roof.
        ctx.setStrokeColor(pencil)
        ctx.move(to: v.pt(x, y - 2.2)); ctx.addLine(to: v.pt(x, y - 3.0))
        ctx.strokePath()
        ctx.setFillColor(color(0x1f9e4a))
        ctx.move(to: v.pt(x, y - 3.0)); ctx.addLine(to: v.pt(x + 0.55, y - 2.82)); ctx.addLine(to: v.pt(x, y - 2.62))
        ctx.closePath()
        ctx.fillPath()
        // One pencil mark on the wall for each man home, in fives.
        guard count > 0 else { return }
        ctx.setStrokeColor(pencil)
        ctx.setLineWidth(max(0.8, v.s * 0.05))
        for i in 0..<min(count, 40) {
            let group = i / 5, k = i % 5
            let gx = marksLeft ? x - 1.5 - Double(group % 4) * 0.62 : x + 1.0 + Double(group % 4) * 0.62
            let gy = y - 0.85 + Double(group / 4) * 0.55
            if k < 4 {
                stroke(ctx, v, (gx + Double(k) * 0.11, gy), (gx + Double(k) * 0.11, gy + 0.4), group, k, 50)
            } else {
                stroke(ctx, v, (gx - 0.06, gy + 0.32), (gx + 0.4, gy + 0.06), group, k, 51)
            }
        }
        ctx.strokePath()
    }

    // MARK: The stick men

    /// A stick man's joints, in squares from his feet, facing right; y grows downward. Knees and elbows left out
    /// are worked out from the limb's length, bending the way `kneeDir` and `elbowDir` say.
    struct Pose {
        var neck: (Double, Double), hip: (Double, Double), head: (Double, Double)
        var hands: [(Double, Double)], feet: [(Double, Double)]
        var eyes = Eyes.open
        var mouth = false
        /// Looking back over his shoulder, away from the way he faces.
        var lookBack = false
        var knees: [(Double, Double)]? = nil
        var elbows: [(Double, Double)]? = nil
        var kneeDir: [(Double, Double)] = [(1, 0), (1, 0)]
        /// Which way each foot points from the ankle; nil: square to the shin, toes forward; empty: no feet drawn.
        var toes: [(Double, Double)]? = nil
        enum Eyes { case open, dizzy, none }

        var shoulder: (Double, Double) { (neck.0 + (hip.0 - neck.0) * 0.12, neck.1 + (hip.1 - neck.1) * 0.12) }
    }

    static let leg = 0.9, arm = 0.6, sole = 0.13
    /// How far a walking man goes in one full stride (two steps), and how much of it each foot is on the ground.
    static let strideLength = 1.3, stance = 0.6

    /// The middle joint of a limb of length `len` from `a` to `b`, bent towards `dir`; straight if it can't reach.
    static func joint(_ a: (Double, Double), _ b: (Double, Double), _ len: Double, _ dir: (Double, Double)) -> (Double, Double) {
        let dx = b.0 - a.0, dy = b.1 - a.1, d = (dx * dx + dy * dy).squareRoot()
        let mid = ((a.0 + b.0) / 2, (a.1 + b.1) / 2)
        if d >= len { return mid }
        if d < 1e-6 { return (a.0 + dir.0 * len / 2, a.1 + dir.1 * len / 2) }
        let h = (len * len / 4 - d * d / 4).squareRoot()
        var n = (-dy / d, dx / d)
        if n.0 * dir.0 + n.1 * dir.1 < 0 { n = (-n.0, -n.1) }
        return (mid.0 + n.0 * h, mid.1 + n.1 * h)
    }

    /// The walk: each foot stays put on the ground while the body goes over it, then swings forward, heel first.
    /// The hips sit as high as the planted legs allow, so he bobs; each arm swings with the other side's leg.
    static func walkPose(_ stride: Double) -> Pose {
        let r = stance * strideLength / 2 // how far ahead and behind the hip a foot is planted
        var feet: [(Double, Double)] = [], toes: [(Double, Double)] = []
        for i in 0..<2 {
            let u = (stride / strideLength + Double(i) * 0.5).truncatingRemainder(dividingBy: 1)
            if u < stance {
                feet.append((r - 2 * r * u / stance, -0.04)); toes.append((1, 0))
            } else {
                let v = (u - stance) / (1 - stance), e = v * v * (3 - 2 * v)
                feet.append((-r + 2 * r * e, -0.04 - 0.2 * sin(.pi * v)))
                let a = 0.6 * sin(2 * .pi * v) // toe down as it pushes off, up as the heel comes down
                toes.append((cos(a), sin(a)))
            }
        }
        // Lowest with both feet down and highest over one foot: a smooth curve under what the legs can reach.
        let w = (2 * stride / strideLength).truncatingRemainder(dividingBy: 1)
        let hip = 0.785 + 0.025 * (1 - cos(2 * .pi * (w - 0.1)))
        let lean = 0.06
        var pose = Pose(neck: (lean, -hip - 0.5), hip: (0, -hip), head: (lean * 1.4, -hip - 0.75),
                        hands: [], feet: feet, toes: toes)
        let sh = pose.shoulder, swing = 0.5
        var elbows: [(Double, Double)] = []
        for i in 0..<2 {
            let u = stride / strideLength + Double(i) * 0.5
            let th = -swing * cos(2 * .pi * (u - 0.05)) // back as his own foot lands, forward as it pushes off
            let bend = 0.15 + 0.4 * (th + swing) / (2 * swing) // the elbow bends more as the arm comes forward
            let el = (sh.0 + arm / 2 * sin(th), sh.1 + arm / 2 * cos(th))
            elbows.append(el)
            pose.hands.append((el.0 + arm / 2 * sin(th + bend), el.1 + arm / 2 * cos(th + bend)))
        }
        pose.elbows = elbows
        return pose
    }

    /// Climbing, seen from behind: hands and feet hold the real rungs (every half square) and let go in turn,
    /// so they stay put on the ladder while he goes up. He sits a little higher than when walking, so he can reach.
    static func climbPose(_ y: Double) -> Pose {
        var pose = Pose(neck: (0, -1.4), hip: (0, -0.9), head: (0, -1.65), hands: [(0, 0), (0, 0)],
                        feet: [(0, 0), (0, 0)], eyes: .none, kneeDir: [(-1, 0.2), (1, 0.2)], toes: [])
        // reach: the highest a hand or foot grabs, as an offset from his feet; it holds on for half a square.
        func limbs(_ reach: Double, _ out: Double, _ arc: Double) -> [(Double, Double)] {
            let k = ((y + reach - 0.25) / 0.5).rounded(.up) // the rung now in the holding band
            let held = 0.25 + 0.5 * k - y
            let v = (held - reach) / 0.5
            let moving = held + 0.5 - v // from the rung it let go up to the next one, steadily, never out of reach
            let side = Int(k.truncatingRemainder(dividingBy: 2) + 2) % 2 == 0 ? -1.0 : 1.0
            var at: [(Double, Double)] = [(0, 0), (0, 0)]
            at[side < 0 ? 0 : 1] = (side * out, held)
            at[side < 0 ? 1 : 0] = (-side * (out + arc * sin(.pi * v)), moving)
            return at
        }
        pose.hands = limbs(-1.8, 0.3, 0.08) // out beside his head, where they show
        pose.feet = limbs(-0.55, 0.18, 0.08)
        return pose
    }

    /// Crawling on hands and knees, seen from the side: each knee and the other side's hand stay put on the ground
    /// while he goes over them, then swing forward together. Low enough for a tunnel one square high.
    static func crawlPose(_ stride: Double) -> Pose {
        let length = 0.7, r = stance * length / 2
        func phase(_ i: Int) -> (x: Double, lift: Double) {
            let u = (stride / length + Double(i) * 0.5).truncatingRemainder(dividingBy: 1)
            if u < stance { return (r - 2 * r * u / stance, 0) }
            let v = (u - stance) / (1 - stance), e = v * v * (3 - 2 * v)
            return (-r + 2 * r * e, sin(.pi * v))
        }
        let w = (2 * stride / length).truncatingRemainder(dividingBy: 1)
        let bob = -0.012 * (1 - cos(2 * .pi * w))
        var pose = Pose(neck: (0.3, -0.58 + bob), hip: (-0.3, -0.47 + bob), head: (0.56, -0.71 + bob),
                        hands: [], feet: [], toes: [])
        var knees: [(Double, Double)] = []
        for i in 0..<2 {
            let k = phase(i)
            let th = asin(k.x / (leg / 2)) // the thigh swings from the hip; the knee stays about on the ground
            let knee = (pose.hip.0 + leg / 2 * sin(th), pose.hip.1 + leg / 2 * cos(th))
            let shin = 0.12 + 0.25 * k.lift // the foot comes up off the ground as the knee swings
            knees.append(knee)
            pose.feet.append((knee.0 - leg / 2 * cos(shin), knee.1 - leg / 2 * sin(shin)))
            let h = phase(1 - i) // each hand with the other side's knee
            let sh = pose.shoulder
            pose.hands.append((sh.0 + h.x, -0.02 - 0.12 * h.lift))
        }
        pose.knees = knees
        pose.elbows = pose.hands.map { joint(pose.shoulder, $0, arm, (-1, 0)) } // always bent back, never flipping
        pose.toes = [(-0.35, 0.94), (-0.35, 0.94)]
        return pose
    }

    /// Part way between two poses, every joint worked out first: for getting down on hands and knees, and up again.
    static func blend(_ a: Pose, _ b: Pose, _ k: Double) -> Pose {
        func mix(_ p: (Double, Double), _ q: (Double, Double)) -> (Double, Double) { (p.0 + (q.0 - p.0) * k, p.1 + (q.1 - p.1) * k) }
        let ja = limbs(a), jb = limbs(b)
        var p = Pose(neck: mix(a.neck, b.neck), hip: mix(a.hip, b.hip), head: mix(a.head, b.head),
                     hands: zip(a.hands, b.hands).map(mix), feet: zip(a.feet, b.feet).map(mix))
        p.knees = zip(ja.knees, jb.knees).map(mix)
        p.elbows = zip(ja.elbows, jb.elbows).map(mix)
        let ta = zip(ja.toes, a.feet).map { (($0.0 - $1.0) / sole, ($0.1 - $1.1) / sole) }
        let tb = zip(jb.toes, b.feet).map { (($0.0 - $1.0) / sole, ($0.1 - $1.1) / sole) }
        p.toes = zip(ta, tb).map(mix)
        p.eyes = k < 0.5 ? a.eyes : b.eyes
        return p
    }

    static func pose(_ m: StickMan, _ world: LevelWorld) -> Pose {
        let t = floor(world.time * 12) / 12
        let duck = m.duck * m.duck * (3 - 2 * m.duck)
        switch m.state {
        case .walk where m.hero && m.duck == 0:
            var p = walkPose(m.stride)
            p.hands = [(-0.3, -0.98), m.guarding > 0 ? (0.5, -1.12) : (0.36, -1.0)] // sword up, shield in front
            p.elbows = [joint(p.shoulder, p.hands[0], arm, (-1, 0.5)), joint(p.shoulder, p.hands[1], arm, (0.1, 1))]
            return p
        case .strike:
            // Wound up behind his head, then down in front of him.
            let k = swing(m)
            return Pose(neck: (-0.06 + 0.2 * k, -1.3 + 0.06 * k), hip: (0, -0.8), head: (-0.08 + 0.28 * k, -1.55 + 0.08 * k),
                        hands: [(-0.3 + 0.95 * k, -1.8 + 0.75 * k), (0.34 - 0.6 * k, -1.05)], feet: [(0.36, -0.04), (-0.34, -0.04)],
                        mouth: true, toes: [(1, 0), (1, 0)])
        case .wait:
            // Sitting with his knees up and his chin on his hand; now and then he waves.
            let u = (world.time + Double(m.id) * 1.7).truncatingRemainder(dividingBy: 5)
            var p = Pose(neck: (-0.12, -0.68), hip: (-0.16, -0.15), head: (-0.06, -0.92),
                         hands: [(0.08, -0.72), (0.24, -0.42)], feet: [(0.42, -0.04), (0.36, -0.04)],
                         kneeDir: [(0.2, -1), (0.2, -1)], toes: [(1, 0), (1, 0)])
            if u > 3.8 { p.hands[1] = (0.28 + 0.1 * sin(world.time * 16), -1.2) }
            return m.duck > 0 ? blend(p, crawlPose(m.stride), duck) : p
        case .walk:
            var p = m.duck > 0 ? blend(walkPose(m.stride), crawlPose(m.stride), duck) : walkPose(m.stride)
            if m.scared > 0 {
                // Running from the fire, arms waving over his head.
                let w = 0.12 * sin(world.time * 26 + Double(m.id))
                p.hands = [(-0.3, -2.0 + w), (0.32, -2.02 - w)]
                p.elbows = nil
                p.mouth = true
            }
            return p
        case .singed:
            // Straight up in the air, arms up, legs going.
            let w = 0.12 * sin(world.time * 30)
            return Pose(neck: (0, -1.32), hip: (0, -0.82), head: (0, -1.57),
                        hands: [(-0.32, -2.05 + w), (0.32, -2.05 - w)], feet: [(-0.22, -0.25 + w), (0.22, -0.12 - w)],
                        mouth: true)
        case .crawl:
            return m.duck < 1 ? blend(walkPose(m.stride), crawlPose(m.stride), duck) : crawlPose(m.stride)
        case .cling:
            // Against the wall he faces, a foot and a hand on it, crouched and looking back across the shaft,
            // about to spring off it.
            return Pose(neck: (-0.16, -1.22), hip: (0, -0.72), head: (-0.24, -1.46),
                        hands: [(0.24, -1.42), (-0.62, -1.3)], feet: [(0.24, -0.5), (-0.05, -0.08)],
                        lookBack: true, kneeDir: [(0.2, -1), (-1, -0.2)], toes: [(0, -1), (-1, 0)])
        case .wallJump:
            // Stretched out across the shaft, arms out for the other wall, one leg tucked and one trailing.
            return Pose(neck: (0.18, -1.28), hip: (0, -0.82), head: (0.26, -1.52),
                        hands: [(0.75, -1.32), (0.72, -1.08)], feet: [(0.14, -0.3), (-0.62, -0.3)], mouth: true,
                        kneeDir: [(1, -0.3), (1, 0.3)])
        case .land:
            return Pose(neck: (0.1, -1.05), hip: (0, -0.55), head: (0.15, -1.3),
                        hands: [(0.45, -0.85), (-0.4, -0.75)], feet: [(0.3, -0.04), (-0.3, -0.04)], toes: [(1, 0), (1, 0)])
        case .climb:
            // Taking hold at the bottom, and letting go and standing up as he gets to where he's going.
            return m.grip < 1 ? blend(walkPose(m.stride), climbPose(m.y), m.grip * m.grip * (3 - 2 * m.grip)) : climbPose(m.y)
        case .hop where m.hero:
            return Pose(neck: (0.08, -1.3), hip: (0, -0.8), head: (0.13, -1.55),
                        hands: [(-0.42, -1.2), (0.46, -1.05)], feet: [(0.24, -0.3), (-0.2, -0.15)])
        case .hop:
            return Pose(neck: (0.08, -1.3), hip: (0, -0.8), head: (0.13, -1.55),
                        hands: [(-0.45, -0.85), (0.4, -1.6)], feet: [(0.24, -0.3), (-0.2, -0.15)])
        case .fall, .slip, .spat, .held:
            let w = 0.1 * sin(t * 40)
            return Pose(neck: (0, -1.3), hip: (0, -0.8), head: (0, -1.55),
                        hands: [(-0.38, -1.9 + w), (0.38, -1.9 - w)], feet: [(-0.3, -0.1 + w), (0.3, -0.2 - w)],
                        mouth: true)
        case .slide:
            return Pose(neck: (-0.22, -0.82), hip: (0, -0.3), head: (-0.3, -1.06),
                        hands: [(0.3, -1.28), (-0.72, -1.2)], feet: [(0.62, -0.22), (0.56, -0.1)], mouth: true,
                        kneeDir: [(0.3, -1), (0.3, -1)])
        case .sit:
            let w = 0.04 * sin(world.time * 9)
            return Pose(neck: (-0.05, -0.85), hip: (0, -0.3), head: (-0.06 + w, -1.1),
                        hands: [(0.25, -0.35), (-0.3, -0.3)], feet: [(0.55, -0.05), (0.45, -0.02)], eyes: .dizzy,
                        kneeDir: [(0.3, -1), (0.3, -1)])
        case .splat:
            return Pose(neck: (0.42, -0.16), hip: (-0.1, -0.14), head: (0.68, -0.2),
                        hands: [(0.9, -0.1), (0.15, -0.35)], feet: [(-0.95, -0.08), (-0.88, -0.3)], eyes: .dizzy,
                        kneeDir: [(0, -1), (0, -1)], toes: [(0, -1), (0, -1)])
        case .swim:
            let s = sin(world.time * 7 + Double(m.id))
            return Pose(neck: (0.05, -1.3), hip: (0, -0.8), head: (0.08, -1.55),
                        hands: [(0.4, -1.25 - 0.15 * s), (-0.3, -1.25 + 0.15 * s)], feet: [(0.15, 0), (-0.15, 0)])
        case .cheer:
            let jump = -0.3 * abs(sin(m.timer * 10))
            return Pose(neck: (0, -1.3 + jump), hip: (0, -0.8 + jump), head: (0, -1.55 + jump),
                        hands: [(-0.42, -2.0 + jump), (0.42, -2.0 + jump)], feet: [(-0.15, jump), (0.15, jump)],
                        mouth: true)
        }
    }

    /// Every joint of a pose, worked out: shoulder, elbows, knees and the tip of each foot.
    static func limbs(_ p: Pose) -> (elbows: [(Double, Double)], knees: [(Double, Double)], toes: [(Double, Double)]) {
        let sh = p.shoulder
        let elbows = p.elbows ?? p.hands.map { h in joint(sh, h, arm, (h.0 >= sh.0 ? 1 : -1, 0.4)) }
        let knees = p.knees ?? p.feet.enumerated().map { i, f in joint(p.hip, f, leg, p.kneeDir[min(i, p.kneeDir.count - 1)]) }
        var toes: [(Double, Double)] = []
        if p.toes?.isEmpty != true {
            for (i, f) in p.feet.enumerated() {
                var d: (Double, Double)
                if let t = p.toes { d = t[i] } else {
                    let k = knees[i], sx = f.0 - k.0, sy = f.1 - k.1, n = max(1e-6, (sx * sx + sy * sy).squareRoot())
                    d = (sy / n, -sx / n) // square to the shin, toes forward
                }
                toes.append((f.0 + d.0 * sole, f.1 + d.1 * sole))
            }
        }
        return (elbows, knees, toes)
    }

    static func man(_ ctx: CGContext, _ m: StickMan, _ v: View, _ world: LevelWorld) {
        let pose = pose(m, world)
        let face = m.dir
        let s = v.s
        let foot = v.pt(m.x, m.y)
        ctx.saveGState()
        ctx.translateBy(x: foot.x, y: foot.y)
        if m.state == .slip || m.state == .spat {
            ctx.translateBy(x: 0, y: -0.9 * s)
            ctx.rotate(by: m.spin * 2 * .pi)
            ctx.translateBy(x: 0, y: 0.9 * s)
        }
        if m.state == .swim {
            // Only what's above the water shows.
            var r = Int(floor(m.y - 0.4))
            let c = Int(floor(m.x))
            while world.page[c, r - 1] == .water { r -= 1 }
            let top = (Double(r) + 0.18 - m.y) * s
            ctx.clip(to: CGRect(x: -2 * s, y: -4 * s, width: 4 * s, height: 4 * s + top))
        }
        if m.hero { // a little taller than the others, except where the roof is low
            let big = 1.1 - 0.1 * m.duck
            ctx.scaleBy(x: big, y: big)
        }
        func q(_ p: (Double, Double)) -> CGPoint { CGPoint(x: p.0 * face * s, y: p.1 * s) }
        // Sooty after a dragon's fire: his pen goes charcoal, his face dark and his eyes white, until it wears off.
        let soot = min(1, m.soot * 1.6)
        let slime = m.soot > 0 ? 0 : min(1, m.slime * 1.5)
        let pen = slime > 0 ? mix(pens[m.pen % pens.count], 0x4f9a1c, slime) : mix(m.hero ? heroPen : pens[m.pen % pens.count], 0x2b2826, soot)
        ctx.setStrokeColor(pen)
        ctx.setLineWidth(max(1.2, s * 0.085))
        let shoulder = pose.shoulder, j = limbs(pose)
        if m.hero { gearBehind(ctx, m, pose, s, face) }
        ctx.setStrokeColor(pen)
        ctx.setLineWidth(max(1.2, s * (m.hero ? 0.1 : 0.085)))
        ctx.move(to: q(pose.neck)); ctx.addLine(to: q(pose.hip))
        for (i, f) in pose.feet.enumerated() {
            ctx.move(to: q(pose.hip)); ctx.addLine(to: q(j.knees[i])); ctx.addLine(to: q(f))
            if i < j.toes.count { ctx.addLine(to: q(j.toes[i])) }
        }
        for (i, h) in pose.hands.enumerated() {
            ctx.move(to: q(shoulder)); ctx.addLine(to: q(j.elbows[i])); ctx.addLine(to: q(h))
        }
        ctx.strokePath()
        let hr = 0.24 * s
        let hc = q(pose.head)
        if soot > 0.15 {
            // Hair standing on end.
            ctx.setLineWidth(max(1, s * 0.05))
            for a in [-0.55, -0.15, 0.25, 0.6] {
                let len = (0.12 + 0.1 * abs(sin(a * 7))) * soot * s
                let base = CGPoint(x: hc.x + sin(a) * hr, y: hc.y - cos(a) * hr)
                ctx.move(to: base)
                ctx.addLine(to: CGPoint(x: base.x + sin(a * 1.4) * len, y: base.y - cos(a * 1.4) * len))
            }
            ctx.strokePath()
            ctx.setLineWidth(max(1.2, s * 0.085))
        }
        ctx.setFillColor(slime > 0 ? mix(0xffffff, 0xbfe87a, slime) : mix(0xffffff, 0x55504c, soot))
        ctx.addEllipse(in: CGRect(x: hc.x - hr, y: hc.y - hr, width: hr * 2, height: hr * 2))
        ctx.drawPath(using: .fillStroke)
        let look = pose.lookBack ? -face : face
        if s >= 16 {
            let ex = hc.x + look * 0.08 * s, ey = hc.y - 0.03 * s
            ctx.setLineWidth(max(1, s * 0.045))
            switch pose.eyes {
            case .open:
                ctx.setFillColor(soot > 0.4 ? color(0xffffff) : pen)
                let e = soot > 0.4 ? 0.045 : 0.03 // white and wide, blinking out of the soot
                for dx in [-0.07, 0.07] {
                    ctx.fillEllipse(in: CGRect(x: ex + dx * s - e * s, y: ey - e * s, width: 2 * e * s, height: 2 * e * s))
                }
            case .none:
                break
            case .dizzy:
                for dx in [-0.07, 0.07] {
                    let cx = ex + dx * s, d = 0.035 * s
                    ctx.move(to: CGPoint(x: cx - d, y: ey - d)); ctx.addLine(to: CGPoint(x: cx + d, y: ey + d))
                    ctx.move(to: CGPoint(x: cx - d, y: ey + d)); ctx.addLine(to: CGPoint(x: cx + d, y: ey - d))
                }
                ctx.strokePath()
            }
            if pose.mouth {
                ctx.setFillColor(pen)
                ctx.fillEllipse(in: CGRect(x: hc.x + look * 0.1 * s - 0.035 * s, y: hc.y + 0.08 * s, width: 0.07 * s, height: 0.08 * s))
            }
        }
        if slime > 0.1 { drips(ctx, hc, hr, s, slime) }
        if m.hero {
            curls(ctx, hc, s, face: look, behind: pose.eyes == .none)
            gearInHand(ctx, m, pose, s, face)
        }
        if pose.eyes == .dizzy { stars(ctx, CGPoint(x: hc.x, y: hc.y - 0.38 * s), s, world.time) }
        ctx.restoreGState()
    }

    /// Stars going round a head whose top is at `c`.
    static func stars(_ ctx: CGContext, _ c: CGPoint, _ s: Double, _ time: Double, wide: Double = 0.38) {
        for i in 0..<3 {
            let a = time * 5 + Double(i) * 2 * .pi / 3
            star(ctx, CGPoint(x: c.x + cos(a) * wide * s, y: c.y + sin(a) * wide * 0.32 * s), 0.11 * s)
        }
    }

    static func star(_ ctx: CGContext, _ c: CGPoint, _ r: Double) {
        ctx.setFillColor(color(0xffc21a))
        for i in 0..<10 {
            let a = Double(i) * .pi / 5 - .pi / 2
            let rr = i % 2 == 0 ? r : r * 0.45
            let p = CGPoint(x: c.x + cos(a) * rr, y: c.y + sin(a) * rr)
            if i == 0 { ctx.move(to: p) } else { ctx.addLine(to: p) }
        }
        ctx.closePath()
        ctx.fillPath()
    }

    static func puff(_ ctx: CGContext, _ p: Puff, _ v: View) {
        let fade = 1 - p.age / p.life
        let at = v.pt(p.x, p.y)
        switch p.kind {
        case .dust:
            let r = (0.08 + 0.12 * p.age / p.life) * v.s
            ctx.setFillColor(color(0xb9b2a5, 0.7 * fade))
            ctx.fillEllipse(in: CGRect(x: at.x - r, y: at.y - r, width: 2 * r, height: 2 * r))
        case .drop:
            let r = 0.06 * v.s
            ctx.setFillColor(color(0x3a9be0, fade))
            ctx.fillEllipse(in: CGRect(x: at.x - r, y: at.y - r, width: 2 * r, height: 2 * r))
        case .smoke:
            let r = (0.1 + 0.18 * p.age / p.life) * v.s
            ctx.setFillColor(color(0x6b6660, 0.45 * fade))
            ctx.fillEllipse(in: CGRect(x: at.x - r, y: at.y - r, width: 2 * r, height: 2 * r))
        case .star:
            star(ctx, at, 0.16 * v.s * min(1, fade * 2))
        case .confetti:
            ctx.saveGState()
            ctx.translateBy(x: at.x, y: at.y)
            ctx.rotate(by: p.age * 8 + Double(p.tint))
            ctx.setFillColor(color(confetti[p.tint % confetti.count], min(1, fade * 2)))
            ctx.fill(CGRect(x: -0.08 * v.s, y: -0.04 * v.s, width: 0.16 * v.s, height: 0.08 * v.s))
            ctx.restoreGState()
        }
    }

    // MARK: Button pictures

    /// The picture on a tool's button: the piece itself, drawn on a scrap of grid paper.
    static func icon(_ tool: LevelTool, _ ctx: CGContext, size: Double) {
        var page = LevelPage(cols: 3, rows: 3)
        let s = size / 2.2
        var v = View(s: s, ox: (size - s) / 2 - s, oy: (size - s) / 2 - s)
        switch tool {
        case .block: page[1, 1] = .block
        case .ladder: page[1, 1] = .ladder
        case .spring: page[1, 1] = .spring
        case .trap: page[1, 1] = .trap
        case .banana: page[1, 1] = .banana
        case .slide, .waterslide:
            let p: Piece = tool == .slide ? .slideRight : .wetRight
            page[0, 0] = p; page[1, 1] = p
            v = View(s: size / 2.6, ox: size * 0.12, oy: size * 0.1)
        case .start, .home, .eraser, .water, .dragon, .volcano, .dino, .hero, .hand: break
        }
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        switch tool {
        case .water:
            emoji(ctx, "🌊", in: CGRect(x: size * 0.08, y: size * 0.08, width: size * 0.84, height: size * 0.84), standing: false)
        case .block: block(ctx, page, 1, 1, v)
        case .ladder: ladder(ctx, 1, 1, v)
        case .spring:
            // Big, and stretched tall, so the coil shows.
            spring(ctx, 0, 0, View(s: size * 0.8, ox: size * 0.1, oy: size * 0.04), squash: -0.25)
        case .trap:
            // Hanging open in a gap in the floor, over the dark below, so it reads as a door you fall through.
            let top = size * 0.24, left = size * 0.2, right = size * 0.8
            ctx.setFillColor(color(0x2b2f38))
            ctx.addPath(CGPath(roundedRect: CGRect(x: left, y: top, width: right - left, height: size * 0.62),
                               cornerWidth: size * 0.06, cornerHeight: size * 0.06, transform: nil))
            ctx.fillPath()
            ctx.setFillColor(color(0x8c94a3))
            ctx.setStrokeColor(pencil)
            ctx.setLineWidth(max(1, size * 0.03))
            for r in [CGRect(x: size * 0.02, y: top, width: left - size * 0.02, height: size * 0.18),
                      CGRect(x: right, y: top, width: size * 0.98 - right, height: size * 0.18)] {
                ctx.fill(r); ctx.stroke(r)
            }
            let d = (right - left) / 0.95
            trap(ctx, 0, 0, View(s: d, ox: left - 0.05 * d, oy: top - 0.1 * d), opening: nil, open: nil, time: 0, swing: 1.1)
        case .banana:
            emoji(ctx, "🍌", in: CGRect(x: size * 0.08, y: size * 0.08, width: size * 0.84, height: size * 0.84), standing: false)
        case .dragon:
            emoji(ctx, "🐉", in: CGRect(x: size * 0.06, y: size * 0.06, width: size * 0.88, height: size * 0.88), standing: false)
        case .hand:
            emoji(ctx, "✋", in: CGRect(x: size * 0.1, y: size * 0.1, width: size * 0.8, height: size * 0.8), standing: false)
        case .volcano:
            emoji(ctx, "🌋", in: CGRect(x: size * 0.06, y: size * 0.06, width: size * 0.88, height: size * 0.88), standing: false)
        case .dino:
            emoji(ctx, "🦖", in: CGRect(x: size * 0.06, y: size * 0.06, width: size * 0.88, height: size * 0.88), standing: false)
        case .hero:
            // Head and shoulders, so his sword, shield and hair show.
            var m = StickMan(id: -1, pen: 0, x: 0, y: 0)
            m.hero = true
            m.stride = 0.12
            ctx.saveGState()
            ctx.clip(to: CGRect(x: 0, y: 0, width: size, height: size * 0.96))
            man(ctx, m, View(s: size * 0.56, ox: size * 0.5, oy: size * 1.34), LevelWorld(page: page))
            ctx.restoreGState()
        case .slide, .waterslide:
            slide(ctx, page[0, 0], 0, 0, v, 0.2); slide(ctx, page[1, 1], 1, 1, v, 0.2)
        case .start:
            emoji(ctx, "🚪", in: CGRect(x: size * 0.08, y: size * 0.06, width: size * 0.84, height: size * 0.88), standing: false)
        case .home:
            house(ctx, 0, 1, View(s: size / 3.6, ox: size / 2 - size / 7.2, oy: size * 0.32), count: 0)
        case .eraser:
            ctx.saveGState()
            ctx.translateBy(x: size / 2, y: size / 2)
            ctx.rotate(by: -0.5)
            let body = CGRect(x: -size * 0.32, y: -size * 0.15, width: size * 0.64, height: size * 0.3)
            ctx.setFillColor(color(0xff9eb5))
            ctx.fill(body)
            ctx.setFillColor(color(0x5d8fd6))
            ctx.fill(CGRect(x: body.minX, y: body.minY, width: body.width * 0.35, height: body.height))
            ctx.setStrokeColor(pencil)
            ctx.setLineWidth(max(1, size * 0.03))
            ctx.stroke(body)
            ctx.restoreGState()
        }
    }
}
