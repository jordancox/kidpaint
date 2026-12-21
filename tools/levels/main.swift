// The level maker's checks, on the Mac (tools/levels.sh): each piece on a small page drawn as text, the men sent
// through it, and what must happen checked by machine; random pages with men running for a minute, checked that
// nobody is ever inside a block, off the paper or broken; drags turned into pieces; saving; drawing speed; and
// pictures in .cache/levels/ to look at.
import CoreGraphics
import Foundation

let root = URL(fileURLWithPath: CommandLine.arguments[1])
let out = root.appendingPathComponent(".cache/levels")
try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
let film = CommandLine.arguments.contains("film")

var failures = 0
func check(_ ok: Bool, _ what: String) {
    if !ok { failures += 1; print("FAIL: \(what)") }
}

/// A page from text: one line per row, the same characters a page is saved with.
func page(_ s: String) -> LevelPage {
    guard let p = LevelPage(text: s.trimmingCharacters(in: .newlines)) else { fatalError("bad page:\n\(s)") }
    return p
}

/// Sends `n` men (one press of Go is ten) through a page for `seconds`, calling `each` after every step.
@discardableResult
func run(_ p: LevelPage, seconds: Double, go presses: Int = 1, each: ((LevelWorld) -> Void)? = nil) -> LevelWorld {
    let w = LevelWorld(page: p)
    for _ in 0..<presses { w.go() }
    var t = 0.0
    while t < seconds {
        w.advance(LevelWorld.step)
        each?(w)
        t += LevelWorld.step
    }
    return w
}

func picture(_ w: LevelWorld, _ name: String, s: Double = 24, margin: Double = 1) {
    let width = Int((Double(w.page.cols) + 2 * margin) * s), height = Int((Double(w.page.rows) + 2 * margin + 3) * s)
    let b = Bitmap(width: width, height: height, fill: nil)
    LevelDraw.draw(b.ctx, w, LevelDraw.View(s: s, ox: margin * s, oy: (margin + 3) * s), size: CGSize(width: width, height: height))
    try? b.png()?.write(to: out.appendingPathComponent(name + ".png"))
}

let started = Date()

// 1. Flat ground: all ten walk out of the door and into the house.
let flat = page("""
..................
S...............G.
##################
""")
do {
    let w = run(flat, seconds: 22)
    check(w.homeCount == 10 && w.men.isEmpty, "flat: all ten get home (\(w.homeCount))")
    check(w.sounds.contains(.home) && w.sounds.contains(.allHome), "flat: the house cheers, and cheers louder for the last one")
}

// 2. A wall two squares high turns them round; one square high they hop up.
do {
    let tall = page("""
    ..................
    ..........#.......
    S.........#.....G.
    ##################
    """)
    var passed = false
    let w = run(tall, seconds: 12) { w in if w.men.contains(where: { $0.x > 10 }) { passed = true } }
    check(!passed && w.homeCount == 0, "a wall two high: nobody gets past it")
    check(w.men.contains { $0.dir < 0 }, "a wall two high: they turn round")
    let step = page("""
    ..................
    ..................
    S.........#.....G.
    ##################
    """)
    var hopped = false
    let w2 = run(step, seconds: 24) { w in if w.men.contains(where: { $0.state == .hop }) { hopped = true } }
    check(hopped && w2.homeCount == 10, "a step one high: they hop up it and get home (\(w2.homeCount))")
}

// 3. Gaps: one square they hop over; two squares they fall in (and spring up the walls to get out: section 19);
// three squares they fall in and stay in.
do {
    let one = page("""
    ..................
    S...............G.
    #######.##########
    ......#.#.........
    ......###.........
    """)
    var fell = false
    let w = run(one, seconds: 24) { w in if w.men.contains(where: { $0.y > 2.5 }) { fell = true } }
    check(!fell && w.homeCount == 10, "a gap of one: they hop over it (\(w.homeCount) home, fell in: \(fell))")
    let two = page("""
    ..................
    S...............G.
    #######..#########
    ......#..#........
    ......####........
    """)
    var inTwo = false
    let w2 = run(two, seconds: 30) { w in if w.men.contains(where: { $0.y > 3.5 }) { inTwo = true } }
    check(inTwo && w2.homeCount == 10, "a gap of two: they fall in, and climb out (\(w2.homeCount) home)")
    let three = page("""
    ..................
    S...............G.
    #######...########
    ......#...#.......
    ......#####.......
    """)
    var jumped = false
    let w3 = run(three, seconds: 20) { w in if w.men.contains(where: { $0.state == .wallJump }) { jumped = true } }
    check(w3.homeCount == 0 && !jumped && w3.men.contains { $0.y > 3.5 }, "a gap of three: they fall in and stay in")
}

// 4. A ladder up to a ledge with the house on it.
let ladderPage = page("""
...............G..
............H#####
............H.....
............H.....
S...........H.....
##################
""")
do {
    var climbed = false
    let w = run(ladderPage, seconds: 30) { w in if w.men.contains(where: { $0.state == .climb }) { climbed = true } }
    check(climbed && w.homeCount == 10, "a ladder: they climb it and get home (\(w.homeCount))")
}

// 5. A spring throws them up onto a high ledge.
let springPage = page("""
....................
....................
....................
....................
...............G....
...........######...
....................
S.......^...........
####################
""")
do {
    var highest = 99.0
    let w = run(springPage, seconds: 30) { w in for m in w.men { highest = min(highest, m.y) } }
    check(highest < 4, "a spring: they fly at least four squares up (\(String(format: "%.1f", highest)))")
    check(w.homeCount == 10, "a spring: all reach the high ledge and get home (\(w.homeCount))")
    check(w.sounds.contains(.boing), "a spring goes boing")
}

// 6. Slides: down on their bottoms, faster than walking; a wet slide can't be walked up.
let slidePage = page("""
S.......................
#####\\..................
......\\.................
.......\\................
........\\...........G...
########################
""")
do {
    var fastest = 0.0
    let w = run(slidePage, seconds: 22) { w in for m in w.men where m.state == .slide { fastest = max(fastest, m.speed) } }
    check(fastest > LevelWorld.walkSpeed * 1.8, "a slide: faster than walking (\(String(format: "%.1f", fastest)))")
    check(w.homeCount == 10, "a slide: they slide down and get home (\(w.homeCount))")
    let upWet = page("""
    ..................G.
    .........W#########.
    ........W...........
    S......W............
    ####################
    """)
    var highest = 99.0
    var slipped = false
    let w2 = run(upWet, seconds: 12) { w in for m in w.men { highest = min(highest, m.y) }; if w.sounds.contains(.slip) { slipped = true } }
    check(w2.homeCount == 0 && highest > 2.5 && slipped, "a waterslide can't be walked up: they slip back (highest feet \(String(format: "%.1f", highest)))")
}

// 7. Water: they swim across a pool and climb out the other side.
let poolPage = page("""
....................
S.................G.
#####~~~~~~~~~######
#####~~~~~~~~~#.....
####################
""")
do {
    var swam = false
    let w = run(poolPage, seconds: 30) { w in if w.men.contains(where: { $0.state == .swim }) { swam = true } }
    check(swam && w.homeCount == 10, "water: they swim across and climb out (\(w.homeCount))")
}

// 8. A trap door drops them through; a banana peel flips them and they carry on.
let trapPage = page("""
..................
S...............G.
#######===########
......#...#.......
......#####.......
""")
do {
    let w = run(trapPage, seconds: 14)
    check(w.homeCount == 0 && w.men.filter { $0.y > 3.5 }.count >= 5, "a trap door: they fall through it")
    check(w.sounds.contains(.trap), "a trap door clatters open")
    let banana = page("""
    ..................
    S.....b.........G.
    ##################
    """)
    var slipped = 0, sat = false
    let w2 = run(banana, seconds: 26) { w in
        slipped = max(slipped, w.men.filter { $0.state == .slip }.count)
        if w.men.contains(where: { $0.state == .sit }) { sat = true }
    }
    check(slipped > 0 && sat && w2.homeCount == 10, "a banana peel: they slip, sit dazed and still get home (\(w2.homeCount))")
}

