// The stick men and everything that moves on the page. They walk by themselves: hop up steps and over gaps of one
// square, climb ladders, bounce on springs, slide down slides, swim, fall through trap doors and slip on banana
// peels, crawl through tunnels too low to stand in, and spring from wall to wall up narrow shafts. Dragons,
// volcanoes, dinosaurs and the hero's fights with them are in LevelBeasts.swift. Nobody gets hurt: a long fall knocks
// a man flat for a moment, with stars, and he gets up and carries on. A man who gets nowhere for a while sits down
// and waits, quietly, until the page changes or he feels like another try.
// Time runs in fixed steps of 1/120 s, so the Mac check and the iPad see the same thing.
import Foundation

/// What the screen should play a sound for.
enum LevelSound: CaseIterable {
    case out, hop, boing, whee, splash, slip, oof, splat, bonk, trap, home, allHome, fire, yowch
    case rumble, erupt, roar, chomp, gulp, burp, clang
}

struct StickMan {
    enum State {
        case walk, hop, fall, slip, climb, slide, swim, land, sit, splat, cheer, crawl, cling, wallJump, singed
        /// Sitting down because he's stuck; flying out of a dinosaur's mouth; the hero's sword coming down; dangling
        /// from a finger.
        case wait, spat, strike, held
    }

    var id: Int
    /// Which pen he's drawn with.
    let pen: Int
    var x: Double, y: Double          // his feet, in squares
    var vx = 0.0, vy = 0.0
    var dir = 1.0                     // +1 walking right, -1 left
    var state = State.walk
    var timer = 0.0
    /// The highest his feet got since he left the ground: how far he has fallen.
    var top = 0.0
    /// How far he has walked or climbed, for his legs and arms.
    var stride = 0.0
    /// Turns in the air after a banana peel.
    var spin = 0.0
    /// Speed along x on a slide.
    var speed = 0.0
    var wet = false
    /// After letting go of a ladder he doesn't grab one again straight away.
    var ladderRest = 0.0
    /// How far down on hands and knees he is: 0 standing, 1 crawling. It takes a moment either way.
    var duck = 0.0
    /// The way he was going when he started up a shaft, which is the side he climbs out on if he can; or when a
    /// dinosaur swallowed him.
    var goal = 1.0
    /// After falling back down a shaft he doesn't try again straight away.
    var jumpRest = 0.0
    /// How sooty he is after a dragon's fire: 1 just singed, wearing off to 0.
    var soot = 0.0
    /// Seconds left running away from the fire, arms waving.
    var scared = 0.0
    /// How slimy he is after a dinosaur has had him: 1 just spat out, wearing off to 0. Slimy men don't get eaten.
    var slime = 0.0
    /// On a ladder: the floor he'll get off at (a row of squares) and which way. Worked out again if the page changes.
    var exit: (r: Int, dir: Double)?
    /// How much he's holding the ladder: 0 standing, 1 climbing. It takes a moment either way.
    var grip = 0.0
    /// Seconds spent getting nowhere: never more than a couple of squares from (atX, atY).
    var stuck = 0.0
    var atX = -99.0, atY = -99.0
    /// How long he'll sit the next time he's stuck: longer each time.
    var patience = StickMan.firstRest
    static let firstRest = 12.0
    /// The one with the sword and shield, and how long he keeps the shield up.
    var hero = false
    var guarding = 0.0
}

/// A bit of dust, a drop of water or confetti.
struct Puff {
    enum Kind { case dust, drop, confetti, smoke, star }
    var kind: Kind
    var x, y, vx, vy: Double
    var life: Double
    var age = 0.0
    var tint: Int
}

final class LevelWorld {
    static let step = 1.0 / 120
    static let gravity = 40.0
    static let walkSpeed = 2.6
    static let climbSpeed = 2.2
    static let swimSpeed = 1.5
    static let crawlSpeed = 1.3
    /// How far ahead he sees a roof too low to stand under.
    static let lookLow = 0.9
    /// Near the floor where he gets off a ladder, this far below it, he starts to let go and stand up.
    static let letGo = 0.7
    /// A kick off a wall lifts him this high, and he crosses the shaft in this long.
    static let kickRise = 1.25, kickTime = 0.3
    /// The widest shaft he'll spring up, from wall to wall, less his own width; and the deepest.
    static let shaftWidest = 2.1, shaftDeepest = 12.0
    /// A dragon breathes fire this often, for this long, this far; the first breath comes a moment after Go.
    static let fireEvery = 4.0, fireLasts = 1.4, fireReach = 3.5, fireFirst = 1.6
    /// After this long getting nowhere a man sits down to wait.
    static let stuckAfter = 10.0
    /// How fast a scared man runs, and for how long.
    static let scaredSpeed = 1.8, scaredFor = 1.5
    static let height = 1.8
    /// How many men one press of Go sends, and how often.
    static let crowd = 10
    static let every = 1.1
    static let pens = 6

