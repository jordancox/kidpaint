// The beasts, and the hero who deals with them. They doze until the men come out.
// A dragon breathes fire in bursts: a man caught in it jumps, goes sooty with his hair on end, and runs back the way he
// came. A volcano rumbles, then throws out glowing rocks and runs with lava, nobody knows when; the rocks and the lava
// do to a man what the fire does. A dinosaur walks about, chases men and swallows them whole; a few seconds later it
// burps them all up again, slimy but unhurt, and nothing eats a slimy man. The hero walks with the men but is stronger:
// he jumps higher and further, falls on his feet, fire and rocks stop at his shield, and a knock from his sword puts a
// dragon to sleep and lays a dinosaur on its back, which shakes out everyone it swallowed. He goes home last.
import Foundation

/// A dragon's fire at this moment: from its mouth (x, y) the way it faces, `length` squares long.
struct Flame {
    var c: Int, r: Int
    var x: Double, y: Double, dir: Double, length: Double
}

struct Volcano {
    enum Phase { case rest, rumble, erupt }
    let c: Int, r: Int
    var phase = Phase.rest
    /// Seconds until the next phase, and until the next rock.
    var timer: Double
    var nextRock = 0.0

    /// Where the lava comes out: the mountain is this high over its foot.
    static let height = 2.66
    var crater: (x: Double, y: Double) { (Double(c) + 0.5, Double(r + 1) - Volcano.height) }
}

/// A glowing rock out of a volcano; once it lands it cools and is gone.
struct Rock {
    var x: Double, y: Double, vx: Double, vy: Double
    var size: Double
    /// It has hit someone already, and won't hit anyone else.
    var spent = false
    /// On the ground: seconds left before it's gone.
    var cooling: Double?
    static let cools = 1.6
}

struct Dino {
    enum State { case walk, chew, burp, flop }
    /// Its square on the page, where it sets out from.
    let c: Int, r: Int
    var x: Double, y: Double
    var dir: Double
    var vy = 0.0
    /// Dangling from a finger.
    var held = false
    var state = State.walk
    var timer = 0.0
    var stride = 0.0
    var chasing = false
    /// How far over on its back it is, 0 to 1, and how wide its mouth is open.
    var over = 0.0, jaw = 0.0
    /// The man in its mouth, and the ones it has swallowed.
    var mouthful: StickMan?
    var belly: [StickMan] = []
    /// Seconds until it burps, until it's hungry again, until it may turn round again, and until it can slip again.
    var digest = 0.0, full = 0.0, turnRest = 0.0, steady = 0.0

    var someoneInside: Bool { mouthful != nil || !belly.isEmpty }

    static let walks = 1.5, runs = 3.4
    static let holds = 3, digests = 5.0
    static let chews = 0.8, burps = 0.5
}

extension LevelWorld {
    /// The beasts on the page as it is now. Ones already there carry on with what they were doing.
    func findBeasts() {
        var dragons: [(c: Int, r: Int, dir: Double)] = [], fires: [Volcano] = [], eggs: [(c: Int, r: Int)] = []
        for (i, p) in page.cells.enumerated() {
            let c = i % page.cols, r = i / page.cols
            if p.facing != 0 { dragons.append((c, r, p.facing)) }
            if p == .volcano {
                fires.append(volcanoes.first { $0.c == c && $0.r == r } ?? Volcano(c: c, r: r, timer: dice.range(2, 8)))
            }
            if p == .dino { eggs.append((c, r)) }
        }
        dragonsAt = dragons
        volcanoes = fires
        guard busy else { dinos.removeAll(); return }
        for d in dinos where !eggs.contains(where: { $0.c == d.c && $0.r == d.r }) { // rubbed out: out they all come
            for m in d.belly + [d.mouthful].compactMap({ $0 }) { spit(m, from: d) }
        }
        dinos = eggs.map { e in
            dinos.first { $0.c == e.c && $0.r == e.r }
                ?? Dino(c: e.c, r: e.r, x: Double(e.c) + 0.5, y: Double(e.r + 1), dir: facingDoor(e.c))
        }
    }

    /// The way to the door the men come out of, from column c.
    func facingDoor(_ c: Int) -> Double { page.find(.start).map { $0.c > c } ?? false ? 1 : -1 }

