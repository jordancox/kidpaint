// The level maker's page: a sheet of grid paper, one piece per square. Plain Swift, no screen, so the Mac check
// (tools/levels.sh) runs it as it is. Units are squares: x grows to the right, y grows downward, and a square (c, r)
// covers x from c to c + 1 and y from r to r + 1.
import Foundation

/// What can be drawn in a square. The characters are only how a page is saved.
enum Piece: Character, CaseIterable, Codable {
    case empty = "."
    case block = "#"
    case ladder = "H"
    /// A slide whose top is on the left, going down to the right (drawn like \).
    case slideRight = "\\"
    /// A slide whose top is on the right, going down to the left (drawn like /).
    case slideLeft = "/"
    case wetRight = "w"
    case wetLeft = "W"
    case water = "~"
    case spring = "^"
    case trap = "="
    case banana = "b"
    /// A dragon breathing fire to the left, or to the right.
    case dragonLeft = "d"
    case dragonRight = "D"
    /// A volcano: the middle of its foot. The mountain is wider than its square, and behind everything.
    case volcano = "V"
    /// Where a dinosaur sets out from.
    case dino = "T"
    /// Where the hero sets out from: the stick man with the sword and shield.
    case hero = "K"
    case start = "S"
    case home = "G"

    /// Going down this way along x (+1 right, -1 left), or 0 for a piece that isn't a slide.
    var downhill: Double {
        switch self {
        case .slideRight, .wetRight: return 1
        case .slideLeft, .wetLeft: return -1
        default: return 0
        }
    }
    var isSlide: Bool { downhill != 0 }
    /// The way a dragon breathes its fire (+1 right, -1 left), or 0 for anything else.
    var facing: Double { self == .dragonRight ? 1 : self == .dragonLeft ? -1 : 0 }
    var isWet: Bool { self == .wetRight || self == .wetLeft }
}

struct LevelPage: Equatable {
    let cols: Int, rows: Int
    var cells: [Piece]

    init(cols: Int = 64, rows: Int = 40) {
        self.cols = cols
        self.rows = rows
        cells = Array(repeating: .empty, count: cols * rows)
    }

    /// A new page: a floor along the bottom, the door the men come out of on the left and their house on the right.
    static func fresh() -> LevelPage {
        var p = LevelPage()
        for c in 0..<p.cols { p[c, p.rows - 1] = .block }
        p[3, p.rows - 2] = .start
        p[p.cols - 4, p.rows - 2] = .home
        return p
    }

    func inside(_ c: Int, _ r: Int) -> Bool { c >= 0 && c < cols && r >= 0 && r < rows }

    /// Outside the paper there is nothing, except that its bottom edge and its sides hold the men in.
    subscript(c: Int, r: Int) -> Piece {
        get { inside(c, r) ? cells[r * cols + c] : .empty }
        set { if inside(c, r) { cells[r * cols + c] = newValue } }
    }

    func find(_ p: Piece) -> (c: Int, r: Int)? {
        guard let i = cells.firstIndex(of: p) else { return nil }
        return (i % cols, i / cols)
    }

    /// Puts a piece in a square. There is one door, one house and one hero: putting one down moves it.
    mutating func put(_ p: Piece, _ c: Int, _ r: Int) {
        guard inside(c, r) else { return }
        if p == .start || p == .home || p == .hero, let old = find(p) { self[old.c, old.r] = .empty }
        self[c, r] = p
    }

    /// The piece whose picture covers an empty square: pictures bigger than their own square reach over the ones
    /// beside and above it, and the eraser should take them wherever it touches them.
    func picture(over c: Int, _ r: Int) -> (c: Int, r: Int)? {
        guard inside(c, r), self[c, r] == .empty else { return nil }
        for down in 0...2 {
            for across in [0, -1, 1, -2, 2] where inside(c + across, r + down) {
                let wide: Int // how far the picture reaches to each side, this high up
                switch self[c + across, r + down] {
                case .volcano: wide = 2 - down
                case .dino: wide = 1
                case .dragonLeft, .dragonRight, .home: wide = down < 2 ? 1 : -1
                case .start, .hero: wide = down < 2 ? 0 : -1
                default: wide = -1
                }
                if abs(across) <= wide { return (c + across, r + down) }
            }
        }
        return nil
    }

    /// What the hand picks up at square (c, r), as its squares: the whole platform, pool, ladder, slide or run of trap
    /// doors the finger is on, or the one piece whose picture it's on. The ground along the bottom stays where it is,
    /// and doesn't hold on to what stands on it.
    func thing(at c: Int, _ r: Int) -> [(c: Int, r: Int)] {
        guard let at = self[c, r] == .empty ? picture(over: c, r) : (c, r), inside(at.c, at.r) else { return [] }
        let p = self[at.c, at.r]
        let beside: [(Int, Int)]
        switch p {
        case .block, .water: beside = [(1, 0), (-1, 0), (0, 1), (0, -1)]
        case .ladder: beside = [(0, 1), (0, -1)]
        case .trap: beside = [(1, 0), (-1, 0)]
        case .slideRight, .wetRight: beside = [(1, 1), (-1, -1)]
        case .slideLeft, .wetLeft: beside = [(1, -1), (-1, 1)]
        default: beside = []
        }
        func ground(_ r: Int) -> Bool { p == .block && r == rows - 1 }
        guard !ground(at.r) else { return [] }
        var squares = [at], seen: Set<Int> = [at.r * cols + at.c], next = 0
        while next < squares.count {
            let q = squares[next]
            next += 1
            for (dc, dr) in beside {
                let n = (c: q.c + dc, r: q.r + dr)
                if inside(n.c, n.r), self[n.c, n.r] == p, !ground(n.r), seen.insert(n.r * cols + n.c).inserted { squares.append(n) }
            }
        }
        return squares
    }

    // MARK: Saving: one line of characters per row.

    var text: String {
        (0..<rows).map { r in String(cells[(r * cols)..<((r + 1) * cols)].map(\.rawValue)) }.joined(separator: "\n")
    }

    init?(text: String) {
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init).filter { !$0.isEmpty }
        guard let w = lines.first?.count, w > 0, lines.allSatisfy({ $0.count == w }) else { return nil }
        self.init(cols: w, rows: lines.count)
        for (r, line) in lines.enumerated() {
            for (c, ch) in line.enumerated() { self[c, r] = Piece(rawValue: ch) ?? .empty }
        }
    }
}