    var page: LevelPage { didSet { if page != oldValue { pageChanged() } } }
    var men: [StickMan] = []
    private(set) var puffs: [Puff] = []
    /// Sounds since the screen last took them.
    var sounds: [LevelSound] = []
    /// How much of each sound there's been lately, and when that was worked out.
    private var heard: [LevelSound: (much: Double, at: Double)] = [:]
    private(set) var time = 0.0
    private(set) var waiting = 0
    var sent = 0
    private(set) var homeCount = 0
    /// Trap doors: seconds until one opens, and seconds it stays open. Springs: seconds of squash, for drawing.
    private(set) var trapOpening: [Int: Double] = [:]
    private(set) var trapOpen: [Int: Double] = [:]
    private(set) var springSquash: [Int: Double] = [:]
    /// The beasts (LevelBeasts.swift): where they are on the page, and what they're up to while the men are out.
    var dragonsAt: [(c: Int, r: Int, dir: Double)] = []
    var dragonNap: [Int: Double] = [:]
    var flames: [Flame] = []
    var volcanoes: [Volcano] = []
    var rocks: [Rock] = []
    var dinos: [Dino] = []
    /// The square the hero set out from.
    var heroFrom: (c: Int, r: Int)?
    /// Time since the men came out. The beasts doze while nobody's about (and make no noise while he draws).
    private(set) var beastTime = 0.0
    private var sendIn = 0.0
    private var nextID = 0
    private var left = 0.0
    var dice: Dice

    /// The same seed makes the same things happen; the iPad picks a new one each time, so no one knows when a
    /// volcano will go off.
    init(page: LevelPage, seed: UInt64 = 0x57c4) {
        self.page = page
        dice = Dice(seed)
        findBeasts()
    }

    var busy: Bool { !men.isEmpty || waiting > 0 || dinos.contains { $0.someoneInside } }

    /// Go: ten men come out of the door, one after another, and the hero and the dinosaurs set out from their squares.
    func go() {
        let first = !busy
        waiting += LevelWorld.crowd
        guard first else { return }
        sent = 0; homeCount = 0
        heroSetsOut()
        volcanoes.removeAll() // each picks a new moment to go off
        findBeasts()
    }

    /// Stop: everyone goes away.
    func stop() {
        men.removeAll()
        dinos.removeAll()
        rocks.removeAll()
        waiting = 0
        trapOpening.removeAll()
        trapOpen.removeAll()
    }

    /// Something was drawn or rubbed out: whoever was waiting has another go, and the beasts match the page again.
    private func pageChanged() {
        for i in men.indices {
            men[i].stuck = 0
            men[i].patience = StickMan.firstRest
            men[i].exit = nil
            if men[i].state == .wait { men[i].state = .walk }
        }
        findBeasts()
        let h = page.find(.hero)
        if busy, h?.c != heroFrom?.c || h?.r != heroFrom?.r { // the hero was moved, rubbed out or put down
            men.removeAll { $0.hero }
            if heroFrom != nil { sent -= 1 }
            heroSetsOut()
        }
    }

    /// Asks for a sound. Three of one kind can come close together, never two at once; after that only three every two
    /// seconds, however many men are at it, so a level where they get stuck never turns into a racket.
    func say(_ s: LevelSound) {
        let was = heard[s] ?? (0, -1)
        let much = max(0, was.much - (time - was.at) * 1.5)
        guard much < 3, time - was.at > 0.07 else { return }
        heard[s] = (much + 1, time)
        sounds.append(s)
    }

    /// Moves time on by exactly this much. (The screen keeps a slow frame from asking for a big jump.)
    func advance(_ seconds: Double) {
        left += seconds
        while left >= LevelWorld.step {
            tick()
            left -= LevelWorld.step
        }
    }

    // MARK: The page, as the men feel it

    func piece(_ x: Double, _ y: Double) -> Piece { page[Int(floor(x)), Int(floor(y))] }

    /// Inside something solid at this point? The paper's sides and bottom edge are solid; the sky above it isn't.
    func solid(_ x: Double, _ y: Double) -> Bool {
        if x < 0 || x >= Double(page.cols) || y >= Double(page.rows) { return true }
        if y < 0 { return false }
        let c = Int(floor(x)), r = Int(floor(y))
        let fx = x - Double(c), fy = y - Double(r)
        switch page[c, r] {
        case .block: return true
        case .spring: return fy > 0.5
        case .slideRight, .wetRight: return fy > fx
        case .slideLeft, .wetLeft: return fy > 1 - fx
        default: return false
        }
    }

    /// The top of what can be stood on in square (c, r) at x. Trap doors and the top of a ladder are floors from
    /// above only.
    func surface(_ c: Int, _ r: Int, _ x: Double) -> Double? {
        if r >= page.rows { return Double(page.rows) }
        guard page.inside(c, r) else { return nil }
        let fx = min(1, max(0, x - Double(c)))
        switch page[c, r] {
        case .block: return Double(r)
        case .spring: return Double(r) + 0.5
        case .trap: return trapOpen[r * page.cols + c] == nil ? Double(r) : nil
        case .ladder: return page[c, r - 1] != .ladder || isFloor(c - 1, r) || isFloor(c + 1, r) ? Double(r) : nil
        case .slideRight, .wetRight: return Double(r) + fx
        case .slideLeft, .wetLeft: return Double(r) + 1 - fx
        default: return nil
        }
    }

    /// A block with nothing solid on top of it. (A ladder going up past a floor doesn't leave a hole in it.)
    private func isFloor(_ c: Int, _ r: Int) -> Bool { page[c, r] == .block && page.inside(c, r) && page[c, r - 1] != .block }

