// js/submenus/sprites.js: the Rubber Stamps' row. Ten sheets of 32-pixel pictures, 14 to a row and 8 rows to a sheet;
// the row of choices shows one row of one sheet, with arrows for the next row and the next sheet (a long press goes
// back, as a right click did). A picked stamp is put down twice its size by the sprite placer.
extension KP.Sprite {
    nonisolated(unsafe) static var sheetPage = 0
    static let sheets = [
        "img/kidpix-spritesheet-0.png",
        "img/kidpix-spritesheet-0b.png",
        "img/kidpix-spritesheet-1.png",
        "img/kidpix-spritesheet-2.png",
        "img/kidpix-spritesheet-3.png",
        "img/kidpix-spritesheet-4.png",
        "img/kidpix-spritesheet-5.png",
        "img/kidpix-spritesheet-6.png",
        "img/kidpix-spritesheet-7.png",
        "img/kidpix-spritesheet-8.png",
    ]
    // KP.Sprite.page, the row shown, is in KP.swift (init_kiddo_defaults resets it).

    static func nextSprite() {
        let maxrow = sheets.count - 1
        sheetPage += 1
        if sheetPage > maxrow {
            sheetPage = 0
        }
    }

    static func prevSprite() {
        let maxrow = sheets.count - 1
        sheetPage -= 1
        if sheetPage < 0 {
            sheetPage = maxrow
        }
    }

    static func nextPage() {
        let maxrow = 7
        page += 1
        if page > maxrow {
            page = 0
        }
    }

    static func prevPage() {
        let maxrow = 7
        page -= 1
        if page < 0 {
            page = maxrow
        }
    }
}

extension KP.Submenu {
    /// Empty until init_sprites_submenu builds it, as in the JavaScript.
    nonisolated(unsafe) static var sprites: [MenuItem] = []
}

func init_sprites_submenu() {
    let sheet = KP.Sprite.sheets[KP.Sprite.sheetPage]
    let maxcols = 14

    let row = KP.Sprite.page

    KP.Submenu.sprites = []

    for j in 0..<maxcols {
        let individualSprite = MenuItem(name: "Sprite", icon: .sprite(sheet: sheet, col: j, row: row)) { _ in
            // (The web loads the sheet first and does this when it has loaded; here the sheet is read at once.)
            let img = KPImage.named(sheet)
            KP.Tools.SpritePlacer.image = scaleImageDataCanvasAPIPixelated(extractSprite(img, 32, j, row, 0), 2)
            KP.Tools.SpritePlacer.soundBefore = {
                KP.Sounds.stamp()
            }
            KP.Tools.SpritePlacer.soundDuring = {}
            KP.Current.tool = KP.Tools.SpritePlacer
        }

        KP.Submenu.sprites.append(individualSprite)
    }

    KP.Submenu.sprites.append(MenuItem(name: "Next Page", icon: .emoji("↪")) { long in
        long ? KP.Sprite.prevPage() : KP.Sprite.nextPage()
        init_sprites_submenu()
        show_generic_submenu("sprites")
    })

    KP.Submenu.sprites.append(MenuItem(name: "Next Stamp Pack", icon: .emoji("➡️")) { long in
        long ? KP.Sprite.prevSprite() : KP.Sprite.nextSprite()
        init_sprites_submenu()
        show_generic_submenu("sprites")
    })
}