    /// He jumps with a yelp, sooty, hair on end, and will land running the way `dir` says. With no room to jump he
    /// just runs, or in a low tunnel scuttles off on his hands and knees.
    func singe(_ m: inout StickMan, _ dir: Double) {
        m.dir = dir
        m.soot = 1
        if low(m.x, m.y) || !fits(m.x, m.y) {
            m.state = low(m.x, m.y) ? .crawl : .walk
            m.scared = LevelWorld.scaredFor
        } else {
            m.state = .singed
            m.vx = dir * 1.2
            m.vy = -sqrt(2 * LevelWorld.gravity * 1.0)
            m.top = m.y
        }
        say(.yowch)
        burst(.smoke, m.x, m.y - 1.2, 6, speed: 1.2)
    }

    /// Can fire or a hot rock do anything to him just now?
    func singeable(_ m: StickMan) -> Bool {
        !m.hero && m.state != .singed && m.state != .cheer && m.state != .held && m.scared <= 0
    }

    /// The top of his head.
    func head(_ m: StickMan) -> Double { m.y - (1.75 - 0.8 * m.duck) }

    // MARK: Dragons

    /// Where the fire comes out of the dragon in square (c, r): its mouth, low in the square beside it.
    static func mouth(_ c: Int, _ r: Int, _ dir: Double) -> (x: Double, y: Double) {
        (Double(c) + 0.5 + dir * 0.95, Double(r) + 0.24)
    }

    /// Each dragon's fire: in bursts while the men are out, each dragon a little after the one before so they don't
    /// all roar at once; it grows out of the mouth, and stops at anything solid and at the hero's shield.
    func breathe(_ dt: Double) {
        let was = Set(flames.map { key($0.c, $0.r) })
        flames.removeAll()
        for (k, t) in dragonNap { dragonNap[k] = t - dt > 0 ? t - dt : nil }
        guard busy else { dragonNap.removeAll(); return }
        for d in dragonsAt where dragonNap[key(d.c, d.r)] == nil {
            let t = beastTime - LevelWorld.fireFirst - Double((d.c * 7 + d.r * 3) % 10) * 0.12
            guard t >= 0 else { continue }
            let phase = t.truncatingRemainder(dividingBy: LevelWorld.fireEvery)
            guard phase < LevelWorld.fireLasts else { continue }
            let grow = min(1, phase / 0.25, (LevelWorld.fireLasts - phase) / 0.25)
            let m = LevelWorld.mouth(d.c, d.r, d.dir)
            var length = 0.0
            while length + 0.05 <= LevelWorld.fireReach * grow && !solid(m.x + d.dir * (length + 0.05), m.y) { length += 0.05 }
            var f = Flame(c: d.c, r: d.r, x: m.x, y: m.y, dir: d.dir, length: length)
            for i in men.indices where men[i].hero && reaches(f, men[i]) {
                f.length = max(0, (men[i].x - f.x) * f.dir - 0.45)
                men[i].guarding = 0.3
                if men[i].state == .walk { men[i].dir = -f.dir } // shield first
            }
            flames.append(f)
            if !was.contains(key(d.c, d.r)) { say(.fire) }
        }
    }

    private func reaches(_ f: Flame, _ m: StickMan) -> Bool {
        let along = (m.x - f.x) * f.dir
        guard along > -0.25, along < f.length + 0.15 else { return false }
        let half = 0.15 + 0.4 * max(0, along) / LevelWorld.fireReach // the fire spreads as it goes
        return m.y > f.y - half && head(m) < f.y + half
    }

    func burn(_ m: inout StickMan) {
        guard singeable(m), let f = flames.first(where: { reaches($0, m) }) else { return }
        singe(&m, f.dir)
    }

    // MARK: Volcanoes