    /// The highest place to stand under x with its top between `from` and `to`, and its square.
    func ground(_ x: Double, from: Double, to: Double) -> (y: Double, c: Int, r: Int)? {
        guard x >= 0, x < Double(page.cols) else { return nil }
        let c = Int(floor(x))
        var r = Int(floor(from))
        while Double(r) <= to {
            if let s = surface(c, r, x), s >= from - 1e-9, s <= to { return (s, c, r) }
            r += 1
        }
        return nil
    }

    func wall(_ x: Double, _ y: Double, _ heights: [Double]) -> Bool { heights.contains { solid(x, y - $0) } }

    /// Room for a man standing here, with nothing solid anywhere in him, not even a slide's thin end.
    func fits(_ x: Double, _ y: Double) -> Bool {
        let feet = y - 0.06, head = y - 1.65, c = Int(floor(x)), fx = x - floor(x)
        guard x >= 0, c < page.cols, feet < Double(page.rows) else { return false }
        for r in Int(floor(head))...Int(floor(feet)) {
            let top: Double // what's solid in a square goes from here down to the square's bottom
            switch page[c, r] {
            case .block: top = 0
            case .spring: top = 0.5
            case .slideRight, .wetRight: top = fx
            case .slideLeft, .wetLeft: top = 1 - fx
            default: continue
            }
            if Double(r) + top < feet && Double(r + 1) > head { return false }
        }
        return true
    }

    // MARK: Time

    private func tick() {
        let dt = LevelWorld.step
        time += dt
        if waiting > 0 {
            sendIn -= dt
            if sendIn <= 0 { send(); waiting -= 1; sendIn = LevelWorld.every }
        } else {
            sendIn = 0
        }
        for (k, t) in trapOpening {
            if t - dt <= 0 { trapOpening[k] = nil; trapOpen[k] = 1.6; say(.trap) } else { trapOpening[k] = t - dt }
        }
        for (k, t) in trapOpen { trapOpen[k] = t - dt > 0 ? t - dt : nil }
        for (k, t) in springSquash { springSquash[k] = t - dt > 0 ? t - dt : nil }
        beastTime = busy ? beastTime + dt : 0
        breathe(dt)
        erupt(dt)
        roam(dt)

        var gone: [Int] = []
        for i in men.indices {
            var m = men[i] // a copy: what he does can look at the others, and shake more of them out of a dinosaur
            move(&m, dt)
            burn(&m)
            if m.hero { heroics(&m, dt) }
            men[i] = m
            if men[i].soot > 0.45 && dice.chance(dt * 7) { burst(.smoke, men[i].x, men[i].y - 1.75, 1, speed: 0.3) }
            if men[i].state == .cheer && men[i].timer <= 0 { gone.append(i) }
        }
        for i in gone.reversed() {
            let m = men.remove(at: i)
            homeCount += 1
            say(.home)
            burst(.confetti, m.x, m.y - 1.4, 6, speed: 4)
        }
        if !gone.isEmpty && !busy && homeCount == sent {
            say(.allHome)
            if let h = page.find(.home) { burst(.confetti, Double(h.c) + 0.5, Double(h.r) - 1, 40, speed: 9) }
        }
        for i in puffs.indices.reversed() {
            puffs[i].age += dt
            if puffs[i].age >= puffs[i].life { puffs.remove(at: i); continue }
            puffs[i].x += puffs[i].vx * dt
            puffs[i].y += puffs[i].vy * dt
            switch puffs[i].kind {
            case .dust: puffs[i].vx *= 0.94; puffs[i].vy *= 0.94
            case .drop: puffs[i].vy += LevelWorld.gravity * 0.6 * dt
            case .confetti: puffs[i].vy += 6 * dt; puffs[i].vx *= 0.98
            case .smoke: puffs[i].vx *= 0.95; puffs[i].vy = -0.8
            case .star: puffs[i].vy += 14 * dt
            }
        }
    }

    private func send() {
        let at = page.find(.start)
        comeOut(Double(at?.c ?? 2) + 0.5, Double((at?.r ?? -2) + 1))
    }

    /// The hero, if the page has one, sets out from his square.
    private func heroSetsOut() {
        heroFrom = page.find(.hero)
        if let h = heroFrom { comeOut(Double(h.c) + 0.5, Double(h.r + 1), hero: true) }
    }

    private func comeOut(_ x: Double, _ y: Double, hero: Bool = false) {
        var m = StickMan(id: nextID, pen: nextID % LevelWorld.pens, x: x, y: y)
        m.top = y
        m.hero = hero
        if ground(x, from: y - 0.05, to: y + 0.05) == nil { m.state = .fall }
        if !hero { nextID += 1 } else { m.id = -1 }
        sent += 1
        men.append(m)
        say(.out)
    }

