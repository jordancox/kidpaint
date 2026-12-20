// Drawing the beasts and the hero's things. The dinosaur and the volcano are the emoji, like the dragon, worked as paper
// puppets: the dinosaur's jaw is cut out so it opens, and the volcano's plume only shows when it goes off.
import CoreGraphics
import Foundation

extension LevelDraw {
    // MARK: Volcano

    /// The mountain, five squares wide. Its picture's top part, the plume, comes up out of the crater as it erupts.
    static func volcano(_ ctx: CGContext, _ o: Volcano, _ v: View, time: Double) {
        guard let img = emojiImage("🌋") else { return }
        let rim = 0.46 // how far down the picture the crater is
        let h = Volcano.height / (1 - rim), w = h * Double(img.width) / Double(img.height)
        let shake = o.phase == .rumble ? 0.05 * sin(time * 70) : o.phase == .erupt ? 0.025 * sin(time * 50) : 0
        let box = CGRect(x: v.ox + (Double(o.c) + 0.5 - w / 2 + shake) * v.s, y: v.oy + (Double(o.r + 1) - h) * v.s, width: w * v.s, height: h * v.s)
        let top = box.minY + box.height * rim
        if o.phase == .erupt {
            let up = min(1, (2.8 - o.timer) / 0.3, o.timer / 0.5) // shoots up, and sinks back at the end
            ctx.saveGState()
            ctx.translateBy(x: 0, y: top)
            ctx.scaleBy(x: 1, y: max(0.01, up) * (1 + 0.05 * sin(time * 17)))
            ctx.translateBy(x: 0, y: -top)
            ctx.clip(to: CGRect(x: box.minX, y: box.minY, width: box.width, height: box.height * (rim + 0.02)))
            emoji(ctx, "🌋", in: box)
            ctx.restoreGState()
        }
        ctx.saveGState()
        ctx.clip(to: CGRect(x: box.minX, y: top, width: box.width, height: box.height * (1 - rim)))
        emoji(ctx, "🌋", in: box)
        ctx.restoreGState()
    }

    /// A rock in the air, glowing, with a tail of fire; on the ground it goes grey and shrinks away.
    static func rock(_ ctx: CGContext, _ k: Rock, _ v: View, _ time: Double) {
        func blob(_ x: Double, _ y: Double, _ rad: Double, _ c: CGColor) {
            let p = v.pt(x, y), q = rad * v.s
            ctx.setFillColor(c)
            ctx.fillEllipse(in: CGRect(x: p.x - q, y: p.y - q, width: 2 * q, height: 2 * q))
        }
        let heat = (k.cooling ?? Rock.cools) / Rock.cools, size = k.size * min(1, heat * 3)
        let y = k.cooling == nil ? k.y : k.y - size * 0.6
        if k.cooling == nil {
            for i in (1...4).reversed() {
                let back = Double(i) * 0.035
                blob(k.x - k.vx * back, y - k.vy * back, size * (1.1 - 0.2 * Double(i)), color(i > 2 ? 0xe8401c : 0xff9a1f, 0.55))
            }
            blob(k.x, y, size * 1.35, color(0xff9a1f, 0.9))
        }
        blob(k.x, y, size, mix(0x6f6a66, 0x7a2412, heat))
        blob(k.x - size * 0.25, y - size * 0.25, size * 0.45, mix(0x8b8682, 0xffb13a, heat))
    }

    // MARK: Dinosaur

    /// The dinosaur in points of its picture (150 by 130, facing left): its feet's middle, and the part that lifts when
    /// its mouth opens, cut along its lips just under the teeth and hinged at the corner of its mouth.
    private static let dinoSize = (w: 150.0, h: 130.0), dinoFeet = 64.0
    private static let dinoHinge = CGPoint(x: 41, y: 19)
    private static let dinoLips: [CGPoint] = [(4, 41.5), (12, 43), (16, 40), (22, 36.5), (29, 33.5), (33, 29.5), (36, 23.5), (41, 19)].map { CGPoint(x: $0.0, y: $0.1) }
    static let dinoTall = 2.9