    func erupt(_ dt: Double) {
        for i in volcanoes.indices {
            var v = volcanoes[i]
            let top = v.crater
            if dice.chance(dt * (v.phase == .rest ? 0.8 : 6)) { burst(.smoke, top.x + dice.range(-0.4, 0.4), top.y, 1, speed: 0.5) }
            guard busy else {
                volcanoes[i].phase = .rest
                continue
            }
            v.timer -= dt
            switch v.phase {
            case .rest:
                if v.timer <= 0 { v.phase = .rumble; v.timer = 1.2; say(.rumble) }
            case .rumble:
                if v.timer <= 0 { v.phase = .erupt; v.timer = 2.8; say(.erupt) }
            case .erupt:
                v.nextRock -= dt
                if v.nextRock <= 0 {
                    v.nextRock = dice.range(0.08, 0.24)
                    let side = dice.chance(0.5) ? 1.0 : -1.0
                    rocks.append(Rock(x: top.x, y: top.y - 0.1, vx: side * dice.range(0.8, 5.5), vy: -dice.range(8, 14),
                                      size: dice.range(0.13, 0.24)))
                }
                for j in men.indices where singeable(men[j]) && abs(men[j].x - top.x) < 1.6 && abs(men[j].y - Double(v.r + 1)) < 0.6 {
                    singe(&men[j], men[j].x < top.x ? -1 : 1) // lava round his feet
                }
                if v.timer <= 0 { v.phase = .rest; v.timer = dice.range(4, 12) }
            }
            volcanoes[i] = v
        }
        for i in rocks.indices.reversed() { if !fly(&rocks[i], dt) { rocks.remove(at: i) } }
    }

    /// Moves a rock on; false when it's gone.
    private func fly(_ k: inout Rock, _ dt: Double) -> Bool {
        if let c = k.cooling {
            k.cooling = c - dt
            return c - dt > 0
        }
        k.vy += 18 * dt
        if solid(k.x + k.vx * dt, k.y) { k.vx *= -0.4 } else { k.x += k.vx * dt }
        if solid(k.x, k.y + k.vy * dt) {
            if k.vy > 0 { k.cooling = Rock.cools; burst(.dust, k.x, k.y, 2, speed: 1) } else { k.vy = 1 }
        } else {
            k.y += k.vy * dt
        }
        if piece(k.x, k.y) == .water {
            burst(.drop, k.x, k.y, 5, speed: 4)
            burst(.smoke, k.x, k.y, 2, speed: 0.4)
            return false
        }
        guard !k.spent else { return true }
        for j in men.indices where abs(men[j].x - k.x) < 0.4 && k.y > head(men[j]) - 0.1 && k.y < men[j].y {
            if men[j].hero {
                men[j].guarding = 0.5 // off his shield
                k.vx = -k.vx
                k.vy = -7
                say(.clang)
                burst(.star, k.x, k.y, 3, speed: 3)
            } else if singeable(men[j]) {
                singe(&men[j], k.vx < 0 ? -1 : 1)
                k.vy = -3
            } else { continue }
            k.spent = true
            return true
        }
        for j in dinos.indices where dinos[j].state != .flop && abs(dinos[j].x - k.x) < 0.9 && k.y > dinos[j].y - 2.7 && k.y < dinos[j].y {
            flop(&dinos[j], 3)
            k.spent = true
            k.vy = -4
            return true
        }
        return true
    }

    // MARK: Dinosaurs

    func roam(_ dt: Double) {
        if !busy {
            for d in dinos { burst(.dust, d.x, d.y - 0.5, 8, speed: 2) } // back to its own square
            dinos.removeAll()
        }
        for i in dinos.indices {
            var d = dinos[i]
            step(&d, dt)
            dinos[i] = d
        }
    }

    private func step(_ d: inout Dino, _ dt: Double) {
        d.full = max(0, d.full - dt)
        d.turnRest = max(0, d.turnRest - dt)
        d.steady = max(0, d.steady - dt)
        d.over = max(0, min(1, d.over + (d.state == .flop ? dt : -dt) / 0.25))
        let open: Double
        switch d.state {
        case .walk: open = d.chasing ? 0.55 : 0
        case .chew: open = d.timer > Dino.chews - 0.2 ? 1 : 0.3 + 0.25 * sin(d.timer * 28) // a big bite, then munching
        case .burp: open = 1
        case .flop: open = 0.4
        }
        d.jaw += (open - d.jaw) * min(1, dt * 18)
        if d.held { d.vy = 0.01; return } // and when it's let go, it drops
        // Its feet: it steps up or down one square without noticing, and falls if there's nothing under it.
        if d.vy == 0, let g = ground(d.x, from: d.y - 1.05, to: d.y + 1.05) {
            d.y += max(-7 * dt, min(7 * dt, g.y - d.y))
            if page[g.c, g.r] == .trap { trip(g.c, g.r) }
        } else {
            d.vy = min(d.vy + LevelWorld.gravity * dt, 30)
            if let g = ground(d.x, from: d.y - 0.05, to: d.y + d.vy * dt) {
                d.y = g.y
                d.vy = 0
                burst(.dust, d.x, d.y, 8, speed: 2)
            } else {
                d.y += d.vy * dt
            }
        }
        switch d.state {
        case .flop:
            d.timer -= dt
            if d.timer <= 0 { d.state = .walk; d.full = 1.5; d.steady = 2 }
        case .chew:
            d.timer -= dt
            guard d.timer <= 0 else { return }
            if let m = d.mouthful {
                if d.belly.isEmpty { d.digest = Dino.digests }
                d.belly.append(m)
                d.mouthful = nil
                say(.gulp)
            }
            if d.belly.count == Dino.holds { d.digest = min(d.digest, 1) } // full up
            d.state = .walk
        case .burp:
            d.timer -= dt
            guard d.timer <= 0 else { return }
            if d.belly.isEmpty {
                d.state = .walk
                d.full = 3
            } else {
                spit(d.belly.removeFirst(), from: d)
                d.timer = 0.25
            }
        case .walk:
            if !d.belly.isEmpty {
                d.digest -= dt
                if d.digest <= 0 {
                    d.state = .burp
                    d.timer = Dino.burps
                    say(.burp)
                    return
                }
            }
            if d.steady <= 0, d.vy == 0, piece(d.x, d.y - 0.3) == .banana { say(.slip); flop(&d, 3); return }
            hunt(&d, dt)
        }
    }