    func burst(_ kind: Puff.Kind, _ x: Double, _ y: Double, _ n: Int, speed: Double) {
        for _ in 0..<n {
            let a = dice.range(0, 2 * .pi), v = dice.range(0.3, 1) * speed
            let up = kind == .dust ? 0.4 : 1.0
            let life = kind == .confetti ? dice.range(0.8, 1.6) : kind == .smoke ? dice.range(0.8, 1.3) : dice.range(0.3, 0.6)
            puffs.append(Puff(kind: kind, x: x, y: y, vx: cos(a) * v, vy: -abs(sin(a)) * v * up, life: life, tint: dice.int(6)))
        }
        if puffs.count > 400 { puffs.removeFirst(puffs.count - 400) }
    }

    func key(_ c: Int, _ r: Int) -> Int { r * page.cols + c }

    /// Someone is standing on a trap door: in a moment it drops open, every square of it at once.
    func trip(_ c: Int, _ r: Int) {
        guard trapOpening[key(c, r)] == nil && trapOpen[key(c, r)] == nil else { return }
        var a = c, b = c
        while page[a - 1, r] == .trap { a -= 1 }
        while page[b + 1, r] == .trap { b += 1 }
        for x in a...b { trapOpening[key(x, r)] = 0.12 }
    }

    // MARK: The hand

    /// Whoever is out and about at this spot, man or dinosaur, is picked up; false if there's nobody.
    func pickUp(_ x: Double, _ y: Double) -> Bool {
        let near = men.indices.filter { men[$0].state != .cheer && abs(men[$0].x - x) < 0.7 && y > head(men[$0]) - 0.3 && y < men[$0].y + 0.3 }
        if let i = near.min(by: { abs(men[$0].x - x) < abs(men[$1].x - x) }) {
            men[i].state = .held
            (men[i].vx, men[i].vy, men[i].duck, men[i].exit) = (0, 0, 0, nil)
        } else if let i = dinos.firstIndex(where: { abs($0.x - x) < 1.4 && y > $0.y - 3 && y < $0.y + 0.3 }) {
            dinos[i].held = true
        } else {
            return false
        }
        say(.whee)
        return true
    }

    /// The finger is here now, and so is whoever it's holding, by the middle. He looks the way he's carried, and that's
    /// the way he'll set off when he's put down.
    func carry(_ x: Double, _ y: Double) {
        let x = min(Double(page.cols) - 0.26, max(0.26, x)), y = min(Double(page.rows), max(0, y))
        for i in men.indices where men[i].state == .held {
            if abs(x - men[i].x) > 0.03 { men[i].dir = x > men[i].x ? 1 : -1 }
            (men[i].x, men[i].y) = (x, min(Double(page.rows), y + 0.9))
        }
        for i in dinos.indices where dinos[i].held {
            if abs(x - dinos[i].x) > 0.03 { dinos[i].dir = x > dinos[i].x ? 1 : -1 }
            (dinos[i].x, dinos[i].y) = (x, min(Double(page.rows), y + 1.4))
        }
    }

    /// Let go: down he drops, and starts afresh.
    func letGo() {
        for i in men.indices where men[i].state == .held {
            men[i].state = .fall
            men[i].top = men[i].y
            (men[i].stuck, men[i].atX, men[i].patience) = (0, -99, StickMan.firstRest)
        }
        for i in dinos.indices where dinos[i].held { dinos[i].held = false }
    }

    // MARK: One man, one step

    private func move(_ m: inout StickMan, _ dt: Double) {
        if m.ladderRest > 0 { m.ladderRest -= dt }
        if m.jumpRest > 0 { m.jumpRest -= dt }
        if m.scared > 0 { m.scared -= dt }
        if m.guarding > 0 { m.guarding -= dt }
        if m.soot > 0 { m.soot = max(0, m.soot - dt / 5) }
        if m.slime > 0 { m.slime = max(0, m.slime - dt / 12) }
        let down = m.state == .crawl || m.state == .wait && low(m.x, m.y)
        m.duck = down ? min(1, m.duck + dt / 0.2) : max(0, m.duck - dt / 0.2)
        if m.state != .climb { m.grip = 0 }
        guard m.state != .held else { return } // the finger moves him
        let was = m.dir
        unstick(&m)
        switch m.state {
        case .walk: walk(&m, dt)
        case .hop, .fall, .slip, .wallJump, .singed, .spat: fly(&m, dt)
        case .crawl: crawl(&m, dt)
        case .cling: cling(&m, dt)
        case .climb: climb(&m, dt)
        case .slide: slide(&m, dt)
        case .swim: swim(&m, dt)
        case .land, .sit, .splat:
            m.timer -= dt
            if ground(m.x, from: m.y - 0.05, to: m.y + 0.05) == nil { fall(&m) } else if m.timer <= 0 { m.state = .walk }
        case .held: break
        case .strike:
            m.timer -= dt
            if m.timer <= 0 { m.state = .walk }
        case .wait:
            m.timer -= dt
            if ground(m.x, from: m.y - 0.05, to: m.y + 0.05) == nil { fall(&m) } else if m.timer <= 0 {
                m.state = .walk // another try, a shorter one
                m.stuck = LevelWorld.stuckAfter / 2
            }
        case .cheer:
            m.timer -= dt
            m.x += (Double(Int(floor(m.x))) + 0.5 - m.x) * min(1, dt * 8)
        }
        m.x = min(Double(page.cols) - 0.26, max(0.26, m.x))
        tryingFor(&m, dt, turned: m.dir != was)
    }

