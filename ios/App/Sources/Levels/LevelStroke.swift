// One finger's drag on the page, turned into pieces. Each move redraws the whole drag on the page as it was when the
// finger came down, so a slide or a ladder follows the finger and a door or spring can be dragged into place.
import Foundation

struct LevelStroke {
    let tool: LevelTool
    let before: LevelPage
    /// The square the finger came down on, and every square it has crossed since.
    let anchor: (c: Int, r: Int)
    private(set) var path: [(c: Int, r: Int)]

    init(_ tool: LevelTool, on page: LevelPage, at c: Int, _ r: Int) {
        self.tool = tool
        before = page
        anchor = (c, r)
        path = [(c, r)]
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

    /// The page with this drag drawn on it.
    func result() -> LevelPage {
        var p = before
        switch tool {
        case .block, .water, .eraser:
            let piece: Piece = tool == .block ? .block : tool == .water ? .water : .empty
            for q in path { p.put(piece, q.c, q.r) }
        case .ladder:
            // Straight up and down from where the finger came down.
            let r1 = last.r
            for r in min(anchor.r, r1)...max(anchor.r, r1) { p.put(.ladder, anchor.c, r) }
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
        case .spring, .trap, .banana, .start, .home:
            let piece: Piece = [.spring: .spring, .trap: .trap, .banana: .banana, .start: .start, .home: .home][tool]!
            p.put(piece, last.c, last.r)
        }
        return p
    }
}
