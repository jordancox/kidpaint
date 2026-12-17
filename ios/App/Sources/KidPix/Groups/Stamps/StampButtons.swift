// The Rubber Stamps and Text (alphabet) buttons, from js/init/kiddopaint.js: the rest of init_tool_bar's listeners for
// #stamp and #alphabet (KP.MainBar.press plays the click first, and for the stamp calls reset_ranges), the #alnext
// arrow, init_alphabet_bar, and the letter buttons' listener from init_alphabet_subtoolbar. The iPad screen calls the
// alphabet ones. (The canvas cursor changes are dropped: there is no cursor on the iPad. The Moving Van's button is
// in KP.MainBar.press.)

extension KP.Alphabet {
    /// The letters on the alphabet row's 26 buttons (#xal0…#xal25), as init_alphabet_bar last wrote them.
    nonisolated(unsafe) static var bar: [String] = []
}

/// init_alphabet_bar('character' + page): fills the letter row with a page of the alphabet and readies its first
/// letter. Returns the letters.
@discardableResult
func init_alphabet_bar(_ page: Int) -> [String] {
    let alphabettoolbar = KP.Alphabet.english.letters(page)
    KP.Tools.Stamp.stamp = alphabettoolbar[0]
    KP.Alphabet.bar = alphabettoolbar
    return alphabettoolbar
}

/// #stamp, after its click and reset_ranges: with the Ctrl switch on it shows the stickers (the tool stays as it was
/// until one is picked); otherwise the stamp sheets' row, with its first stamp picked.
func stampButton() {
    if KP.Current.modifiedCtrl {
        show_generic_submenu("stickers")
    } else {
        init_sprites_submenu() // automatically does for current page
        show_generic_submenu("sprites")
        KP.Tools.Stamp.useColor = false
        KP.Submenu.sprites[0].handler(false)
    }
}

/// #alphabet, after its click: shows the letter row and stamps letters in the current colour.
func alphabetButton() {
    init_alphabet_bar(KP.Alphabet.page)
    // show_sub_toolbar('alphabettoolbar'), written out (show_sub_toolbar itself is in Groups/Main/MainBar.swift):
    reset_ranges()
    KP.Submenu.shown = "alphabettoolbar"
    KP.Submenu.onChange?()
    KP.Tools.Stamp.useColor = true
    KP.Current.tool = KP.Tools.Stamp
    KP.Stamps.currentFace = KP.Alphabet.english.face
}

/// What the letter row shows: the buttons' letters.
func alphabetLetters() -> [String] { KP.Alphabet.bar }

/// #alnext, the arrow at the end of the letter row: the other page (letters, then numbers and signs), its first ready
/// to stamp. Returns the letters.
@discardableResult
func alphabetNextPage() -> [String] {
    KP.Sounds.submenuoption()
    KP.Alphabet.nextPage()
    return init_alphabet_bar(KP.Alphabet.page)
}

/// #xal0…#xal25: a letter on the row. Picks it and says it out loud (letters and numbers have voices; it has no click).
/// (On the web a click on the button's edge, outside the letter, picked nothing: stamp became null. Not carried over.)
func alphabetLetterTap(_ letter: String) {
    reset_ranges()
    KP.Tools.Stamp.stamp = letter
    KP.Sounds.Library.playKey(KP.Tools.Stamp.stamp)
}