    /// Is he getting anywhere? Going up and down on a spring doesn't count, and turning round and round counts double.
    /// After a while he sits down where he is and waits.
    private func tryingFor(_ m: inout StickMan, _ dt: Double, turned: Bool) {
        switch m.state {
        case .wait, .cheer, .held: return
        case .hop, .fall, .slip, .wallJump, .singed, .spat: break
        default:
            if abs(m.x - m.atX) > 2.5 || abs(m.y - m.atY) > 2.5 {
                (m.atX, m.atY) = (m.x, m.y)
                m.stuck = 0
            }
        }
        m.stuck += dt + (turned ? 0.5 : 0)
        guard m.stuck > LevelWorld.stuckAfter + Double(abs(m.id) % 5) * 0.7 else { return } // not all at once
        switch m.state {
        case .walk, .crawl, .land, .sit: rest(&m)
        case .slide where m.speed < 2: rest(&m)
        default: break // in the air, in the water or on a ladder: not just now
        }
    }

    private func rest(_ m: inout StickMan) {
        m.state = .wait
        m.timer = m.patience
        m.patience = min(60, m.patience * 2)
        m.vx = 0; m.vy = 0
    }

    /// A block drawn on top of a man pushes him up out of it.
    private func unstick(_ m: inout StickMan) {
        guard solid(m.x, m.y - 0.9) else { return }
        var y = floor(m.y - 0.9)
        while y > -2 && solid(m.x, y - 0.05) { y -= 1 }
        m.y = y
        fall(&m)
    }

    func fall(_ m: inout StickMan) {
        m.state = .fall
        m.vx = m.dir * LevelWorld.walkSpeed * 0.7
        m.vy = 0
        m.top = m.y
    }

    func hop(_ m: inout StickMan, rise: Double, forward: Double) {
        m.state = .hop
        m.vy = -sqrt(2 * LevelWorld.gravity * rise)
        m.vx = m.dir * forward
        m.top = m.y
        say(.hop)
    }

    /// Off a spring and up; but with a roof close over his head he just walks over it.
    private func bounce(_ m: inout StickMan, _ c: Int, _ r: Int) {
        if wall(m.x, m.y - 0.7, [0.9, 1.4, 1.85]) {
            if m.state != .walk { m.state = .walk; m.vx = 0; m.vy = 0 }
            return
        }
        if m.stuck > LevelWorld.stuckAfter { rest(&m); return }
        m.state = .fall
        m.vy = -sqrt(2 * LevelWorld.gravity * 7.5)
        m.vx = m.dir * 3.2
        m.top = m.y
        springSquash[key(c, r)] = 0.25
        say(.boing)
    }

    private func startSlide(_ m: inout StickMan, _ p: Piece, speed: Double) {
        m.state = .slide
        m.dir = p.downhill
        m.speed = speed
        m.wet = p.isWet
        say(.whee)
    }

    private func cheer(_ m: inout StickMan) {
        m.state = .cheer
        m.timer = 0.9
        m.vx = 0; m.vy = 0
    }

    private func walk(_ m: inout StickMan, _ dt: Double) {
        let speed = LevelWorld.walkSpeed * (m.scared > 0 ? LevelWorld.scaredSpeed : 1)
        if m.ladderRest <= 0, let way = wayUp(m) {
            m.state = .climb
            m.exit = way
            return
        }
        if piece(m.x, m.y - 0.5) == .home, !onDuty(m) { cheer(&m); return }
        if piece(m.x, m.y - 0.3) == .water { m.state = .swim; return }
        if piece(m.x, m.y - 0.3) == .banana, abs(m.x - floor(m.x) - 0.5) < 0.25 {
            m.state = .slip
            m.vy = -sqrt(2 * LevelWorld.gravity * 1.6)
            m.vx = m.dir * 2.2
            m.top = m.y
            m.spin = 0
            say(.slip)
            return
        }

        // Too low to stand, here or just ahead: down on hands and knees, before his head gets there.
        if low(m.x, m.y) || low(m.x + m.dir * LevelWorld.lookLow, m.y) { m.state = .crawl; return }

        let ahead = m.x + m.dir * 0.3, nx = m.x + m.dir * speed * dt
        if wall(ahead, m.y, [0.65, 1.1, 1.6]) || solid(nx, m.y - 0.9) { // (the second: a slide's high end)
            // A step one square high with room above it: hop up. A tall wall with another close behind him and a way
            // out at the top: up the shaft, from wall to wall. Anything else: turn round.
            if !wall(ahead, m.y, [1.1, 1.6, 2.4, 2.85]) && !solid(m.x, m.y - 2.85) {
                hop(&m, rise: 1.6, forward: 3.0)
            } else if m.hero && !wall(ahead, m.y, [2.1, 2.6, 3.4, 3.85]) && !wall(m.x, m.y, [2.85, 3.85]) {
                hop(&m, rise: 2.6, forward: 3.0) // the hero clears a wall two squares high
            } else if m.jumpRest <= 0, shaft(m) {
                m.goal = m.dir
                m.state = .cling
                m.timer = 0.2 // crouches, a foot on the wall
            } else {
                m.dir = -m.dir
            }
            return
        }

        if let g = ground(nx, from: m.y - 0.6, to: m.y + 0.35) {
            m.x = nx
            m.y = g.y
            m.stride += speed * dt
            let p = page[g.c, g.r]
            switch p {
            case .spring:
                bounce(&m, g.c, g.r)
            case .trap:
                trip(g.c, g.r)
            case _ where p.isSlide && p.downhill == m.dir:
                startSlide(&m, p, speed: speed)
            case _ where p.isWet:
                // Nobody can walk up a waterslide: he slips and goes back down on his bottom.
                m.dir = -m.dir
                startSlide(&m, p, speed: 1)
                say(.slip)
            default: break
            }
        } else if ground(m.x + m.dir * 1.5, from: m.y - 0.6, to: m.y + 0.4) != nil,
                  !wall(m.x + m.dir * 0.9, m.y, [0.65, 1.1, 1.6]) {
            hop(&m, rise: 0.8, forward: 4.2) // a gap of one square: over it
        } else if m.hero, let far = [2.5, 3.5].first(where: { ground(m.x + m.dir * $0, from: m.y - 0.6, to: m.y + 0.4) != nil }),
                  !wall(m.x + m.dir * 0.9, m.y - 1.2, [0.65, 1.1, 1.6]) {
            hop(&m, rise: 1.2, forward: far / 0.49) // and a wider one, for the hero
        } else {
            m.x = nx
            fall(&m)
        }
    }