    static func dino(_ ctx: CGContext, _ d: Dino, _ v: View, _ world: LevelWorld, asleep: Bool = false) {
        guard emojiImage("🦖") != nil else { return }
        let time = world.time
        let k = dinoTall * v.s / dinoSize.h // points on the screen per point of the picture
        // Rocking from foot to foot as it walks; leaning right in for a bite; head back for a burp; over on its back.
        let step = d.stride * .pi / 0.9
        var lean = asleep ? 0.02 * sin(time * 1.6) : 0.07 * sin(step)
        switch d.state {
        case .walk: lean -= d.chasing ? 0.16 : 0
        case .chew:
            let u = 1 - d.timer / Dino.chews // down to him, then up with him
            lean = u < 0.2 ? -0.36 : -0.36 * max(0, 1 - (u - 0.2) / 0.25) + 0.05 * sin(time * 28) * u
        case .burp: lean = d.timer > 0.25 || d.belly.isEmpty ? 0.12 : -0.2
        case .flop: lean = 0.05 * sin(time * 6)
        }
        let hop = d.state == .walk ? abs(sin(step)) * 0.07 : 0
        let at = v.pt(d.x, d.y - hop)
        let whole = CGRect(x: -dinoFeet, y: -dinoSize.h, width: dinoSize.w, height: dinoSize.h)
        func p(_ q: CGPoint) -> CGPoint { CGPoint(x: q.x - dinoFeet, y: q.y - dinoSize.h) } // the picture's point, from its feet
        let bite = 0.22, eaten = 1 - d.timer / Dino.chews
        if let m = d.mouthful, eaten < bite { man(ctx, m, v, world) } // still on his feet as the mouth comes down on him

        ctx.saveGState()
        ctx.translateBy(x: at.x, y: at.y)
        ctx.scaleBy(x: d.dir > 0 ? -k : k, y: k)
        if d.over > 0 { // turned over about its middle, so it ends up on its back on the ground
            ctx.translateBy(x: 0, y: -dinoSize.h / 2)
            ctx.rotate(by: 2.85 * d.over)
            ctx.translateBy(x: 0, y: dinoSize.h / 2)
        }
        ctx.rotate(by: lean)
        let full = Double(d.belly.count)
        let lips = CGMutablePath(), head = CGMutablePath()
        lips.addLines(between: dinoLips.map(p))
        head.addPath(lips)
        head.addLines(between: (dinoLips + [CGPoint(x: 47, y: -4), CGPoint(x: -6, y: -4), CGPoint(x: -6, y: 41.5)]).map(p))
        head.closeSubpath()
        let hinge = p(dinoHinge), open = 0.5 * d.jaw

        // The inside of its mouth, behind both jaws.
        if open > 0.02 {
            ctx.setFillColor(color(0x7d1420))
            ctx.move(to: hinge)
            for q in dinoLips.dropFirst(1).dropLast() { ctx.addLine(to: p(CGPoint(x: q.x + 2, y: q.y + 2))) }
            let lip = p(CGPoint(x: 13, y: 38)), c = cos(open), n = sin(open)
            ctx.addLine(to: CGPoint(x: hinge.x + (lip.x - hinge.x) * c - (lip.y - hinge.y) * n,
                                    y: hinge.y + (lip.x - hinge.x) * n + (lip.y - hinge.y) * c))
            ctx.closePath()
            ctx.fillPath()
        }
        // The man it has caught, behind its lower jaw: head in its mouth, he's lifted off his feet, swung level, and goes in.
        if var m = d.mouthful, eaten >= bite {
            m.state = .fall
            (m.x, m.y) = (0, 0) // drawn from where the picture's been moved to
            m.duck = 0; m.grip = 0
            m.dir = 1
            let size = v.s / k, up = min(1, (eaten - bite) / 0.25), down = max(0, (eaten - 0.45) / 0.5)
            let lip = p(CGPoint(x: 18, y: 36))
            ctx.saveGState()
            ctx.clip(to: CGRect(x: -3 * dinoSize.w, y: -2 * dinoSize.h, width: 3 * dinoSize.w + p(CGPoint(x: 44, y: 0)).x, height: 3 * dinoSize.h))
            ctx.translateBy(x: lip.x, y: lip.y)
            ctx.rotate(by: .pi / 2 * up + 0.1 * sin(time * 30))
            man(ctx, m, View(s: size, ox: 0, oy: size * (1.5 - 1.6 * min(1, down))), world)
            ctx.restoreGState()
        }
        // Everything but the top of its head.
        ctx.saveGState()
        ctx.addRect(whole.insetBy(dx: -4, dy: -4))
        ctx.addPath(head)
        ctx.clip(using: .evenOdd)
        emoji(ctx, "🦖", in: whole)
        ctx.restoreGState()
        if full > 0 { tummy(ctx, d, time, world) }
        // The top of its head, lifted.
        ctx.saveGState()
        ctx.translateBy(x: hinge.x, y: hinge.y)
        ctx.rotate(by: open)
        ctx.translateBy(x: -hinge.x, y: -hinge.y)
        ctx.addPath(head)
        ctx.clip()
        emoji(ctx, "🦖", in: whole)
        ctx.restoreGState()
        ctx.restoreGState()

        if d.state == .flop { stars(ctx, v.pt(d.x - d.dir * 0.2, d.y - dinoTall - 0.1), v.s, time, wide: 0.7) }
        if asleep { snore(ctx, v, d.x + d.dir * 0.9, d.y - dinoTall, d.dir, time) }
    }

