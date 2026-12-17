// Drawing the level maker: grid paper, the pieces in coloured pencil, the stick men in felt pen. Core Graphics only,
// into any context whose y grows downward (the iPad's screen, or the Mac check's pictures), so both draw the same.
// Lines wobble a little, the same way every time for each square, as if drawn by hand.
import CoreGraphics
import Foundation

/// What a finger draws with.
enum LevelTool: String, CaseIterable {
    case block, ladder, slide, waterslide, water, spring, trap, banana, start, home, eraser
}

enum LevelDraw {
    /// Where the page sits on the screen: `s` points per square, the page's top left corner at (ox, oy).
    struct View: Equatable {
        var s: Double
        var ox: Double
        var oy: Double
        func pt(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: ox + x * s, y: oy + y * s) }
    }

    static func color(_ hex: UInt32, _ a: Double = 1) -> CGColor {
        CGColor(srgbRed: CGFloat((hex >> 16) & 0xff) / 255, green: CGFloat((hex >> 8) & 0xff) / 255,
                blue: CGFloat(hex & 0xff) / 255, alpha: CGFloat(a))
    }

    static let desk = color(0xcfe6fb)
    static let paper = color(0xfffdf7)
    static let line = color(0x9fc0e3)
    static let pencil = color(0x3a3f4a)
    static let pens: [UInt32] = [0x1d1d1f, 0x1f5fd1, 0xd12f2f, 0x1f9e4a, 0x8a3fd1, 0xe0761f]
    static let confetti: [UInt32] = [0xff5a5f, 0xffd23a, 0x3ecf6e, 0x3aa0ff, 0xb56cff, 0xff9a3a]

    /// A steady wobble in -1...1 for square (a, b), mark k.
    static func wob(_ a: Int, _ b: Int, _ k: Int) -> Double {
        var h = UInt64(bitPattern: Int64(a &* 73_856_093 ^ b &* 19_349_663 ^ k &* 83_492_791))
        h ^= h >> 33; h &*= 0xff51afd7ed558ccd; h ^= h >> 33; h &*= 0xc4ceb9fe1a85ec53; h ^= h >> 33
        return Double(h % 2001) / 1000 - 1
    }

    // MARK: The whole page

    static func draw(_ ctx: CGContext, _ world: LevelWorld, _ v: View, size: CGSize) {
        let page = world.page
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.setFillColor(desk)
        ctx.fill(CGRect(origin: .zero, size: size))

        let sheet = CGRect(x: v.ox, y: v.oy, width: Double(page.cols) * v.s, height: Double(page.rows) * v.s)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: 3), blur: 10, color: color(0x3d6a99, 0.35))
        ctx.setFillColor(paper)
        ctx.fill(sheet)
        ctx.restoreGState()

        let c0 = max(0, Int(floor(-v.ox / v.s)) - 1), c1 = min(page.cols - 1, Int(floor((Double(size.width) - v.ox) / v.s)) + 1)
        let r0 = max(0, Int(floor(-v.oy / v.s)) - 1), r1 = min(page.rows - 1, Int(floor((Double(size.height) - v.oy) / v.s)) + 2)
        guard c0 <= c1, r0 <= r1 else { return }

        // The squares.
        ctx.saveGState()
        ctx.clip(to: sheet)
        ctx.setStrokeColor(line)
        ctx.setLineWidth(max(0.5, min(1.2, v.s * 0.045)))
        ctx.setAlpha(v.s < 12 ? 0.55 : 0.9)
        for c in c0...(c1 + 1) {
            let x = v.ox + Double(c) * v.s
            ctx.move(to: CGPoint(x: x, y: max(sheet.minY, 0)))
            ctx.addLine(to: CGPoint(x: x, y: min(sheet.maxY, Double(size.height))))
        }
        for r in r0...(r1 + 1) {
            let y = v.oy + Double(r) * v.s
            ctx.move(to: CGPoint(x: max(sheet.minX, 0), y: y))
            ctx.addLine(to: CGPoint(x: min(sheet.maxX, Double(size.width)), y: y))
        }
        ctx.strokePath()
        ctx.setAlpha(1)

        // Water first, so slides and men sit in front of it; then everything else.
        for r in r0...r1 { for c in c0...c1 where page[c, r] == .water { water(ctx, page, c, r, v, world.time) } }
        for r in r0...r1 {
            for c in c0...c1 {
                let p = page[c, r]
                switch p {
                case .empty, .water, .start, .home: break
                case .block: block(ctx, page, c, r, v)
                case .ladder: ladder(ctx, c, r, v)
                case .slideRight, .slideLeft, .wetRight, .wetLeft: slide(ctx, p, c, r, v, world.time)
                case .spring: spring(ctx, c, r, v, squash: world.springSquash[r * page.cols + c] ?? 0)
                case .trap: trap(ctx, c, r, v, opening: world.trapOpening[r * page.cols + c],
                                 open: world.trapOpen[r * page.cols + c], time: world.time)
                case .banana: banana(ctx, c, r, v)
                }
            }
        }
        if let d = page.find(.start) { door(ctx, d.c, d.r, v, open: world.waiting > 0) }
        if let h = page.find(.home) { house(ctx, h.c, h.r, v, count: world.homeCount, marksLeft: h.c > page.cols - 5) }
        ctx.restoreGState()

        for m in world.men { man(ctx, m, v, world) }
        for p in world.puffs { puff(ctx, p, v) }
    }

    // MARK: Pieces

    /// A pencil line from a to b (in squares), bowed a little by the wobble of square (c, r), mark k.
    static func stroke(_ ctx: CGContext, _ v: View, _ a: (Double, Double), _ b: (Double, Double), _ c: Int, _ r: Int, _ k: Int) {
        let mx = (a.0 + b.0) / 2, my = (a.1 + b.1) / 2
        let dx = b.0 - a.0, dy = b.1 - a.1
        let bow = wob(c, r, k) * 0.05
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
        // An outline only where the block meets something else.
        ctx.setStrokeColor(pencil)
        ctx.setLineWidth(max(1, v.s * 0.07))
        let j = { (k: Int) in 0.04 * wob(c, r, k) }
        if page[c, r - 1] != .block { stroke(ctx, v, (x, y + j(2)), (x + 1, y + j(3)), c, r, 4) }
        if page[c, r + 1] != .block && r + 1 < page.rows { stroke(ctx, v, (x, y + 1 + j(5)), (x + 1, y + 1 + j(6)), c, r, 7) }
        if page[c - 1, r] != .block { stroke(ctx, v, (x + j(8), y), (x + j(9), y + 1), c, r, 11) }
        if page[c + 1, r] != .block { stroke(ctx, v, (x + 1 + j(12), y), (x + 1 + j(13), y + 1), c, r, 14) }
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

    static func trap(_ ctx: CGContext, _ c: Int, _ r: Int, _ v: View, opening: Double?, open: Double?, time: Double) {
        let x = Double(c), y = Double(r)
        ctx.saveGState()
        let hinge = v.pt(x + 0.05, y + 0.1)
        ctx.translateBy(x: hinge.x, y: hinge.y)
        if open != nil {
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
        let x = Double(c) + 0.5, y = Double(r) + 0.98
        ctx.setFillColor(color(0xffd23a))
        ctx.setStrokeColor(color(0x8a6a10))
        ctx.setLineWidth(max(0.8, v.s * 0.05))
        // Three flaps of peel lying open, and the stalk.
        for (dx, h) in [(-0.28, 0.16), (0.0, 0.3), (0.28, 0.16)] {
            ctx.move(to: v.pt(x + dx * 0.4, y))
            ctx.addQuadCurve(to: v.pt(x + dx, y - h), control: v.pt(x + dx * 1.2, y - 0.02))
            ctx.addQuadCurve(to: v.pt(x + dx * 0.4 + 0.08, y), control: v.pt(x + dx * 0.5 + 0.1, y - h * 0.6))
            ctx.closePath()
        }
        ctx.drawPath(using: .fillStroke)
        ctx.setStrokeColor(color(0x5b3b12))
        ctx.setLineWidth(max(1, v.s * 0.07))
        ctx.move(to: v.pt(x + 0.02, y - 0.05)); ctx.addLine(to: v.pt(x + 0.06, y - 0.16))
        ctx.strokePath()
    }

    static func door(_ ctx: CGContext, _ c: Int, _ r: Int, _ v: View, open: Bool) {
        let x = Double(c), y = Double(r)
        let frame = CGRect(x: v.ox + (x + 0.05) * v.s, y: v.oy + (y - 0.85) * v.s, width: 0.9 * v.s, height: 1.85 * v.s)
        ctx.setFillColor(color(0x3a2a1c))
        ctx.fill(frame)
        let leaf = open ? frame.insetBy(dx: 0.05 * v.s, dy: 0.05 * v.s).offsetBy(dx: -0.25 * v.s, dy: 0)
            .insetBy(dx: 0.2 * v.s, dy: 0) : frame.insetBy(dx: 0.05 * v.s, dy: 0.05 * v.s)
        ctx.setFillColor(color(0x9a6232))
        ctx.fill(leaf)
        ctx.setStrokeColor(color(0x5a3612))
        ctx.setLineWidth(max(1, v.s * 0.06))
        ctx.stroke(frame)
        ctx.setFillColor(color(0xffd23a))
        let knob = open ? CGPoint(x: leaf.minX + 0.1 * v.s, y: leaf.midY) : CGPoint(x: leaf.maxX - 0.15 * v.s, y: leaf.midY)
        ctx.fillEllipse(in: CGRect(x: knob.x - 0.07 * v.s, y: knob.y - 0.07 * v.s, width: 0.14 * v.s, height: 0.14 * v.s))
        // A green arrow over it: the way they go.
        ctx.setStrokeColor(color(0x1f9e4a))
        ctx.setLineWidth(max(1.2, v.s * 0.09))
        let ay = y - 1.2
        ctx.move(to: v.pt(x + 0.15, ay)); ctx.addLine(to: v.pt(x + 0.85, ay))
        ctx.move(to: v.pt(x + 0.6, ay - 0.2)); ctx.addLine(to: v.pt(x + 0.85, ay)); ctx.addLine(to: v.pt(x + 0.6, ay + 0.2))
        ctx.strokePath()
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

    /// A stick man's joints, in squares from his feet, facing right; y grows downward.
    struct Pose {
        var neck: (Double, Double), hip: (Double, Double), head: (Double, Double)
        var hands: [(Double, Double)], feet: [(Double, Double)]
        var eyes = Eyes.open
        var mouth = false
        enum Eyes { case open, dizzy, none }
    }

    static func pose(_ m: StickMan, _ world: LevelWorld) -> Pose {
        // Four drawings a stride, like a flip book: the legs always apart, one foot lifting in turn.
        let frame = floor(m.stride * 3.2)
        let p = frame * .pi / 2 + .pi / 4
        let t = floor(world.time * 12) / 12
        switch m.state {
        case .walk:
            let a = 0.3 * sin(p), lift = 0.12 * max(0, cos(p))
            return Pose(neck: (0.04, -1.3), hip: (0, -0.8), head: (0.07, -1.55),
                        hands: [(-0.9 * a + 0.04, -0.74), (0.9 * a + 0.04, -0.74)],
                        feet: [(a, a > 0 ? 0 : -lift), (-a, a > 0 ? -lift : 0)])
        case .land:
            return Pose(neck: (0.04, -1.05), hip: (0, -0.55), head: (0.07, -1.3),
                        hands: [(0.45, -0.85), (-0.4, -0.8)], feet: [(0.3, 0), (-0.3, 0)])
        case .climb:
            // From behind, hands and feet on the ladder's sides, one side reaching up and then the other.
            let s = sin(p)
            return Pose(neck: (0, -1.3), hip: (0, -0.8), head: (0, -1.55),
                        hands: [(-0.4, -1.8 + 0.16 * s), (0.4, -1.8 - 0.16 * s)],
                        feet: [(-0.26, -0.15 - 0.14 * s), (0.26, -0.15 + 0.14 * s)], eyes: .none)
        case .hop:
            return Pose(neck: (0.05, -1.3), hip: (0, -0.8), head: (0.1, -1.55),
                        hands: [(-0.3, -1.05), (0.35, -1.0)], feet: [(0.22, -0.2), (-0.18, -0.1)])
        case .fall, .slip:
            let w = 0.1 * sin(t * 40)
            return Pose(neck: (0, -1.3), hip: (0, -0.8), head: (0, -1.55),
                        hands: [(-0.38, -1.9 + w), (0.38, -1.9 - w)], feet: [(-0.25, -0.02), (0.25, -0.08)],
                        mouth: true)
        case .slide:
            return Pose(neck: (-0.22, -0.82), hip: (0, -0.3), head: (-0.3, -1.06),
                        hands: [(0.3, -1.28), (-0.72, -1.2)], feet: [(0.6, -0.22), (0.55, -0.12)], mouth: true)
        case .sit:
            let w = 0.04 * sin(world.time * 9)
            return Pose(neck: (-0.05, -0.85), hip: (0, -0.3), head: (-0.06 + w, -1.1),
                        hands: [(0.25, -0.35), (-0.3, -0.3)], feet: [(0.55, -0.05), (0.45, 0)], eyes: .dizzy)
        case .splat:
            return Pose(neck: (0.42, -0.16), hip: (-0.1, -0.14), head: (0.68, -0.2),
                        hands: [(0.9, -0.1), (0.15, -0.35)], feet: [(-0.75, -0.1), (-0.7, -0.3)], eyes: .dizzy)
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

    static func man(_ ctx: CGContext, _ m: StickMan, _ v: View, _ world: LevelWorld) {
        let pose = pose(m, world)
        let face = m.dir
        let s = v.s
        let foot = v.pt(m.x, m.y)
        ctx.saveGState()
        ctx.translateBy(x: foot.x, y: foot.y)
        if m.state == .slip {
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
        func q(_ p: (Double, Double)) -> CGPoint { CGPoint(x: p.0 * face * s, y: p.1 * s) }
        let pen = color(pens[m.pen % pens.count])
        ctx.setStrokeColor(pen)
        ctx.setLineWidth(max(1.2, s * 0.085))
        let shoulder = (pose.neck.0 + (pose.hip.0 - pose.neck.0) * 0.12, pose.neck.1 + (pose.hip.1 - pose.neck.1) * 0.12)
        ctx.move(to: q(pose.neck)); ctx.addLine(to: q(pose.hip))
        for f in pose.feet { ctx.move(to: q(pose.hip)); ctx.addLine(to: q(f)) }
        for h in pose.hands { ctx.move(to: q(shoulder)); ctx.addLine(to: q(h)) }
        ctx.strokePath()
        let hr = 0.24 * s
        let hc = q(pose.head)
        ctx.setFillColor(color(0xffffff))
        ctx.addEllipse(in: CGRect(x: hc.x - hr, y: hc.y - hr, width: hr * 2, height: hr * 2))
        ctx.drawPath(using: .fillStroke)
        if s >= 16 {
            let ex = hc.x + face * 0.08 * s, ey = hc.y - 0.03 * s
            ctx.setLineWidth(max(1, s * 0.045))
            switch pose.eyes {
            case .open:
                ctx.setFillColor(pen)
                for dx in [-0.07, 0.07] {
                    ctx.fillEllipse(in: CGRect(x: ex + dx * s - 0.03 * s, y: ey - 0.03 * s, width: 0.06 * s, height: 0.06 * s))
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
                ctx.fillEllipse(in: CGRect(x: hc.x + face * 0.1 * s - 0.035 * s, y: hc.y + 0.08 * s, width: 0.07 * s, height: 0.08 * s))
            }
        }
        if pose.eyes == .dizzy {
            // Stars going round his head.
            for i in 0..<3 {
                let a = world.time * 5 + Double(i) * 2 * .pi / 3
                let sc = CGPoint(x: hc.x + cos(a) * 0.38 * s, y: hc.y - 0.38 * s + sin(a) * 0.12 * s)
                star(ctx, sc, 0.11 * s)
            }
        }
        ctx.restoreGState()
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
        case .water: page[1, 1] = .water; page[1, 0] = .empty
        case .spring: page[1, 1] = .spring
        case .trap: page[1, 1] = .trap
        case .banana: page[1, 1] = .banana
        case .slide, .waterslide:
            let p: Piece = tool == .slide ? .slideRight : .wetRight
            page[0, 0] = p; page[1, 1] = p
            v = View(s: size / 2.6, ox: size * 0.12, oy: size * 0.1)
        case .start, .home, .eraser: break
        }
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        switch tool {
        case .water: water(ctx, page, 1, 1, v, 0.3)
        case .block: block(ctx, page, 1, 1, v)
        case .ladder: ladder(ctx, 1, 1, v)
        case .spring: spring(ctx, 1, 1, v, squash: 0)
        case .trap: trap(ctx, 1, 1, v, opening: nil, open: nil, time: 0)
        case .banana:
            let big = View(s: size / 1.3, ox: size / 2 - size / 2.6, oy: size * 0.2 - size / 1.3 * 0.3)
            banana(ctx, 0, 0, big)
        case .slide, .waterslide:
            slide(ctx, page[0, 0], 0, 0, v, 0.2); slide(ctx, page[1, 1], 1, 1, v, 0.2)
        case .start:
            door(ctx, 0, 1, View(s: size / 2.6, ox: size / 2 - size / 5.2, oy: size * 0.1), open: false)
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