    /// Would it eat him? Not the hero, nobody slimy, and nobody in the middle of something.
    private func tasty(_ m: StickMan) -> Bool {
        !m.hero && m.slime <= 0 && m.state != .cheer && m.state != .singed && m.state != .spat && m.state != .held
    }

    private func hunt(_ d: inout Dino, _ dt: Double) {
        let hungry = d.full <= 0 && d.belly.count < Dino.holds
        // How far ahead of it the nearest man on its level is (behind it: less than nothing).
        var ahead: Double?, behind: Double?
        if hungry {
            for (i, m) in men.enumerated() where tasty(m) && abs(m.y - d.y) < 1.3 && abs(m.x - d.x) < 7 && clear(d.x, m.x, d.y) {
                let along = (m.x - d.x) * d.dir
                if along > 0.1 && along < 1.6 {
                    d.mouthful = men.remove(at: i)
                    d.mouthful!.goal = m.dir
                    d.state = .chew
                    d.timer = Dino.chews
                    say(.chomp)
                    return
                }
                if along > 0 { ahead = min(ahead ?? 99, along) } else { behind = min(behind ?? 99, -along) }
            }
        }
        let chase = ahead != nil
        if chase && !d.chasing { say(.roar) }
        d.chasing = chase
        if !chase, let b = behind, b < 4, d.turnRest <= 0 { d.dir = -d.dir; d.turnRest = 0.8 }
        if canWalk(d, d.dir) {
            let speed = chase ? Dino.runs : Dino.walks
            d.x += d.dir * speed * dt
            d.stride += speed * dt
        } else if d.turnRest <= 0, canWalk(d, -d.dir) {
            d.dir = -d.dir
            d.turnRest = 0.8
        }
    }

    /// Nothing solid between two spots at the height of a man's chest.
    private func clear(_ a: Double, _ b: Double, _ y: Double) -> Bool {
        stride(from: min(a, b), through: max(a, b), by: 0.4).allSatisfy { !wall($0, y, [1.1, 1.5]) }
    }

    /// Room for it one step on, and a floor there no more than a square up or down. It doesn't like water,
    /// but dropped in some, or with some drawn round it, it wades.
    private func canWalk(_ d: Dino, _ dir: Double) -> Bool {
        let x = d.x + dir * 0.9
        guard d.vy == 0, let g = ground(x, from: d.y - 1.05, to: d.y + 1.05) else { return false }
        return !wall(x, g.y, [0.2, 0.9, 1.6, 2.3]) && (piece(x, g.y - 0.3) != .water || piece(d.x, d.y - 0.3) == .water)
    }

    /// Over on its back with stars round its head, and everyone it swallowed is shaken out.
    func flop(_ d: inout Dino, _ seconds: Double) {
        for m in d.belly + [d.mouthful].compactMap({ $0 }) { spit(m, from: d) }
        d.belly.removeAll()
        d.mouthful = nil
        d.state = .flop
        d.timer = seconds
        d.chasing = false
        say(.bonk)
        burst(.star, d.x, d.y - 2, 5, speed: 5)
    }

