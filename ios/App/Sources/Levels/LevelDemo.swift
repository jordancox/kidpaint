// A course that uses most of the pieces: for the screenshots, the toy's card on the first screen and the Mac check.
import Foundation

extension LevelPage {
    /// The beasts and the hero, for the screenshots and the checks.
    static func beasts() -> LevelPage {
        var p = LevelPage.fresh()
        p[12, 38] = .hero
        p[24, 38] = .dino
        p[38, 38] = .volcano
        p[51, 38] = .dragonLeft
        for c in 18...34 { p[c, 30] = .block }
        for r in 30...37 { p[17, r] = .ladder }
        p[28, 29] = .dino
        return p
    }

    static func demo() -> LevelPage {
        var p = LevelPage.fresh()
        func run(_ r: Int, _ c0: Int, _ c1: Int, _ piece: Piece = .block) { for c in c0...c1 { p[c, r] = piece } }
        if let s = p.find(.start) { p[s.c, s.r] = .empty }
        if let h = p.find(.home) { p[h.c, h.r] = .empty }

        run(16, 0, 9)                                       // the door's ledge
        p[2, 15] = .start
        run(14, 4, 7)                                       // a roof too low to stand under: they crawl
        for i in 0..<6 { p[10 + i, 16 + i] = .slideRight }  // a slide down
        run(22, 16, 27); run(22, 29, 33)                    // a gap of one square at 28
        p[20, 21] = .banana
        p[24, 21] = .block                                  // a step
        p[25, 22] = .empty; p[26, 22] = .empty              // then a narrow pit: in they fall, and up the walls
        for r in 23...24 { p[24, r] = .block; p[27, r] = .block }
        run(25, 24, 27)
        p[33, 21] = .spring                                 // up to the next ledge
        run(17, 36, 46)
        for r in 9...16 { p[45, r] = .ladder }              // a ladder up
        run(9, 46, 50)
        for i in 0..<5 { p[51 + i, 9 + i] = .wetRight }     // a waterslide into a pool
        run(12, 56, 60, .water); run(13, 56, 60, .water)
        run(14, 55, 63)
        for r in 12...13 { run(r, 61, 63) }
        p[62, 11] = .home
        return p
    }
}