// 9. A long fall knocks them flat for a moment; then they get up and carry on.
let dropPage = page("""
S.........................
######....................
..........................
..........................
..........................
..........................
..........................
..........................
..........................
....................G.....
##########################
""")
do {
    var flat = false
    let w = run(dropPage, seconds: 24) { w in if w.men.contains(where: { $0.state == .splat }) { flat = true } }
    check(flat && w.homeCount == 10, "a long fall: knocked flat, then home (\(w.homeCount))")
    check(w.sounds.contains(.splat), "a long fall goes splat")
}

// 10. A block drawn on a man pushes him up on top of it.
do {
    let w = LevelWorld(page: flat)
    w.go()
    w.advance(2)
    guard let m = w.men.first else { fatalError("nobody came out") }
    w.page[Int(floor(m.x)), 1] = .block
    w.advance(LevelWorld.step * 2)
    let after = w.men.first!
    check(after.y <= 1.01 && !w.solid(after.x, after.y - 0.9), "a block drawn on a man: he ends up on top of it")
}

// 11. The demo course: everyone gets home.
do {
    var states = Set<String>()
    let w = run(.demo(), seconds: 75) { w in for m in w.men { states.insert("\(m.state)") } }
    check(w.homeCount == 10, "the demo course: all ten get home (\(w.homeCount); stuck: \(w.men.map { "\($0.state) at \(Int($0.x)),\(Int($0.y))" }))")
    for s in ["walk", "hop", "slip", "sit", "slide", "climb", "swim", "fall", "cheer", "crawl", "cling", "wallJump"] {
        check(states.contains(s), "the demo course: someone does \(s)")
    }
}

// 12. Random pages: a minute of men on each, and nobody ever stays inside a block, goes off the paper, or is lost. (A
// man who does get into one, when a block is drawn on him, is out again by the next step.) Everyone sent is somewhere:
// on the page, inside a dinosaur, or home.
do {
    var dice = Dice(0xbead)
    var worst = 0.0, pops = 0
    for trial in 0..<40 {
        var p = LevelPage.fresh()
        for _ in 0..<260 {
            let piece = dice.pick(Piece.allCases.filter { $0 != .start && $0 != .home })
            p.put(piece, dice.int(p.cols), dice.int(p.rows - 1))
        }
        p.put(.start, dice.int(p.cols), dice.int(p.rows - 1))
        p.put(.home, dice.int(p.cols), dice.int(p.rows - 1))
        let w = LevelWorld(page: p)
        w.go(); w.go(); w.go()
        var bad: String?, inside: [Int: Int] = [:]
        let t0 = Date()
        for i in 0..<(60 * 120) {
            if i % 30 == 0 && dice.chance(0.2) {
                // A finger drawing while they run. (Before the step, so a man it draws on has a chance to get out.)
                w.page.put(dice.pick([.block, .empty, .water, .ladder, .slideLeft, .trap, .dino, .volcano, .hero]), dice.int(p.cols), dice.int(p.rows - 1))
            }
            w.advance(LevelWorld.step)
            for m in w.men {
                if !m.x.isFinite || !m.y.isFinite { bad = "man \(m.id) is lost (\(m.x), \(m.y))" }
                else if m.x < 0 || m.x > Double(p.cols) || m.y > Double(p.rows) + 0.01 { bad = "man \(m.id) is off the paper at \(m.x), \(m.y)" }
                if w.solid(m.x, m.y - 0.9) && m.state != .fall {
                    inside[m.id, default: 0] += 1
                    pops += 1
                    if inside[m.id]! > 2 { bad = "man \(m.id) is stuck inside a block at \(m.x), \(m.y) (\(m.state))" }
                } else { inside[m.id] = 0 }
            }
            for d in w.dinos where !d.x.isFinite || !d.y.isFinite || d.x < 0 || d.x > Double(p.cols) || d.y > Double(p.rows) + 0.01 {
                bad = "a dinosaur is off the paper at \(d.x), \(d.y)"
            }
            let eaten = w.dinos.map { $0.belly.count + ($0.mouthful == nil ? 0 : 1) }.reduce(0, +)
            if w.men.count + eaten + w.homeCount != w.sent { bad = "\(w.sent) sent, but \(w.men.count) about, \(eaten) eaten and \(w.homeCount) home" }
            if bad != nil { break }
        }
        worst = max(worst, Date().timeIntervalSince(t0) / (60 * 120) * 1000)
        check(bad == nil, "random page \(trial): \(bad ?? "")")
        if trial == 0 { picture(w, "random-0", s: 16) }
    }
    check(pops < 20, "random pages: men hardly ever get into a block (\(pops) times on 40 pages)")
    check(worst < 0.5, String(format: "a step of thirty men takes under half a millisecond (%.3f ms)", worst))
    print(String(format: "levels: random pages, %.3f ms a step at worst", worst))
}

// 13. Drags turned into pieces.
do {
    var s = LevelStroke(.slide, on: LevelPage(cols: 20, rows: 12), at: 3, 2)
    s.move(to: 7, 6)
    let p = s.result()
    check((0...4).allSatisfy { p[3 + $0, 2 + $0] == .slideRight } && p.cells.filter { $0 != .empty }.count == 5,
          "a drag down and right draws a slide of five squares going down to the right")
    var s2 = LevelStroke(.waterslide, on: LevelPage(cols: 20, rows: 12), at: 10, 2)
    s2.move(to: 7, 5)
    check(s2.result()[7, 5] == .wetLeft && s2.result()[10, 2] == .wetLeft, "a drag down and left draws a waterslide going down to the left")
    var l = LevelStroke(.ladder, on: LevelPage(cols: 20, rows: 12), at: 4, 9)
    l.move(to: 6, 3)
    let lp = l.result()
    check((3...9).allSatisfy { lp[4, $0] == .ladder } && lp.cells.filter { $0 == .ladder }.count == 7, "a ladder goes straight up from the first square")
    var b = LevelStroke(.block, on: LevelPage(cols: 20, rows: 12), at: 1, 1)
    b.move(to: 9, 4)
    let bp = b.result()
    check(bp.cells.filter { $0 == .block }.count >= 9 && bp[1, 1] == .block && bp[9, 4] == .block, "a quick drag of blocks leaves no holes")
    var d = LevelStroke(.start, on: .fresh(), at: 10, 10)
    d.move(to: 12, 20)
    let dp = d.result()
    check(dp.cells.filter { $0 == .start }.count == 1 && dp[12, 20] == .start, "the door follows the finger, and there is only one")
}

// 14. Saving: a page comes back the same.
do {
    let p = LevelPage.demo()
    check(LevelPage(text: p.text) == p, "a page saved and read back is the same page")
}

// 15. Drawing: the iPad's whole screen (2388 by 1668 pixels) with thirty men, timed.
do {
    let w = LevelWorld(page: .demo())
    w.go(); w.go(); w.go()
    w.advance(14)
    let b = Bitmap(width: 2388, height: 1668, fill: nil)
    b.ctx.scaleBy(x: 2, y: 2)
    let v = LevelDraw.View(s: 26, ox: 120, oy: -40)
    var times: [Double] = []
    for _ in 0..<20 {
        let t0 = Date()
        LevelDraw.draw(b.ctx, w, v, size: CGSize(width: 1194, height: 834))
        times.append(Date().timeIntervalSince(t0) * 1000)
        w.advance(1.0 / 60)
    }
    let avg = times.reduce(0, +) / Double(times.count)
    check(avg < 12, String(format: "drawing the iPad's screen takes under 12 ms (%.1f ms)", avg))
    print(String(format: "levels: a full screen takes %.1f ms to draw, %.1f at worst", avg, times.max()!))
    try? b.png()?.write(to: out.appendingPathComponent("screen.png"))
}