    /// Its tummy with people in it: rounder for each one, and they show through, kicking.
    private static func tummy(_ ctx: CGContext, _ d: Dino, _ time: Double, _ world: LevelWorld) {
        let n = Double(d.belly.count)
        let wob = 1 + 0.04 * sin(time * 9)
        let box = CGRect(x: 62 - dinoFeet - (13 + 4 * n) * wob, y: 66 - dinoSize.h - (12 + 3 * n) / wob,
                         width: 2 * (13 + 4 * n) * wob, height: 2 * (12 + 3 * n) / wob)
        ctx.setFillColor(color(0xb9e86a, 0.92))
        ctx.setStrokeColor(color(0x2f6b14))
        ctx.setLineWidth(1.6)
        ctx.addEllipse(in: box)
        ctx.drawPath(using: .fillStroke)
        for (i, man0) in d.belly.enumerated() {
            var m = man0
            m.state = .sit
            (m.x, m.y) = (0, 0)
            m.slime = 0; m.soot = 0; m.duck = 0; m.grip = 0
            m.dir = i % 2 == 0 ? 1 : -1
            let size = 17.0
            let x = box.midX + (Double(i) - (n - 1) / 2) * 13, y = box.midY + size * 0.6 + 1.5 * sin(time * 11 + Double(i) * 2)
            man(ctx, m, View(s: size, ox: x, oy: y), world)
        }
    }

    /// Dinosaur slime on a man's head, running down it.
    static func drips(_ ctx: CGContext, _ hc: CGPoint, _ hr: Double, _ s: Double, _ slime: Double) {
        ctx.setFillColor(color(0x7cc832, 0.95))
        ctx.addArc(center: hc, radius: hr * 1.12, startAngle: .pi * 1.08, endAngle: .pi * 1.92, clockwise: false)
        ctx.closePath()
        ctx.fillPath()
        for (dx, len) in [(-0.8, 0.22), (-0.25, 0.1), (0.35, 0.16), (0.85, 0.26)] {
            let w = 0.07 * s
            let r = CGRect(x: hc.x + dx * hr - w / 2, y: hc.y - hr * 0.45, width: w, height: max(w, (len + 0.1) * slime * s))
            ctx.addPath(CGPath(roundedRect: r, cornerWidth: w / 2, cornerHeight: w / 2, transform: nil))
        }
        ctx.fillPath()
    }

    // MARK: The hero's things

    static let heroPen: UInt32 = 0x1b3a8a

    /// How far down his sword has come: 0 wound up, 1 all the way.
    static func swing(_ m: StickMan) -> Double {
        let u = max(0, min(1, (1 - m.timer / LevelWorld.swing - 0.25) / 0.3))
        return u * u * (3 - 2 * u)
    }

    /// A mop of brown curls, round and bumpy, over the top of his head and down the back of it.
    static func curls(_ ctx: CGContext, _ hc: CGPoint, _ s: Double, face: Double, behind: Bool) {
        // Each curl: the angle from straight up (towards his face is positive), how far out, and how big.
        let mop: [(Double, Double, Double)] = behind
            ? [(-1.9, 0.2, 0.1), (1.9, 0.2, 0.1), (-1.3, 0.24, 0.11), (1.3, 0.24, 0.11), (-0.75, 0.26, 0.12), (0.75, 0.26, 0.12),
               (0, 0.27, 0.13), (0, 0.08, 0.16), (2.6, 0.14, 0.11), (-2.6, 0.14, 0.11)]
            : [(-2.1, 0.23, 0.09), (-1.6, 0.25, 0.11), (-1.05, 0.26, 0.12), (-0.5, 0.27, 0.12), (0.05, 0.27, 0.12),
               (0.55, 0.27, 0.1), (0.95, 0.27, 0.07), (-1.0, 0.16, 0.1), (-0.3, 0.2, 0.08)]
        func each(_ grow: Double, _ c: CGColor, shift: Double = 0) {
            ctx.setFillColor(c)
            for (a, out, r) in mop {
                let x = hc.x + sin(a) * out * s * face, y = hc.y - cos(a) * out * s - shift * s, q = (r + grow) * s
                ctx.fillEllipse(in: CGRect(x: x - q, y: y - q, width: 2 * q, height: 2 * q))
            }
        }
        each(0.022, color(0x5f3a17))
        each(0, color(0xa56d35))
        each(-0.055, color(0xcf9a58), shift: 0.025)
        // A little ring in some of them, so they read as curls.
        guard s >= 24 else { return }
        ctx.setStrokeColor(color(0x7b4c20))
        ctx.setLineWidth(max(0.7, s * 0.018))
        for (i, (a, out, r)) in mop.enumerated() where i % 2 == 0 {
            let c = CGPoint(x: hc.x + sin(a) * out * s * face, y: hc.y - cos(a) * out * s)
            ctx.addArc(center: c, radius: r * 0.5 * s, startAngle: 0.4 + a, endAngle: 4.6 + a, clockwise: false)
            ctx.strokePath()
        }
    }