    private func fly(_ m: inout StickMan, _ dt: Double) {
        m.vy = min(m.vy + LevelWorld.gravity * dt, 30)
        if m.state == .slip { m.spin += m.dir * dt * 2.4 }
        if m.state == .spat { m.spin += dt * 1.8 }
        if m.vx != 0 {
            let nx = m.x + m.vx * dt
            let side = m.vx > 0 ? 1.0 : -1.0
            if m.state == .wallJump, wall(nx + side * 0.25, m.y, [0.05, 0.9, 1.6]) {
                // Across the shaft: he catches the other wall, feet first, and gets ready to kick off it.
                m.dir = side
                if gap(m, -side) != nil || (side == m.goal && (top(m, side) ?? 99) <= 1.5) {
                    m.state = .cling; m.timer = 0.1
                    m.vx = 0; m.vy = 0
                    return
                }
                m.vx = 0; m.state = .fall
            } else if wall(nx + side * 0.25, m.y, [0.2, 0.9, 1.6]) || !fits(nx, m.y) {
                // Hopping up a step, he keeps pushing forward until his feet clear its top.
                if m.state == .hop { } else if abs(m.vx) > 5 { say(.bonk); m.vx = -m.vx * 0.3 } else { m.vx = 0 }
            } else {
                m.x = nx
            }
        }
        let ny = m.y + m.vy * dt
        if m.vy < 0 {
            if wall(m.x, ny, [0.9, 1.4, 1.85]) || !fits(m.x, ny) { // a roof, or a slide's slope leaning over him
                if m.vy < -6 { say(.bonk) }
                m.vy = 0
            } else {
                m.y = ny
                m.top = min(m.top, m.y)
            }
        } else if let g = ground(m.x, from: m.y - 0.07, to: ny) {
            land(&m, g)
            return
        } else {
            m.y = ny
        }
        if m.vy >= 0, piece(m.x, m.y - 0.4) == .water {
            m.state = .swim
            m.vy = 0
            say(.splash)
            burst(.drop, m.x, m.y - 0.6, 12, speed: 6)
        }
    }

    private func land(_ m: inout StickMan, _ g: (y: Double, c: Int, r: Int)) {
        let fell = g.y - m.top
        if m.state == .wallJump { m.jumpRest = 1.5 }
        if m.state == .singed { m.scared = LevelWorld.scaredFor } // lands running
        m.y = g.y
        if abs(m.vx) > 0.5 { m.dir = m.vx > 0 ? 1 : -1 }
        let p = page[g.c, g.r]
        if p == .spring { bounce(&m, g.c, g.r); return }
        if p == .trap {
            trip(g.c, g.r)
        }
        if m.state == .slip || m.state == .spat {
            if m.state == .spat { m.dir = m.goal } // when his head clears he goes on the way he was going
            m.state = .sit; m.timer = 1.1
            say(.oof)
            burst(.dust, m.x, m.y, 5, speed: 2)
        } else if fell > 6 && !m.hero { // the hero lands on his feet
            m.state = .splat; m.timer = 1.5
            say(.splat)
            burst(.dust, m.x, m.y, 10, speed: 3)
        } else if p.isSlide && (p.downhill == m.dir || abs(m.vx) < 0.5) {
            startSlide(&m, p, speed: max(LevelWorld.walkSpeed, abs(m.vx)))
        } else if fell > 2.5 {
            m.state = .land; m.timer = 0.22
            say(.oof)
            burst(.dust, m.x, m.y, 4, speed: 1.5)
        } else {
            m.state = .walk
        }
        m.vx = 0; m.vy = 0
    }