// A tunnel one square high (section 18), crawled through here too.
let tunnelPage = page("""
..................
......######......
S.............G...
##################
""")

// 16. Smooth men: a foot on the ground stays put while he walks over it, hands and feet hold the ladder's rungs,
// arms and legs keep their length, and no joint jumps between one step and the next, walking, climbing or crawling.
do {
    typealias P = (Double, Double)
    func joints(_ m: StickMan, _ w: LevelWorld) -> [P] {
        let p = LevelDraw.pose(m, w), j = LevelDraw.limbs(p)
        return ([p.neck, p.hip, p.head] + p.hands + p.feet + j.elbows + j.knees + j.toes).map { (m.x + $0.0 * m.dir, m.y + $0.1) }
    }
    func dist(_ a: P, _ b: P) -> Double { ((a.0 - b.0) * (a.0 - b.0) + (a.1 - b.1) * (a.1 - b.1)).squareRoot() }
    var last: [Int: (StickMan, [P])] = [:]
    var slid = 0.0, jump = 0.0, stretch = 0.0, offRung = 0.0, walked = 0, climbed = 0, crawled = 0
    for (p, secs) in [(flat, 8.0), (ladderPage, 14.0), (tunnelPage, 9.0)] {
        last = [:]
        run(p, seconds: secs) { w in
            for m in w.men {
                // Only what's looked at: anything else (getting down or up, flying…) starts him afresh.
                guard (m.state == .walk && m.duck == 0) || (m.state == .climb && m.grip == 1) || (m.state == .crawl && m.duck == 1) else {
                    last[m.id] = nil
                    continue
                }
                if m.state == .crawl { crawled += 1 }
                let now = joints(m, w), pose = LevelDraw.pose(m, w), j = LevelDraw.limbs(pose)
                for i in 0..<2 {
                    let hip = pose.hip, sh = pose.shoulder
                    stretch = max(stretch, abs(dist(hip, j.knees[i]) - LevelDraw.leg / 2), abs(dist(j.knees[i], pose.feet[i]) - LevelDraw.leg / 2),
                                  abs(dist(sh, j.elbows[i]) - LevelDraw.arm / 2), abs(dist(j.elbows[i], pose.hands[i]) - LevelDraw.arm / 2))
                }
                if m.state == .climb {
                    climbed += 1
                    // At every moment at least one hand and one foot are on a rung (every half square, a quarter in).
                    for ends in [pose.hands, pose.feet] {
                        let off = ends.map { e -> Double in let y = m.y + e.1 - 0.25; return abs(y - (y / 0.5).rounded() * 0.5) }.min()!
                        offRung = max(offRung, off)
                    }
                }
                if let (before, was) = last[m.id], before.state == m.state, before.dir == m.dir {
                    jump = max(jump, zip(was, now).map { dist($0, $1) }.max()!)
                    if m.state == .walk {
                        walked += 1
                        let b = LevelDraw.pose(before, w)
                        for i in 0..<2 where b.feet[i].1 == -0.04 && pose.feet[i].1 == -0.04 {
                            slid = max(slid, abs((before.x + b.feet[i].0 * before.dir) - (m.x + pose.feet[i].0 * m.dir)))
                        }
                    }
                }
                last[m.id] = (m, now)
            }
        }
    }
    check(walked > 1000 && climbed > 100 && crawled > 300,
          "smooth men: enough walking, climbing and crawling to look at (\(walked), \(climbed), \(crawled))")
    check(slid < 1e-6, String(format: "smooth men: a foot on the ground doesn't slide (%.4f squares)", slid))
    check(jump < 0.1, String(format: "smooth men: no joint jumps between steps (%.3f squares at most)", jump))
    check(stretch < 1e-6, String(format: "smooth men: arms and legs keep their length (%.4f off)", stretch))
    check(offRung < 1e-6, String(format: "smooth men: a hand and a foot are always on a rung (%.4f off)", offRung))
}

// 17. Smooth ground: along a long floor, the pencil line on top never jumps where two blocks meet. (Each block once
// moved its own ends, so the ground looked choppy, 17 Dec 2026.)
do {
    var p = LevelPage(cols: 24, rows: 3)
    for c in 0..<24 { p[c, 2] = .block }
    let s = 60.0, b = Bitmap(width: Int(24 * s), height: Int(3 * s), fill: nil)
    LevelDraw.draw(b.ctx, LevelWorld(page: p), LevelDraw.View(s: s, ox: 0, oy: 0), size: CGSize(width: 24 * s, height: 3 * s))
    func top(_ x: Int) -> Int? { // the first pencil-dark pixel from above, near the floor's top
        for y in Int(1.8 * s)..<Int(2.3 * s) {
            let q = b.at(x, y)
            if q & 0xff < 90 && (q >> 8) & 0xff < 95 && (q >> 16) & 0xff < 110 { return y }
        }
        return nil
    }
    // Across any 4 pixels (the pencil's round ends spread a jump over a few), the line rises or falls at most 2.
    let ys = (Int(s / 2)..<Int(23.5 * s)).map(top)
    let missing = ys.filter { $0 == nil }.count
    var jump = 0
    for i in 0..<(ys.count - 4) { if let a = ys[i], let b = ys[i + 4] { jump = max(jump, abs(a - b)) } }
    print("levels: the floor's top line moves \(jump) px at most across 4 px")
    check(missing == 0 && jump <= 2, "smooth ground: the floor's top line has no jumps (\(jump) px across 4 px, \(missing) gaps)")
}

// 18. Low tunnels: where it's too low to stand they crawl through on hands and knees, and nothing of them ever pokes
// into the roof; where there's room to stand they walk.
do {
    var crawled = false, poked = ""
    let w = run(tunnelPage, seconds: 30) { w in
        for m in w.men {
            if m.state == .crawl { crawled = true }
            let p = LevelDraw.pose(m, w), j = LevelDraw.limbs(p)
            for (x, y) in [p.neck, p.hip, (p.head.0, p.head.1 - 0.24), (p.head.0 + 0.24, p.head.1)] + p.hands + j.knees + j.elbows
            where w.solid(m.x + x * m.dir, m.y + y) && poked.isEmpty {
                poked = String(format: "man %d (%@) pokes into the roof at %.2f, %.2f", m.id, "\(m.state)", m.x + x * m.dir, m.y + y)
            }
        }
    }
    check(crawled && w.homeCount == 10, "a tunnel one high: they crawl through and get home (\(w.homeCount))")
    check(poked.isEmpty, "a tunnel one high: \(poked)")
    let tall = page("""
    ..................
    ......######......
    ..................
    S.............G...
    ##################
    """)
    var crawledTall = false
    let w2 = run(tall, seconds: 24) { w in if w.men.contains(where: { $0.state == .crawl }) { crawledTall = true } }
    check(!crawledTall && w2.homeCount == 10, "a tunnel two high: they walk through")
}

// 19. Narrow shafts: one or two squares wide, they spring from wall to wall up to the top, and climb out on the side
// they were heading for. With a lid on top there's no way out, so they don't try.
let shaftPage = page("""
..................
S..............G..
######..##########
######..##########
######..##########
######..##########
##################
""")
do {
    var clung = false, jumped = false, back = false
    let w = run(shaftPage, seconds: 40) { w in
        for m in w.men {
            if m.state == .cling { clung = true }
            if m.state == .wallJump { jumped = true }
            if m.x < 5.5 && m.y > 0.5 && m.y < 2.1 && m.state == .walk && m.dir < 0 { back = true }
        }
    }
    check(clung && jumped && w.homeCount == 10, "a shaft two wide: they spring up it and get home (\(w.homeCount))")
    check(!back, "a shaft two wide: they climb out on the far side, not back the way they came")
    let narrow = page("""
    ..................
    ...............G..
    #####.############
    #####.############
    #####.############
    #####S############
    ##################
    """)
    let w2 = run(narrow, seconds: 30)
    check(w2.homeCount == 10, "a shaft one wide: they spring up it and get home (\(w2.homeCount))")
    let lid = page("""
    ..................
    .....#.........G..
    #####.############
    #####.############
    #####S############
    ##################
    """)
    var tried = false
    let w3 = run(lid, seconds: 15) { w in if w.men.contains(where: { $0.state == .wallJump || $0.state == .cling }) { tried = true } }
    check(!tried && w3.homeCount == 0, "a shaft with a lid: they don't try to climb it")
}

