// js/submenus/spray.js: the spray can's six nozzles, shown by a long press on Spray Paint in the Wacky Brush's row.
extension KP.Submenu {
    static var spray: [MenuItem] {
        var items: [MenuItem] = []
        items.append(MenuItem(name: "Spray Paint 2", icon: .js({ KP.Textures.SprayPaint2().cgImage })) { _ in
            KP.Tools.SpritePlacer.image = KP.Textures.SprayPaint2(KP.Current.color)
            KP.Tools.SpritePlacer.soundBefore = {}
            KP.Tools.SpritePlacer.soundDuring = {}
            KP.Current.tool = KP.Tools.SpritePlacer
        })
        // (Nozzles 3 to 7 leave the sounds as they were, as in Kid Pix.)
        let others: [(String, (String?) -> Canvas2D)] = [
            ("Spray Paint 3", KP.Textures.SprayPaint3), ("Spray Paint 4", KP.Textures.SprayPaint4),
            ("Spray Paint 5", KP.Textures.SprayPaint5), ("Spray Paint 6", KP.Textures.SprayPaint6),
            ("Spray Paint 7", KP.Textures.SprayPaint7),
        ]
        for (name, texture) in others {
            items.append(MenuItem(name: name, icon: .js({ texture(nil).cgImage })) { _ in
                KP.Tools.SpritePlacer.image = texture(KP.Current.color)
                KP.Current.tool = KP.Tools.SpritePlacer
            })
        }
        items.append(.spacer)
        return items
    }
}