    /// Out of its mouth he flies, slimy; when he has sat and got his breath back he goes on the way he was going.
    func spit(_ man: StickMan, from d: Dino) {
        var m = man
        let up = fits(d.x, d.y - 0.8) ? 0.8 : 0
        var reach = 0.0
        while reach < 1.2 && fits(d.x + d.dir * (reach + 0.35), d.y - up) { reach += 0.1 }
        m.x = min(Double(page.cols) - 0.26, max(0.26, d.x + d.dir * reach))
        m.y = d.y - up
        if low(d.x, d.y) { // nowhere to fly: he crawls out from under it
            (m.x, m.y) = (d.x, d.y)
            m.state = .crawl
            m.duck = 1
            m.dir = m.goal
        } else if !fits(m.x, m.y) {
            m.state = .walk
            m.dir = m.goal
        } else {
            m.state = .spat
            m.duck = 0
            m.vx = d.dir * dice.range(2, 4.5)
            m.vy = -dice.range(6, 9)
            m.top = m.y
        }
        m.spin = 0
        m.slime = 1
        (m.stuck, m.atX) = (0, -99)
        men.append(m)
        burst(.drop, m.x, m.y - 1, 5, speed: 4)
    }

    // MARK: The hero

    /// He stays out until everyone else is in.
    func onDuty(_ m: StickMan) -> Bool {
        m.hero && (waiting > 0 || men.contains { !$0.hero } || dinos.contains { $0.someoneInside })
    }

    static let swing = 0.5, hits = 0.25

    /// On his feet, he goes for the nearest beast that's awake on his level, and knocks it out when he gets there.
    func heroics(_ m: inout StickMan, _ dt: Double) {
        if m.state == .strike {
            if m.timer <= LevelWorld.hits && m.timer + dt > LevelWorld.hits { strike(m) }
            return
        }
        guard m.state == .walk || m.state == .wait else { return }
        guard onDuty(m) else { // everyone's in: home he goes
            if let h = page.find(.home), abs(Double(h.r + 1) - m.y) < 0.6, level(m, Double(h.c) + 0.5) {
                m.dir = Double(h.c) + 0.5 > m.x ? 1 : -1
                if m.state == .wait { m.state = .walk }
            }
            return
        }
        guard let x = foes(m).min(by: { abs($0 - m.x) < abs($1 - m.x) }) else { return }
        if abs(x - m.x) > 0.1 { m.dir = x > m.x ? 1 : -1 }
        m.stuck = 0
        if abs(x - m.x) < 1.7 { m.state = .strike; m.timer = LevelWorld.swing } else { m.state = .walk }
    }

    /// Where the beasts he can get at are: awake, on his level, within eight squares over unbroken ground.
    private func foes(_ m: StickMan) -> [Double] {
        let near = dinos.filter { $0.state != .flop && abs($0.y - m.y) < 1.1 }.map(\.x)
            + dragonsAt.filter { dragonNap[key($0.c, $0.r)] == nil && abs(Double($0.r + 1) - m.y) < 0.6 }.map { Double($0.c) + 0.5 }
        return near.filter { abs($0 - m.x) < 8 && level(m, $0) }
    }

    private func level(_ m: StickMan, _ x: Double) -> Bool {
        stride(from: min(m.x, x), through: max(m.x, x), by: 0.4).allSatisfy {
            ground($0, from: m.y - 1.05, to: m.y + 1.05) != nil && !wall($0, m.y, [1.1, 1.6])
        }
    }

    /// The sword comes down: on a dinosaur's nose or a dragon's, whichever is in front of him.
    private func strike(_ m: StickMan) {
        func inReach(_ x: Double, _ y: Double) -> Bool { abs(x - m.x) < 2.2 && (x - m.x) * m.dir > -0.2 && abs(y - m.y) < 1.2 }
        for i in dinos.indices where dinos[i].state != .flop && inReach(dinos[i].x, dinos[i].y) {
            say(.clang)
            flop(&dinos[i], 6)
            return
        }
        for d in dragonsAt where dragonNap[key(d.c, d.r)] == nil && inReach(Double(d.c) + 0.5, Double(d.r + 1)) {
            say(.clang)
            say(.bonk)
            dragonNap[key(d.c, d.r)] = 8
            burst(.star, Double(d.c) + 0.5, Double(d.r) - 0.3, 5, speed: 5)
            return
        }
    }
}