// 20. Dragons: asleep until Go, then fire in bursts. A man caught in it jumps, goes sooty and runs back the way he
// came, unhurt; between bursts some get past. Fire stops at a block. A dragon faces the door when it's put down, and
// a tap turns it round.
let dragonPage = page("""
....................
S..........d......G.
####################
""")
do {
    var singed = Set<Int>(), ranBack = false, splat = false
    let w = run(dragonPage, seconds: 70) { w in
        for m in w.men {
            if m.state == .singed { singed.insert(m.id) }
            if m.state == .walk && m.scared > 0 && m.soot > 0.5 && m.dir < 0 { ranBack = true }
            if m.state == .splat { splat = true }
        }
    }
    check(singed.count >= 3 && ranBack, "a dragon: men in its fire jump, go sooty and run back (\(singed.count) singed)")
    check(w.homeCount >= 3, "a dragon: between its breaths some get past and home (\(w.homeCount))")
    check(!splat, "a dragon: nobody's hurt")
    check(w.sounds.contains(.fire) && w.sounds.contains(.yowch), "a dragon roars, and singed men yelp")

    let asleep = LevelWorld(page: dragonPage)
    var roared = false
    for _ in 0..<(10 * 120) { asleep.advance(LevelWorld.step); if !asleep.flames.isEmpty || asleep.sounds.contains(.fire) { roared = true } }
    check(!roared, "a dragon dozes, quiet, until the men come out")

    let walled = page("""
    ....................
    S.......#..d......G.
    ####################
    """)
    var longest = 0.0
    run(walled, seconds: 12) { w in longest = max(longest, w.flames.map(\.length).max() ?? 0) }
    check(longest > 1 && longest < 1.6, String(format: "a block stops a dragon's fire (%.2f squares long)", longest))

    var bare = dragonPage
    bare[11, 1] = .empty
    let put = LevelStroke(.dragon, on: bare, at: 11, 1).result()
    check(put[11, 1] == .dragonLeft, "a dragon put down faces the door")
    check(LevelStroke(.dragon, on: put, at: 11, 1).result()[11, 1] == .dragonRight, "a tap on a dragon turns it round")
    check(LevelPage(text: dragonPage.text) == dragonPage, "a page with a dragon saves and comes back the same")
}

// 21. Ladders: he gets off where there's a floor beside the ladder, on that side, whichever way he was going; with
// several floors, men spread over them; a ladder sticking up past the floor doesn't take them past it, and doesn't
// leave a hole in it; one with a roof over it doesn't turn them back for ever. Nothing of him jumps as he gets on or off.
func firstOff(_ p: LevelPage) -> (x: Double, y: Double, dir: Double)? {
    var climbing = false, off: (x: Double, y: Double, dir: Double)?
    run(p, seconds: 12) { w in
        guard off == nil, let m = w.men.first(where: { $0.id == 0 }) else { return }
        if m.state == .climb { climbing = true } else if climbing { off = (m.x, m.y, m.dir) }
    }
    return off
}
let ladderLeft = page("""
..................
..................
..G.....H.........
..######H.........
........H.........
S.......H.........
##################
""")
let ladderThrough = page("""
..................
........H.........
........H.....G...
....####H#########
........H.........
S.......H.........
##################
""")
do {
    let left = firstOff(ladderLeft)
    check(left?.dir == -1 && left?.y == 3, "a ladder with a floor on its left: he steps off to the left, onto it (\(String(describing: left)))")
    var fell = false
    let w = run(ladderThrough, seconds: 30) { w in if w.men.contains(where: { $0.state == .fall }) { fell = true } }
    let off = firstOff(ladderThrough)
    check(off?.y == 3 && !fell && w.homeCount == 10, "a ladder sticking up past a floor: they get off at the floor (\(String(describing: off)), \(w.homeCount) home)")
    let floors = page("""
    ..................
    ..................
    ........H#########
    ........H.........
    ........H.........
    ........H#########
    ........H.........
    ........H.........
    S.......H.........
    ##################
    """)
    var low = Set<Int>(), high = Set<Int>()
    run(floors, seconds: 25) { w in
        for m in w.men where m.x > 10 && m.state == .walk { if m.y == 5 { low.insert(m.id) } else if m.y == 2 { high.insert(m.id) } }
    }
    check(!low.isEmpty && !high.isEmpty, "a ladder past two floors: some get off at each (\(low.count) and \(high.count))")
    let roof = page("""
    ........#.........
    ........H.........
    ........H.........
    S.......H......G..
    ##################
    """)
    let w2 = run(roof, seconds: 40)
    check(w2.homeCount == 10, "a ladder with a roof over it: they bump their heads and go on (\(w2.homeCount) home)")

    var last: [Int: (StickMan, [(Double, Double)])] = [:], jump = 0.0, offs = 0
    run(ladderThrough, seconds: 14) { w in
        for m in w.men {
            let p = LevelDraw.pose(m, w), j = LevelDraw.limbs(p)
            let now = ([p.neck, p.hip, p.head] + p.hands + p.feet + j.elbows + j.knees).map { (m.x + $0.0 * m.dir, m.y + $0.1) }
            if let (b, was) = last[m.id], b.state == .climb || m.state == .climb, b.dir == m.dir {
                if b.state != m.state { offs += 1 }
                jump = max(jump, zip(was, now).map { hypot($0.0 - $1.0, $0.1 - $1.1) }.max()!)
            }
            last[m.id] = (m, now)
        }
    }
    check(offs >= 10 && jump < 0.15, String(format: "getting on and off a ladder: no joint jumps (%.3f squares at most, %d times)", jump, offs))

    let under = LevelPage(text: "....\n....\n.##.\n....\n....\n####")!
    var s = LevelStroke(.ladder, on: under, at: 1, 4)
    s.move(to: 1, 3)
    check(s.result()[1, 2] == .ladder, "a ladder drawn up to the underside of a floor goes through it")
    check(LevelStroke(.ladder, on: under, at: 1, 3).result()[1, 2] == .block, "one square of ladder leaves the floor alone")
}