    /// Does he need his hands? Then the sword and shield are on his back.
    private static func handsFull(_ m: StickMan) -> Bool { [.climb, .swim, .crawl, .cling, .wallJump, .slide].contains(m.state) || m.duck > 0 }

    static func gearBehind(_ ctx: CGContext, _ m: StickMan, _ p: Pose, _ s: Double, _ face: Double) {
        guard handsFull(m) else { return }
        let mid = ((p.neck.0 + p.hip.0) / 2, (p.neck.1 + p.hip.1) / 2)
        let a = atan2((p.neck.0 - p.hip.0), -(p.neck.1 - p.hip.1)) // how far his back leans forward
        let off = m.state == .climb ? 0.0 : -0.13
        let c = (mid.0 + cos(a) * off, mid.1 + sin(a) * off)
        sword(ctx, CGPoint(x: (c.0 + sin(a) * 0.3) * face * s, y: (c.1 - cos(a) * 0.3) * s), (-sin(a) * face, cos(a)), s * 0.75)
        shield(ctx, CGPoint(x: c.0 * face * s, y: c.1 * s), s * 0.85, turn: a * face)
    }

    static func gearInHand(_ ctx: CGContext, _ m: StickMan, _ p: Pose, _ s: Double, _ face: Double) {
        guard !handsFull(m) else {
            if m.state == .climb { gearBehind(ctx, m, p, s, face) } // seen from behind, it's in front of him
            return
        }
        let h = p.hands[0], g = p.hands[1]
        // Up and a little back; sweeping over and down for a blow.
        let a = m.state == .strike ? -2.2 + 2.6 * swing(m) : m.state == .wait ? -1.4 : -1.85
        sword(ctx, CGPoint(x: h.0 * face * s, y: h.1 * s), (cos(a) * face, sin(a)), s)
        shield(ctx, CGPoint(x: g.0 * face * s, y: g.1 * s), s, turn: 0)
    }

    /// A sword held at `at`, pointing along `to`.
    static func sword(_ ctx: CGContext, _ at: CGPoint, _ to: (Double, Double), _ s: Double) {
        func q(_ along: Double, _ side: Double) -> CGPoint {
            CGPoint(x: at.x + (to.0 * along - to.1 * side) * s, y: at.y + (to.1 * along + to.0 * side) * s)
        }
        ctx.setStrokeColor(color(0x4a5568))
        ctx.setFillColor(color(0xdfe7f2))
        ctx.setLineWidth(max(0.8, s * 0.035))
        ctx.addLines(between: [q(0.12, -0.06), q(0.85, -0.05), q(1.0, 0), q(0.85, 0.05), q(0.12, 0.06)])
        ctx.closePath()
        ctx.drawPath(using: .fillStroke)
        ctx.setStrokeColor(color(0xd99a1c))
        ctx.setLineWidth(max(1.2, s * 0.085))
        ctx.move(to: q(0.12, -0.16)); ctx.addLine(to: q(0.12, 0.16))
        ctx.move(to: q(-0.1, 0)); ctx.addLine(to: q(0.12, 0))
        ctx.strokePath()
    }

    /// A blue shield with a gold star.
    static func shield(_ ctx: CGContext, _ at: CGPoint, _ s: Double, turn: Double) {
        ctx.saveGState()
        ctx.translateBy(x: at.x, y: at.y)
        ctx.rotate(by: turn)
        let w = 0.27 * s, h = 0.34 * s
        ctx.move(to: CGPoint(x: -w, y: -h * 0.85))
        ctx.addQuadCurve(to: CGPoint(x: w, y: -h * 0.85), control: CGPoint(x: 0, y: -h * 1.15))
        ctx.addQuadCurve(to: CGPoint(x: 0, y: h * 1.1), control: CGPoint(x: w * 1.05, y: h * 0.6))
        ctx.addQuadCurve(to: CGPoint(x: -w, y: -h * 0.85), control: CGPoint(x: -w * 1.05, y: h * 0.6))
        ctx.closePath()
        ctx.setFillColor(color(0x2f7be0))
        ctx.setStrokeColor(color(0xd5dce6))
        ctx.setLineWidth(max(1, s * 0.07))
        ctx.drawPath(using: .fillStroke)
        star(ctx, CGPoint(x: 0, y: -h * 0.1), 0.15 * s)
        ctx.restoreGState()
    }
}
