// js/submenus/pencil.js
extension KP.Submenu {
    static var pencil: [MenuItem] {
        var items: [MenuItem] = []
        // The names are Kid Pix's, which don't all match the sizes they set.
        let names = ["Size 1", "Size 5", "Size 10", "Size 25", "Size 100", "Size 100"]
        for (i, size) in [1.0, 5, 9, 13, 17, 25].enumerated() {
            items.append(MenuItem(name: names[i], icon: .img("img/tool-submenu-pencil-size-\(i + 1).png")) { _ in
                KP.Tools.Pencil.size = size
            })
        }
        items.append(.spacer)
        for t in KP.Textures.menuList {
            items.append(MenuItem(name: t.name, icon: .js({ makeIcon(t.texture) })) { _ in
                KP.Tools.Pencil.texture = { color in t.texture(color) }
            })
        }
        items.append(MenuItem(name: "Rainbow", icon: .img("img/tool-unknown.png")) { _ in
            var hue = 0.0
            KP.Tools.Pencil.texture = { _ in
                if KP.Current.modifiedMeta {
                    return KP.Textures.Rainbow()
                } else if KP.Current.modifiedAlt {
                    return KP.Textures.RSolid()
                } else {
                    hue += 1
                    if hue >= 360 { hue = 0 }
                    return .css(KP.Textures.HueSolid(hue))
                }
            }
        })
        return items
    }
}