// 22. Stuck men: wherever they can't get on, they sit down and wait, and it goes quiet; the moment the page changes
// they're up and off. (A spring under a low roof once made 600 boings a second.)
let pitPage = page("""
..................
S..............G..
######...#########
######...#########
######...#########
##################
""")
do {
    let traps: [(String, LevelPage)] = [
        ("a pit three wide", pitPage),
        ("a pit with a lid", page("""
        ..................
        .....#.........G..
        #####.############
        #####S############
        ##################
        """)),
        ("a spring under a low roof", page("""
        ..................
        .....#####........
        ..................
        S......^.......G..
        ##################
        """)),
        ("springs between walls", page("""
        ..........
        #...#.....
        #...#.....
        #...#.....
        #...#.....
        #...#.....
        #...#.....
        #...#.....
        #...#.....
        #...#.....
        #S^^#...G.
        ##########
        """)),
        ("two slides meeting", page("""
        S..............G..
        ###............###
        ...\\......../.....
        ....\\....../......
        .....\\..../.......
        ......\\../........
        ##################
        """)),
        ("a waterslide into a wall", page("""
        S.................
        ##................
        ..w...............
        ...w..............
        ....w#............
        ##################
        """)),
        ("banana peels in a pit", page("""
        ..................
        S..............G..
        #####...##########
        #####...##########
        #####bbb##########
        ##################
        """)),
        ("a dinosaur in a pit", page("""
        ....................
        ....................
        S................G..
        #####......#########
        #####......#########
        #####......#########
        #####...T..#########
        ####################
        """)),
    ]
    for (name, p) in traps {
        var second = 0, most = 0, late = 0, n = 0
        run(p, seconds: 90) { w in
            n += 1
            second += w.sounds.count
            if n > 50 * 120 { late += w.sounds.count }
            w.sounds.removeAll()
            if n % 120 == 0 { most = max(most, second); second = 0 }
        }
        let after = Double(late) / 40
        check(most <= 16 && after < 5, String(format: "%@: never a racket (%d sounds in the worst second, %.1f a second later on)", name, most, after))
    }
    let w = run(pitPage, seconds: 22)
    let sat = w.men.filter { $0.state == .wait }.count
    check(sat >= 5, "a pit: they give up and sit down (\(sat))")
    for r in 2...4 { w.page[8, r] = .ladder } // a way out
    check(!w.men.contains { $0.state == .wait }, "a pit: the moment something is drawn they get up")
    w.advance(40)
    check(w.homeCount == 10, "a pit with a ladder drawn in it: they get out and home (\(w.homeCount))")
}

// 23. Volcanoes: quiet until Go; then they go off again and again, not like clockwork. Glowing rocks and lava singe the
// men near them, nobody's hurt, and they still get home. A roof stops the rocks.
let volcanoPage = page("""
........................
........................
........................
........................
........................
S..........V..........G.
########################
""")
do {
    var starts: [Double] = [], was = false, singed = Set<Int>(), hurt = false
    let w = run(volcanoPage, seconds: 80) { w in
        let on = w.volcanoes[0].phase == .erupt
        if on && !was { starts.append(w.time) }
        was = on
        for m in w.men { if m.state == .singed { singed.insert(m.id) }; if m.state == .splat { hurt = true } }
    }
    check(w.homeCount == 10, "a volcano: they all get home in the end (\(w.homeCount))")
    check(starts.count >= 2 && singed.count >= 3 && !hurt, "a volcano: it goes off (\(starts.count) times), and singes men but hurts nobody (\(singed.count))")
    check(w.sounds.contains(.rumble) && w.sounds.contains(.erupt), "a volcano rumbles first")
    var when: [Double] = []
    for seed in 1...6 {
        let v = LevelWorld(page: volcanoPage, seed: UInt64(seed) &* 0x9e3779b97f4a7c15)
        v.go()
        while v.volcanoes[0].phase != .erupt && v.time < 30 { v.advance(LevelWorld.step) }
        when.append(v.time)
    }
    check(when.max()! - when.min()! > 2 && when.max()! < 12, "a volcano: nobody knows when (first time after \(when.map { String(format: "%.1f", $0) }) s)")
    let asleep = LevelWorld(page: volcanoPage)
    asleep.advance(60)
    check(asleep.rocks.isEmpty && asleep.sounds.isEmpty, "a volcano only smokes until the men come out")
    var roofed = volcanoPage
    for c in 7...15 { roofed[c, 1] = .block }
    var over = false
    run(roofed, seconds: 40) { w in if w.rocks.contains(where: { $0.y < 1 && $0.x > 7 && $0.x < 16 }) { over = true } }
    check(!over, "a volcano: a roof stops the rocks")
}

// 24. Dinosaurs: they walk about, chase men and swallow them, then burp them up again slimy, and everyone gets home.
// They don't walk off a cliff or through a wall; a banana peel or a hot rock lays one on its back.
let dinoPage = page("""
........................
........................
........................
........................
S...........T.........G.
########################
""")
do {
    var eaten = Set<Int>(), slimy = Set<Int>(), eatenAgain = false, most = 0, hurt = false
    let w = run(dinoPage, seconds: 120) { w in
        for d in w.dinos {
            most = max(most, d.belly.count)
            for m in d.belly { eaten.insert(m.id); if m.slime > 0 { eatenAgain = true } }
        }
        for m in w.men { if m.slime > 0.9 { slimy.insert(m.id) }; if m.state == .splat { hurt = true } }
    }
    check(eaten.count >= 4 && slimy == eaten, "a dinosaur: it swallows men (\(eaten.count)) and burps every one of them up (\(slimy.count))")
    check(most <= Dino.holds && !eatenAgain && !hurt, "a dinosaur: three at a time at most, never a slimy one, and nobody's hurt")
    check(w.homeCount == 10 && !w.busy, "a dinosaur: they all get home in the end (\(w.homeCount))")
    check([.roar, .chomp, .gulp, .burp].allSatisfy { w.sounds.contains($0) }, "a dinosaur roars, chomps, gulps and burps")

    let ledge = page("""
    ........................
    ........................
    ........................
    ......#...T....#........
    ......##########........
    ........................
    ........................
    S.....................G.
    ########################
    """)
    var low = 99.0, high = 0.0, fellOff = false
    run(ledge, seconds: 40) { w in for d in w.dinos { low = min(low, d.x); high = max(high, d.x); if d.y > 4.1 { fellOff = true } } }
    check(!fellOff && low < 9 && high > 13, String(format: "a dinosaur on a ledge walks up and down it and doesn't fall off (%.1f to %.1f)", low, high))
    let walled = page("""
    ........................
    ......#.........#.......
    ......#.........#.......
    ......#.........#.......
    S.....#....T....#.....G.
    ########################
    """)
    var out = false
    run(walled, seconds: 30) { w in if w.dinos.contains(where: { $0.x < 7 || $0.x > 16 }) { out = true } }
    check(!out, "a dinosaur between walls stays there")
    var slip = dinoPage
    slip[9, 4] = .banana
    var flopped = false
    run(slip, seconds: 20) { w in if w.dinos.contains(where: { $0.state == .flop }) { flopped = true } }
    check(flopped, "a dinosaur slips on a banana peel")

    // Rubbed out with men inside it, or Stop and Go again: nobody is lost.
    let full = LevelWorld(page: dinoPage)
    full.go()
    while full.dinos[0].belly.isEmpty && full.time < 20 { full.advance(LevelWorld.step) }
    full.page[12, 4] = .empty
    check(full.dinos.isEmpty && full.men.contains { $0.slime == 1 }, "a dinosaur rubbed out lets go of everyone")
    full.advance(60)
    check(full.homeCount == 10, "and they all get home (\(full.homeCount))")
}