    /// Where he'd get off the ladder he's at, if it's worth climbing: a floor beside it somewhere above him, any one
    /// of them if there are several, stepping off the side the floor is on (the way he's going, if it's on both).
    /// With no floor at all he goes up to its top from its foot, and finds out.
    private func wayUp(_ m: StickMan) -> (r: Int, dir: Double)? {
        let c = Int(floor(m.x))
        var r = Int(floor(m.y - 0.5))
        if page[c, r] != .ladder { r = Int(floor(m.y - 1.3)) }
        guard page[c, r] == .ladder else { return nil }
        var ways: [(r: Int, dir: Double)] = [], top = r
        while page[c, r] == .ladder {
            top = r
            if Double(r) < m.y - 0.9, !solid(Double(c) + 0.5, Double(r) - 0.9), !solid(Double(c) + 0.5, Double(r) - 1.9),
               let side = [m.dir, -m.dir].first(where: { canStepOff(c, r, $0) }) { ways.append((r, side)) }
            r -= 1
        }
        if !ways.isEmpty { return dice.pick(ways) }
        return piece(m.x, m.y + 0.5) == .ladder ? nil : (top, m.dir)
    }

    /// Somewhere to go beside the ladder in column c, level with the top of row r: a floor, a slide, water, or, at the
    /// ladder's top, a step up one square high.
    private func canStepOff(_ c: Int, _ r: Int, _ dir: Double) -> Bool {
        let x = Double(c) + 0.5 + dir * 0.8, y = Double(r)
        if page[c + Int(dir), r] == .water { return true }
        if let g = ground(x, from: y - 0.6, to: y + 0.35) { return !wall(x, g.y, [0.2, 0.45, 0.8]) }
        return page[c, r - 1] != .ladder && isFloor(c + Int(dir), r - 1) && !wall(x, y, [1.1, 1.6, 2.4, 2.85])
            && !solid(Double(c) + 0.5, y - 2.85)
    }

    private func climb(_ m: inout StickMan, _ dt: Double) {
        let c = Int(floor(m.x))
        m.x += max(-3 * dt, min(3 * dt, Double(c) + 0.5 - m.x))
        if solid(m.x, m.y - 1.9) {
            // A bump on the head: he lets go, drops off and goes on past the ladder.
            say(.bonk)
            m.ladderRest = 1.2
            fall(&m)
            return
        }
        if m.exit == nil { m.exit = wayUp(m) ?? (Int(floor(m.y - 1e-6)), m.dir) } // the page changed
        m.y -= LevelWorld.climbSpeed * dt
        m.stride += LevelWorld.climbSpeed * dt
        let fr = Int(floor(m.y - 1e-6)), off = m.exit!
        let atTop = page[c, fr] != .ladder && page[c, fr + 1] == .ladder
        if atTop || m.y <= Double(off.r) {
            m.y = atTop ? Double(fr + 1) : Double(off.r) // off he goes
            m.dir = off.dir
            m.state = .walk
            m.ladderRest = 0.4
            m.grip = 0
        } else if page[c, fr] != .ladder && piece(m.x, m.y - 1.3) != .ladder {
            m.ladderRest = 0.6 // the ladder was rubbed out under him
            fall(&m)
        } else {
            m.grip = min(1, m.grip + dt / 0.2, (m.y - Double(off.r)) / LevelWorld.letGo)
        }
    }

    private func slide(_ m: inout StickMan, _ dt: Double) {
        let pull = m.wet ? 16.0 : 11.0, fastest = m.wet ? 13.0 : 9.0
        let nx = m.x + m.dir * m.speed * dt
        if wall(nx + m.dir * 0.25, m.y, [0.6, 1.2]) {
            say(.bonk)
            m.state = .sit; m.timer = 0.9
            m.dir = -m.dir
            burst(.dust, m.x, m.y, 4, speed: 1.5)
            return
        }
        if let g = ground(nx, from: m.y - 0.6, to: m.y + 0.6) {
            m.x = nx
            m.y = g.y
            let p = page[g.c, g.r]
            if p.isSlide && p.downhill == m.dir {
                m.speed = min(fastest, m.speed + pull * dt)
                m.wet = p.isWet
            } else if p.isSlide {
                m.speed -= 25 * dt // up the other side, slowing
                if m.speed <= 0 {
                    if p.isWet { m.dir = -m.dir; m.speed = 0.5 } else { m.state = .walk }
                }
            } else if p == .spring {
                bounce(&m, g.c, g.r)
            } else {
                if p == .trap {
                    trip(g.c, g.r)
                }
                m.speed -= (m.wet ? 5 : 9) * dt
                if m.speed <= LevelWorld.walkSpeed { m.state = .walk }
            }
            if piece(m.x, m.y - 0.5) == .home, !onDuty(m) { cheer(&m) }
        } else {
            m.x = nx // off the end of the slide, flying
            m.state = .fall
            m.vx = m.dir * m.speed
            m.vy = m.speed * 0.35
            m.top = m.y
        }
        if m.state == .slide, piece(m.x, m.y - 0.3) == .water {
            m.state = .swim
            say(.splash)
            burst(.drop, m.x, m.y - 0.5, 14, speed: 7)
        }
    }

