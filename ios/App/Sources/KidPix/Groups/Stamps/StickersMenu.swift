// js/submenus/stickers.js: six big Kid Pix stickers (the Rubber Stamps' row with the Ctrl switch on), put down by the
// placer at their own size. (The JavaScript writes the six out in full; they differ only in their number.)
extension KP.Submenu {
    static var stickers: [MenuItem] {
        (1...6).map { n in
            MenuItem(name: "Kid Pix Sticker \(n)", icon: .img("img/kp-sticker-\(n).png")) { _ in
                // (The web loads the picture first and does this when it has loaded; here it is read at once.)
                let img = KPImage.named("img/kp-sticker-\(n).png")
                KP.Tools.Placer.image = img
                KP.Tools.Placer.size = (width: Double(img.width), height: Double(img.height))
                KP.Current.tool = KP.Tools.Placer
            }
        }
    }
}