// 25. The hero: fire, rocks and dinosaurs don't hurt him, his sword puts beasts to sleep and shakes out the men inside
// them, he jumps higher and further than the others, lands on his feet, and goes home last.
do {
    func withHero(_ p: LevelPage, _ c: Int, _ r: Int) -> LevelPage { var q = p; q[c, r] = .hero; return q }
    func hero(_ w: LevelWorld) -> StickMan? { w.men.first { $0.hero } }
    /// How many men a dinosaur swallows over the first twenty seconds, with six different throws of the dice.
    func swallowed(_ p: LevelPage) -> Int {
        (1...6).map { seed in
            let w = LevelWorld(page: p, seed: UInt64(seed))
            w.go()
            var ids = Set<Int>()
            while w.time < 20 { w.advance(LevelWorld.step); for d in w.dinos { for m in d.belly { ids.insert(m.id) } } }
            return ids.count
        }.reduce(0, +)
    }
    let plain = swallowed(dinoPage), guarded = swallowed(withHero(dinoPage, 2, 4))
    var eaten = 0, flops = 0, was = false, last = false
    let w = run(withHero(dinoPage, 2, 4), seconds: 70) { w in
        let d = w.dinos.first?.state == .flop
        if d && !was { flops += 1 }
        was = d
        if w.dinos.contains(where: { $0.belly.contains { $0.hero } || $0.mouthful?.hero == true }) { eaten += 1 }
        if w.homeCount == 10 && hero(w) != nil { last = true }
    }
    check(eaten == 0 && flops >= 1, "the hero: no dinosaur eats him, and he knocks it out (\(flops) times)")
    check(w.homeCount == 11 && w.sent == 11 && last, "the hero goes home last, after all ten (\(w.homeCount))")
    check(guarded < plain, "with the hero about, fewer men get swallowed (\(guarded), \(plain) without him)")
    print("levels: a dinosaur swallows \(plain) of 60 men, \(guarded) with the hero about")

    var singed = false, napped = false, behind = 99.0
    let w2 = run(withHero(dragonPage, 3, 1), seconds: 60) { w in
        if let h = hero(w) {
            if h.state == .singed || h.soot > 0 { singed = true }
            for f in w.flames where abs(h.y - 2) < 0.1 && (h.x - f.x) * f.dir > 0.5 && (h.x - f.x) * f.dir < 3 {
                behind = min(behind, (h.x - f.x) * f.dir - f.length)
            }
        }
        if !w.dragonNap.isEmpty { napped = true }
    }
    check(!singed && napped && w2.homeCount == 11, "the hero: a dragon can't singe him, and he puts it to sleep (\(w2.homeCount) home)")
    check(behind > 0.1 && behind < 99, String(format: "the hero: the fire stops at his shield (%.2f squares short of him)", behind))
    var hit = false
    let w3 = run(withHero(volcanoPage, 2, 5), seconds: 60) { w in if let h = hero(w), h.state == .singed || h.soot > 0 { hit = true } }
    check(!hit && w3.sounds.contains(.clang) && w3.homeCount == 11, "the hero: rocks bounce off his shield (\(w3.homeCount) home)")

    let wall = page("""
    ..................
    ..................
    ..................
    ..........#.......
    S.K.......#.....G.
    ##################
    """)
    var over = false
    run(wall, seconds: 12) { w in if let h = hero(w), h.x > 11.5 { over = true } }
    check(over, "the hero jumps a wall two high")
    var fell = false, across = false
    run(withHero(pitPage, 2, 1), seconds: 12) { w in if let h = hero(w) { if h.y > 2.5 { fell = true }; if h.x > 10 { across = true } } }
    check(across && !fell, "the hero leaps a gap of three")
    var flat2 = false, landed = false
    run(withHero(dropPage, 2, 0), seconds: 12) { w in if let h = hero(w) { if h.state == .splat { flat2 = true }; if h.y == 10 { landed = true } } }
    check(landed && !flat2, "the hero lands on his feet after a long fall")

    var two = withHero(flat, 4, 1)
    two.put(.hero, 8, 1)
    check(two.cells.filter { $0 == .hero }.count == 1 && two[8, 1] == .hero, "there's one hero: putting him down again moves him")
    let move = LevelWorld(page: withHero(flat, 4, 1))
    move.go()
    move.advance(1)
    move.page.put(.hero, 10, 1)
    check(move.men.filter(\.hero).count == 1 && abs(hero(move)!.x - 10.5) < 0.01 && move.sent == 2, "the hero moved while they run: he starts again from there")
    move.page[10, 1] = .empty
    check(hero(move) == nil, "the hero rubbed out is gone")
    move.advance(30)
    check(move.homeCount == 10 && !move.busy, "and the others get home without him (\(move.homeCount))")
}

// 26. The eraser takes a big picture wherever it touches it, but the thing in the square itself first.
do {
    var p = LevelPage(cols: 20, rows: 10)
    p[10, 8] = .volcano; p[4, 8] = .dino; p[16, 8] = .hero; p[10, 6] = .block
    check(LevelStroke(.eraser, on: p, at: 8, 8).result()[10, 8] == .empty, "the eraser on a volcano's foot rubs it out")
    check(LevelStroke(.eraser, on: p, at: 5, 6).result()[4, 8] == .empty, "the eraser on a dinosaur's head rubs it out")
    check(LevelStroke(.eraser, on: p, at: 16, 7).result()[16, 8] == .empty, "the eraser on the hero's head rubs him out")
    let q = LevelStroke(.eraser, on: p, at: 10, 6).result()
    check(q[10, 6] == .empty && q[10, 8] == .volcano, "the eraser on a block in front of a volcano takes only the block")
    check(LevelStroke(.eraser, on: p, at: 13, 8).result() == p, "the eraser beside them takes nothing")
    for c in 0..<20 { p[c, 9] = .block }
    check(LevelPage(text: p.text) == p, "a page with the beasts and the hero saves and comes back the same")
}

// 27. Zooming: however the paper is pushed, it can't leave the screen; zoomed right out it's the whole page in the
// middle, below the Go button.
do {
    let frame = CGRect(x: 168, y: 12, width: 1014, height: 810), p = LevelPage()
    let whole = LevelDraw.View.whole(p, in: frame)
    check(abs(whole.pt(32, 20).x - frame.midX) < 0.01 && whole.pt(0, 0).y >= 16 + 84 + 8 && whole.pt(64, 40).y <= frame.maxY + 0.01 && whole.pt(64, 40).x <= frame.maxX + 0.01,
          "zoomed right out: the whole page, in the middle, clear of the Go button")
    var bad = 0
    for s in [whole.s, 22.0, 40.0, 80.0] {
        for (x, y) in [(-9e3, -9e3), (9e3, 9e3), (-9e3, 9e3), (0, 0)] {
            let v = LevelDraw.View(s: s, ox: x, oy: y).kept(p, in: frame), a = v.pt(0, 0), b = v.pt(64, 40)
            let wide = 64 * s >= frame.width, tall = 40 * s >= frame.height
            if wide ? a.x > frame.minX + 0.01 || b.x < frame.maxX - 0.01 : a.x < frame.minX - 0.01 || b.x > frame.maxX + 0.01 { bad += 1 }
            if tall ? a.y > frame.minY + LevelDraw.View.underGo + 0.01 || b.y < frame.maxY - 0.01 : a.y < frame.minY - 0.01 || b.y > frame.maxY + 0.01 { bad += 1 }
        }
    }
    check(bad == 0, "zooming: the paper never leaves the screen (\(bad) times)")
}