    private func swim(_ m: inout StickMan, _ dt: Double) {
        let c = Int(floor(m.x))
        var r = Int(floor(m.y - 0.4))
        guard page[c, r] == .water else {
            m.state = .fall; m.vx = m.dir * 1.5; m.vy = 0; m.top = m.y
            return
        }
        while page[c, r - 1] == .water { r -= 1 }
        let top = Double(r)
        var target = top + 1.25 + 0.07 * sin(time * 5 + Double(m.id))
        if let g = ground(m.x, from: m.y - 0.6, to: target) { target = min(target, g.y) } // shallow: he wades
        m.y += (target - m.y) * min(1, dt * 6)
        m.stride += LevelWorld.swimSpeed * dt

        let ahead = m.x + m.dir * 0.3
        if wall(ahead, m.y, [0.3, 0.9, 1.5]) {
            if let bank = ground(ahead, from: top - 1.6, to: m.y), bank.y >= top - 1.2,
               !wall(ahead, bank.y, [0.3, 1.0, 1.85]) {
                hop(&m, rise: m.y - bank.y + 0.5, forward: 2.5) // climbs out
            } else {
                m.dir = -m.dir
            }
            return
        }
        // Stuck in a pool with no way out, he treads water.
        if m.stuck < LevelWorld.stuckAfter { m.x += m.dir * LevelWorld.swimSpeed * dt }
    }

    // MARK: Low tunnels and narrow shafts

    /// Too low to stand at x, but room to crawl: something solid at head height, nothing at hands-and-knees height.
    func low(_ x: Double, _ y: Double) -> Bool {
        wall(x, y, [1.1, 1.6]) && !wall(x, y, [0.2, 0.45, 0.8])
    }

    private func crawl(_ m: inout StickMan, _ dt: Double) {
        if piece(m.x, m.y - 0.5) == .home, !onDuty(m) { cheer(&m); return }
        if piece(m.x, m.y - 0.3) == .water { m.state = .swim; return }
        // Out of the tunnel, his whole body clear of it and no roof just ahead: up he gets.
        let tall: [Double] = [1.1, 1.6, 1.85]
        if [-0.3, 0, 0.3, LevelWorld.lookLow / 2, LevelWorld.lookLow].allSatisfy({ !wall(m.x + m.dir * $0, m.y, tall) }) {
            m.state = .walk
            return
        }
        if wall(m.x + m.dir * 0.35, m.y, [0.45, 0.8]) { m.dir = -m.dir; return }
        let nx = m.x + m.dir * LevelWorld.crawlSpeed * m.duck * dt // he gets going as he gets down
        if let g = ground(nx, from: m.y - 0.45, to: m.y + 0.35) {
            // Up a slope under a roof, the room runs out: back the other way.
            if wall(nx, g.y, [0.45, 0.8, 0.95]) { m.dir = -m.dir; return }
            // Springs, slides and banana peels need a man on his feet; on his knees he goes over them.
            m.x = nx
            m.y = g.y
            m.stride += LevelWorld.crawlSpeed * m.duck * dt
            if page[g.c, g.r] == .trap { trip(g.c, g.r) }
        } else {
            m.x = nx
            fall(&m)
        }
    }

    /// How far he could fly sideways towards `side` before a wall stops him, if one does within a shaft's width.
    private func gap(_ m: StickMan, _ side: Double) -> Double? {
        var d = 0.0
        while d <= LevelWorld.shaftWidest {
            if wall(m.x + side * (d + 0.25), m.y, [0.05, 0.9, 1.6]) { return d }
            d += 0.05
        }
        return nil
    }

    /// How far above his feet the top of the wall on `side` is, if it ends before the top of a shaft.
    private func top(_ m: StickMan, _ side: Double) -> Double? {
        let x = m.x + side * 0.35
        var k = 0.0
        while k <= LevelWorld.shaftDeepest {
            if solid(m.x, m.y - k - 1.85) { return nil } // a lid over him first
            if !solid(x, m.y - k - 0.02) { return k }
            k += 0.05
        }
        return nil
    }

    /// At the bottom of a shaft: a tall wall ahead, another close behind, and a way out at the top of one of them.
    private func shaft(_ m: StickMan) -> Bool {
        guard let d = gap(m, -m.dir) else { return false }
        if top(m, m.dir) != nil { return true }
        var behind = m
        behind.x -= m.dir * d // against the wall behind him
        return top(behind, -m.dir) != nil
    }

    /// Against a wall of the shaft, feet first: then up over its top if that's in reach and the way he's going,
    /// or off it, across to the other wall.
    private func cling(_ m: inout StickMan, _ dt: Double) {
        m.vx = 0; m.vy = 0
        m.timer -= dt
        guard m.timer <= 0 else { return }
        guard wall(m.x + m.dir * 0.35, m.y, [0.05, 0.9, 1.6]) else { fall(&m); return } // the wall was rubbed out
        if m.dir == m.goal, let t = top(m, m.dir), t <= 1.5 {
            hop(&m, rise: t + 0.45, forward: 2.6) // over the top
            return
        }
        let side = -m.dir
        let across = gap(m, side) ?? LevelWorld.shaftWidest
        var rise = LevelWorld.kickRise
        if side != m.goal, let t = top(m, side), t - 0.25 >= 0.4 {
            rise = min(rise, t - 0.25) // not over the wall behind him, unless that's the only way out
        }
        m.state = .wallJump
        m.dir = side
        m.vy = -sqrt(2 * LevelWorld.gravity * rise)
        m.vx = side * max(2.5, across / LevelWorld.kickTime)
        m.top = m.y
        say(.hop)
    }
}
