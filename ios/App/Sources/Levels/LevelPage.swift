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

    /// Puts a piece in a square. There is one door and one house: putting one down moves it.
    mutating func put(_ p: Piece, _ c: Int, _ r: Int) {
        guard inside(c, r) else { return }
        if p == .start || p == .home, let old = find(p) { self[old.c, old.r] = .empty }
        self[c, r] = p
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