// 28. The hand: it moves the whole of what it touches and nothing else, keeps it on the paper, and leaves what it only
// passes over alone. It lifts a man out of a pit, and the hero and dinosaurs too, and drops them where it lets go.
do {
    var p = LevelPage.fresh() // the ground is the bottom row, 39
    for c in 10...14 { p[c, 30] = .block }
    p[12, 31] = .block
    for r in 31...38 { p[20, r] = .ladder }
    for i in 0...3 { p[30 + i, 20 + i] = .slideRight }
    p[40, 38] = .block // a wall standing on the ground
    p[40, 37] = .block
    p[50, 20] = .volcano
    func drag(_ c: Int, _ r: Int, _ c1: Int, _ r1: Int) -> LevelPage {
        var s = LevelStroke(.hand, on: p, at: c, r)
        s.move(to: c1, r1)
        return s.result()
    }
    func count(_ q: LevelPage) -> Int { q.cells.filter { $0 != .empty }.count }
    var q = drag(11, 30, 13, 25)
    check((12...16).allSatisfy { q[$0, 25] == .block } && q[14, 26] == .block && q[10, 30] == .empty && count(q) == count(p), "the hand moves a whole platform")
    q = drag(20, 35, 22, 35)
    check((31...38).allSatisfy { q[22, $0] == .ladder && q[20, $0] == .empty }, "the hand moves a whole ladder")
    q = drag(31, 21, 31, 15)
    check((0...3).allSatisfy { q[30 + $0, 14 + $0] == .slideRight } && count(q) == count(p), "the hand moves a whole slide")
    q = drag(40, 37, 45, 37)
    check(q[45, 38] == .block && q[45, 37] == .block && q[40, 38] == .empty && (0..<64).allSatisfy { q[$0, 39] == .block }, "the hand moves a wall and leaves the ground")
    check(drag(5, 39, 5, 30) == p, "the hand can't pick up the ground")
    check(drag(5, 5, 9, 9) == p, "the hand on an empty square moves nothing")
    q = drag(51, 19, 54, 25)
    check(q[53, 26] == .volcano && q[50, 20] == .empty, "the hand picks up a volcano by its slope")
    q = drag(60, 37, 30, 10)
    check(q.cells.filter { $0 == .home }.count == 1 && q[30, 11] == .home, "the hand moves the house")
    q = drag(11, 30, -40, -90)
    check((0...4).allSatisfy { q[$0, 0] == .block } && count(q) == count(p), "the hand keeps a platform on the paper")
    var s = LevelStroke(.hand, on: p, at: 11, 30)
    s.move(to: 20, 33); s.move(to: 11, 25)
    check((31...38).allSatisfy { s.result()[20, $0] == .ladder }, "a platform carried over a ladder leaves it alone")

    let w = run(pitPage, seconds: 14)
    let m = w.men.first { $0.y > 4 && $0.state != .cheer }!
    check(w.pickUp(m.x, m.y - 0.9), "the hand picks up a man")
    let held = w.men.first { $0.state == .held }!.id
    for k in 0...30 { w.carry(m.x + Double(k) * 0.15, 3.5 - Double(k) * 0.1); w.advance(1.0 / 30) }
    check(w.men.first { $0.id == held }?.state == .held, "he stays in the hand while it's holding him")
    w.letGo()
    let before = w.homeCount
    w.advance(6)
    check(w.homeCount > before && !w.men.contains { $0.id == held }, "a man lifted out of a pit walks on home")
    check(!w.pickUp(16, -3), "the hand in the empty sky picks up nobody")

    let d = LevelWorld(page: dinoPage)
    d.go()
    d.advance(0.5)
    check(d.pickUp(d.dinos[0].x, d.dinos[0].y - 1.4), "the hand picks up a dinosaur")
    d.carry(20, 1)
    d.advance(1)
    check(d.dinos[0].x == 20 && d.dinos[0].y < 3, "it stays in the hand")
    d.letGo()
    d.advance(1)
    check(abs(d.dinos[0].y - 5) < 0.01 && d.dinos[0].vy == 0, "and drops to the ground when it's let go")
    _ = d.pickUp(d.dinos[0].x, d.dinos[0].y - 1.4)
    d.stop()
    d.carry(3, 3); d.letGo(); d.advance(1)
    check(!d.busy && d.dinos.isEmpty, "Stop with a dinosaur in the hand: everyone goes away")
}

// 29. A page turned, wiped or undone under a finger: the drag is over, and can't put the old page back on the new one.
// (Until 21 Dec 2026 a hand resting on the paper while the page was turned could copy the old page over the next.)
do {
    var world = LevelPage.fresh()
    var s = LevelStroke(.block, on: world, at: 10, 20)
    world = s.draw()
    s.move(to: 14, 20)
    check(s.isOn(world), "a drag carries on while its page is there")
    world = s.draw()
    check(s.isOn(world) && world[14, 20] == .block, "and draws on it")
    var next = LevelPage.fresh()
    next[30, 10] = .spring
    check(!s.isOn(next) && !s.isOn(s.before), "a drag is over once the page is turned or undone")
}

// 30. Saving in a hurry: the last save wins, and reading waits for it.
do {
    let name = "levels-check.txt"
    var stale = 0
    for i in 0..<300 {
        Store.write(name) { "old \(i)".data(using: .utf8) }
        Store.write(name) { "new \(i)".data(using: .utf8) }
        if Store.read(name) != "new \(i)".data(using: .utf8) { stale += 1 }
    }
    try? FileManager.default.removeItem(at: Store.url(name))
    check(stale == 0, "saving in a hurry: the newest page is the one kept (\(stale) of 300 were old)")
}

// 31. A dinosaur dropped in a pool wades about and climbs out, and still doesn't walk into one by itself.
do {
    // No house: the men stay out, and so does the dinosaur.
    let p = page("""
    ........................
    ........................
    ........................
    S...............T.......
    ########~~~~############
    ########################
    """)
    let w = LevelWorld(page: p)
    w.go()
    var wet = false
    for _ in 0..<1200 { w.advance(LevelWorld.step); if w.dinos[0].y > 4.1 { wet = true } }
    check(!wet, "a dinosaur doesn't walk into a pool")
    _ = w.pickUp(w.dinos[0].x, w.dinos[0].y - 1)
    w.carry(10, 2)
    w.letGo()
    w.advance(1)
    check(w.dinos[0].y == 5, "dropped in the pool, it stands on the bottom")
    var out = false
    for _ in 0..<2400 { w.advance(LevelWorld.step); if w.dinos[0].y < 4.1 { out = true } }
    check(out, "and climbs out")
}

// 32. Pictures to look at.
for (name, p, t) in [("flat", flat, 6.0), ("ladder", ladderPage, 9.0), ("spring", springPage, 7.0), ("slide", slidePage, 5.0),
                     ("pool", poolPage, 9.0), ("trap", trapPage, 5.0), ("drop", dropPage, 4.5),
                     ("tunnel", tunnelPage, 6.5), ("shaft", shaftPage, 9.0), ("dragon", dragonPage, 8.4),
                     ("pit", pitPage, 22.0), ("volcano", volcanoPage, 9.0), ("dinosaur", dinoPage, 6.0), ("beasts", .beasts(), 9.0)] {
    picture(run(p, seconds: t), name, s: name == "beasts" ? 24 : 40)
}
// The small pieces up close: on the page at the iPad's usual zoom, twice that, and big; then their buttons.
do {
    var p = LevelPage(cols: 7, rows: 2)
    for c in 0..<7 { p[c, 1] = .block }
    p[1, 0] = .banana; p[3, 0] = .spring; p[5, 0] = .trap
    let b = Bitmap(width: 1400, height: 420, fill: nil)
    var x = 10.0
    for z in [26.0, 52.0, 100.0] {
        b.ctx.saveGState()
        b.ctx.clip(to: CGRect(x: x - 10, y: 0, width: 7 * z + 20, height: 420)) // each draw paints the whole desk
        LevelDraw.draw(b.ctx, LevelWorld(page: p), LevelDraw.View(s: z, ox: x, oy: 400 - 2 * z), size: CGSize(width: 1400, height: 420))
        b.ctx.restoreGState()
        x += 7 * z + 20
    }
    try? b.png()?.write(to: out.appendingPathComponent("pieces-close.png"))
}
// The paper at three zooms: whole page, the iPad's usual, close up (where the millimetres show).
for z in [20.0, 40.0, 80.0] {
    let b = Bitmap(width: 640, height: 420, fill: nil)
    LevelDraw.draw(b.ctx, LevelWorld(page: .fresh()), LevelDraw.View(s: z, ox: 30, oy: 30), size: CGSize(width: 640, height: 420))
    try? b.png()?.write(to: out.appendingPathComponent("paper-\(Int(z)).png"))
}
for t in [6.0, 12.0, 20.0, 30.0] { picture(run(.demo(), seconds: t), "demo-\(Int(t))s", s: 20) }
do {
    let size = 120.0
    let b = Bitmap(width: Int(size) * LevelTool.allCases.count, height: Int(size), fill: RGBA(r: 1, g: 0.99, b: 0.97))
    for (i, t) in LevelTool.allCases.enumerated() {
        b.ctx.saveGState()
        b.ctx.translateBy(x: Double(i) * size, y: 0)
        LevelDraw.icon(t, b.ctx, size: size)
        b.ctx.restoreGState()
    }
    try? b.png()?.write(to: out.appendingPathComponent("icons.png"))
}

