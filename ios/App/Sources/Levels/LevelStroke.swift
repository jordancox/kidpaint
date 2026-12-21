// One finger's drag on the page, turned into pieces. Each move redraws the whole drag on the page as it was when the
// finger came down, so a slide or a ladder follows the finger and a door or spring can be dragged into place.
import Foundation

struct LevelStroke {
    let tool: LevelTool
    let before: LevelPage
    /// The square the finger came down on, and every square it has crossed since.
    let anchor: (c: Int, r: Int)
    private(set) var path: [(c: Int, r: Int)]
    /// What the hand picked up, where it was.
    private let picked: [(c: Int, r: Int)]
    /// The page as this drag last left it.
    private var drawn: LevelPage

    init(_ tool: LevelTool, on page: LevelPage, at c: Int, _ r: Int) {
        self.tool = tool
        before = page
        drawn = page
        anchor = (c, r)
        path = [(c, r)]
        picked = tool == .hand ? page.thing(at: c, r) : []
    }

    /// Where what the hand holds is now: as far from its old place as the finger has gone, but all on the paper.
    var held: [(c: Int, r: Int)] {
        guard let left = picked.map(\.c).min(), let right = picked.map(\.c).max(),
              let top = picked.map(\.r).min(), let bottom = picked.map(\.r).max() else { return [] }
        let dc = max(-left, min(before.cols - 1 - right, last.c - anchor.c))
        let dr = max(-top, min(before.rows - 1 - bottom, last.r - anchor.r))
        return picked.map { ($0.c + dc, $0.r + dr) }
    }

    var last: (c: Int, r: Int) { path[path.count - 1] }

    /// The finger moved to square (c, r): every square on the way counts, so a quick drag leaves no holes.
    mutating func move(to c: Int, _ r: Int) {
        var (x, y) = last
        while (x, y) != (c, r) {
            let dx = c - x, dy = r - y
            if abs(dx) * 2 >= abs(dy) { x += dx.signum() }
            if abs(dy) * 2 >= abs(dx) { y += dy.signum() }
            path.append((x, y))
        }
    }

    /// Is this still the page the drag is on? Not once it was turned, wiped or undone under the finger: then the drag
    /// is over, or it would put the old page back on top of the new one.
    func isOn(_ page: LevelPage) -> Bool { page == drawn }

    /// Draws the drag as it is now.
    mutating func draw() -> LevelPage {
        drawn = result()
        return drawn
    }

    /// The page with this drag drawn on it.
    func result() -> LevelPage {
        var p = before
        switch tool {
        case .block, .water:
            for q in path { p.put(tool == .block ? .block : .water, q.c, q.r) }
        case .hand:
            for q in picked { p.put(.empty, q.c, q.r) }
            for (q, to) in zip(picked, held) { p.put(before[q.c, q.r], to.c, to.r) }
        case .eraser:
            for q in path {
                let at = before.picture(over: q.c, q.r) ?? q
                p.put(.empty, at.c, at.r)
            }
        case .ladder:
            // Straight up and down from where the finger came down. Drawn up to the underside of a floor, it goes
            // through it, so the men come out on top instead of bumping their heads.
            let c = anchor.c, top = min(anchor.r, last.r), bottom = max(anchor.r, last.r)
            for r in top...bottom { p.put(.ladder, c, r) }
            if bottom > top, before[c, top - 1] == .block, before[c, top - 2] != .block, before[c, top - 3] != .block {
                p.put(.ladder, c, top - 1)
            }
        case .slide, .waterslide:
            // Down at 45 degrees from where the finger came down, as far across as the finger has gone; which way
            // it slopes follows the finger.
            let dx = last.c - anchor.c, dy = last.r - anchor.r
            let n = abs(dx)
            let across = dx >= 0 ? 1 : -1
            let down = dy == 0 ? 1 : dy.signum()
            let descendsRight = across * down > 0
            let piece: Piece = tool == .slide ? (descendsRight ? .slideRight : .slideLeft)
                                              : (descendsRight ? .wetRight : .wetLeft)
            for i in 0...n { p.put(piece, anchor.c + i * across, anchor.r + i * down) }
        case .dragon:
            // It faces the door, where the men come from. A tap on a dragon turns it round.
            let at = before[last.c, last.r]
            if path.count == 1, at.facing != 0 {
                p.put(at == .dragonLeft ? .dragonRight : .dragonLeft, last.c, last.r)
            } else {
                let door = before.find(.start)
                p.put(door.map { $0.c > last.c } ?? false ? .dragonRight : .dragonLeft, last.c, last.r)
            }
        case .spring: p.put(.spring, last.c, last.r)
        case .trap: p.put(.trap, last.c, last.r)
        case .banana: p.put(.banana, last.c, last.r)
        case .volcano: p.put(.volcano, last.c, last.r)
        case .dino: p.put(.dino, last.c, last.r)
        case .hero: p.put(.hero, last.c, last.r)
        case .start: p.put(.start, last.c, last.r)
        case .home: p.put(.home, last.c, last.r)
        }
        return p
    }
}
