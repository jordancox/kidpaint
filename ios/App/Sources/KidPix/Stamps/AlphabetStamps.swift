// js/stamps/alphabet.js: the letters and symbols the alphabet stamps and some Wacky Brushes print.
extension KP.Alphabet {
    struct Set {
        let face: String
        let pages: Int
        /// character1, character2…: one list of letters per page.
        let characters: [[String]]
        func letters(_ page: Int) -> [String] { characters[page - 1] }
    }

    static let english = Set(face: "sans-serif", pages: 2, characters: [
        ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "O", "P", "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z"],
        ["!", "?", "0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "+", "-", "<", ">", "$", "%", "^", "&", "@", "*", "(", ")", "~", "|"],
    ])

    static let wingdings = Set(face: "sans-serif", pages: 4, characters: [
        ["✗", "◎", "✘", "❍", "✖︎", "⚬", "✕", "✧"],
        ["❖", "◎", "◉", "⦿", "✢", "✣", "✤", "✥", "✦", "✧", "★", "☆", "✯", "✩", "✪", "✫", "✬", "✭", "✮", "✶", "✷", "✵", "✸",
         "✹", "✺", "❊", "✻", "✽", "✼", "❉", "✱", "✲", "✾", "❃", "❋", "✳", "✴", "❇", "❈", "※", "❅", "❆", "❄", "✿", "❀", "❁",
         "❂", "☙", "❧", "❦"],
        ["♠", "♣", "♥", "♦"],
        ["◭", "⧑", "◮", "⧒", "⧖", "◹", "⬣", "◩", "◁", "⊙", "⊖", "▩", "◵", "⬕", "◫", "⬔", "⋄", "◔", "◱", "▹", "◯", "⦶", "❏",
         "◷", "⬘", "⊘", "⊚", "⧨", "◀", "❐", "◰", "⬖", "⊿", "⦿", "△", "◊", "⧋", "◈", "◺", "⧊", "◿", "◶", "◸", "▪", "◎", "⬚",
         "⟁", "◤", "▵", "▨", "▷", "◓", "◇", "⬠", "◅", "▴", "▸", "◂", "◃", "◉", "◨", "◪", "⬙", "⬡", "◬", "⬒", "∆", "⌔", "⊝",
         "▣", "◣", "❍", "◒", "◥", "▰", "⊜", "◳", "▻", "⎔", "◴", "⦸", "⬢", "∇", "⬗", "▼", "▾", "◆", "⬓", "⧩", "⧫", "◧", "◕",
         "▧", "⊠", "❑", "⊛", "⧗", "◐", "▦", "❒", "◢", "⦾", "▿", "◑", "⟐", "▶", "▤", "▲", "◲", "⧓", "◼", "▥", "▽"],
    ])

    nonisolated(unsafe) static var page = 1

    static func nextPage() {
        page += 1
        if page > english.pages {
            page = 1
        }
    }

    nonisolated(unsafe) private static var wingdingIdx = 0

    /// The next symbol from a page of wingdings. One counter for all pages, as in Kid Pix.
    static func nextWingding(_ page: Int) -> String {
        let letters = wingdings.letters(page)
        if wingdingIdx >= letters.count {
            wingdingIdx = 0
        }
        let ret = letters[wingdingIdx]
        wingdingIdx += 1
        return ret
    }
}