// The new tricks frame by frame, as they happen on the page: up a shaft, through a tunnel.
func frames(_ p: LevelPage, _ name: String, from: Double, every: Double, count: Int, perRow: Int,
            c0: Int, r0: Int, cols: Int, rows: Int, s: Double) {
    let w = LevelWorld(page: p)
    w.go()
    let fw = Double(cols) * s, fh = Double(rows) * s
    let b = Bitmap(width: Int(fw) * perRow, height: Int(fh) * ((count + perRow - 1) / perRow), fill: nil)
    var t = 0.0
    for f in 0..<count {
        while t < from + Double(f) * every { w.advance(LevelWorld.step); t += LevelWorld.step }
        let x = Double(f % perRow) * fw, y = Double(f / perRow) * fh
        b.ctx.saveGState()
        b.ctx.clip(to: CGRect(x: x, y: y, width: fw, height: fh))
        LevelDraw.draw(b.ctx, w, LevelDraw.View(s: s, ox: x - Double(c0) * s, oy: y - Double(r0) * s),
                       size: CGSize(width: b.width, height: b.height))
        b.ctx.setStrokeColor(LevelDraw.color(0x7a3510)); b.ctx.stroke(CGRect(x: x, y: y, width: fw, height: fh))
        b.ctx.restoreGState()
    }
    try? b.png()?.write(to: out.appendingPathComponent(name + ".png"))
}
frames(shaftPage, "shaft-frames", from: 2.2, every: 0.12, count: 24, perRow: 8, c0: 3, r0: 0, cols: 8, rows: 7, s: 40)
frames(dragonPage, "dragon-frames", from: 2.4, every: 0.25, count: 24, perRow: 6, c0: 3, r0: 0, cols: 12, rows: 3, s: 40)
frames(tunnelPage, "tunnel-frames", from: 1.4, every: 0.35, count: 16, perRow: 4, c0: 3, r0: 0, cols: 12, rows: 4, s: 40)

// Every pose, big, to look at the men up close.
do {
    let states: [StickMan.State] = [.walk, .walk, .hop, .fall, .slip, .climb, .slide, .swim, .land, .sit, .splat, .cheer,
                                    .crawl, .crawl, .cling, .wallJump, .singed]
    let s = 90.0
    let b = Bitmap(width: Int(s * 1.6) * states.count, height: Int(s * 2.6), fill: RGBA(r: 1, g: 0.99, b: 0.97))
    var pagePoses = LevelPage(cols: states.count * 2, rows: 4)
    for c in 0..<pagePoses.cols { pagePoses[c, 3] = .block }
    for (i, st) in states.enumerated() where st == .swim { pagePoses[i * 2, 2] = .water; pagePoses[i * 2 + 1, 2] = .water }
    let w = LevelWorld(page: pagePoses)
    for (i, st) in states.enumerated() {
        var m = StickMan(id: i, pen: i, x: Double(i) * 1.6 + 0.8, y: 2.2)
        m.state = st
        m.stride = i == 1 ? 0.9 : 0.3
        m.timer = 0.1
        if st == .crawl { m.duck = 1; m.stride = i == 13 ? 0.45 : 0.1 }
        if st == .singed { m.soot = 1 }
        m.spin = 0.15
        if st == .swim { m.x = Double(i * 2) + 0.9; m.y = 2.0 + 1.25 }
        LevelDraw.man(b.ctx, m, LevelDraw.View(s: s, ox: 0, oy: 0), w)
    }
    try? b.png()?.write(to: out.appendingPathComponent("poses.png"))

    // One stride of walking and one rung of climbing, frame by frame, each frame drawn where he really is.
    let n = 10
    let wb = Bitmap(width: Int(s * 1.3) * n, height: Int(s * 5.6), fill: RGBA(r: 1, g: 0.99, b: 0.97))
    var strip = LevelPage(cols: n * 2, rows: 6)
    for c in 0..<strip.cols { strip[c, 2] = .block }
    for c in stride(from: 1, to: strip.cols, by: 2) { for r in 3...5 { strip[c, r] = .ladder } }
    let ws = LevelWorld(page: strip)
    for i in 0..<n {
        let f = Double(i) / Double(n)
        var m = StickMan(id: 0, pen: 0, x: Double(i) * 1.3 + 0.6 + f * LevelDraw.strideLength, y: 2.0)
        m.stride = f * LevelDraw.strideLength
        LevelDraw.man(wb.ctx, m, LevelDraw.View(s: s, ox: -f * LevelDraw.strideLength * s, oy: 0), ws)
        var c = StickMan(id: 0, pen: 1, x: Double(i * 2 + 1) + 0.5, y: 6.0 - f)
        c.state = .climb
        let v = LevelDraw.View(s: s, ox: Double(i) * 1.3 * s - Double(i * 2 + 1) * s + 0.15 * s, oy: (f - 0.9) * s)
        for r in 3...5 { LevelDraw.ladder(wb.ctx, i * 2 + 1, r, v) }
        LevelDraw.man(wb.ctx, c, v, ws)
    }
    wb.ctx.setStrokeColor(LevelDraw.color(0x555555)); wb.ctx.setLineWidth(2)
    wb.ctx.move(to: CGPoint(x: 0, y: 2 * s)); wb.ctx.addLine(to: CGPoint(x: Double(wb.width), y: 2 * s)); wb.ctx.strokePath()
    try? wb.png()?.write(to: out.appendingPathComponent("walk.png"))
}

// A film of the demo course, 30 frames a second (tools/levels.sh film): the whole page for a few seconds, then a
// camera that follows the men close up.
if film {
    let frames = out.appendingPathComponent("frames")
    try? FileManager.default.removeItem(at: frames)
    try? FileManager.default.createDirectory(at: frames, withIntermediateDirectories: true)
    let w = LevelWorld(page: CommandLine.arguments.contains("dragon") ? dragonPage : CommandLine.arguments.contains("beasts") ? .beasts() : .demo())
    w.go()
    let W = 1920.0, H = 1080.0
    let b = Bitmap(width: Int(W), height: Int(H), fill: nil)
    let wide = min(W / Double(w.page.cols + 2), H / Double(w.page.rows + 2))
    let close = max(64.0, wide) // a small page stays as big as it fits
    var cam = (x: Double(w.page.cols) / 2, y: Double(w.page.rows) / 2, s: wide)
    for f in 0..<(30 * 52) {
        let t = Double(f) / 30
        if !w.men.isEmpty {
            let xs = w.men.map(\.x), ys = w.men.map(\.y)
            // Follow the middle of the crowd, leaning toward the man in front.
            let tx = (xs.reduce(0, +) / Double(xs.count) + xs.max()!) / 2, ty = ys.reduce(0, +) / Double(ys.count) - 1
            let zoom = t < 5 ? wide : close
            let k = t < 5 ? 0.0 : 0.04
            cam.s += (zoom - cam.s) * 0.03
            cam.x += (tx - cam.x) * k
            cam.y += (ty - cam.y) * k
            if t < 5 { cam.x = Double(w.page.cols) / 2; cam.y = Double(w.page.rows) / 2 }
        }
        let v = LevelDraw.View(s: cam.s, ox: W / 2 - cam.x * cam.s, oy: H / 2 - cam.y * cam.s)
        LevelDraw.draw(b.ctx, w, v, size: CGSize(width: W, height: H))
        try? b.png()?.write(to: frames.appendingPathComponent(String(format: "f%05d.png", f)))
        w.advance(1.0 / 30)
        if f == 30 * 24 { w.go() }
    }
}

print(String(format: "levels: checked in %.1f s", Date().timeIntervalSince(started)))
if failures > 0 { print("\(failures) check(s) failed"); exit(1) }
print("all level checks passed; pictures in \(out.path)")
