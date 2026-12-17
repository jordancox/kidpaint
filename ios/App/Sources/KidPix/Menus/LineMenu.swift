// js/submenus/line.js
extension KP.Submenu {
    static var line: [MenuItem] {
        var items: [MenuItem] = []
        for (i, size) in [1.0, 5, 9, 13, 17, 25].enumerated() {
            items.append(MenuItem(name: "Size \(Int(size))", icon: .img("img/pw\(i + 1).png")) { _ in
                KP.Tools.Line.size = size
            })
        }
        items.append(.spacer)
        for t in KP.Textures.menuList {
            items.append(MenuItem(name: t.name, icon: .js({ makeIcon(t.texture) })) { _ in
                KP.Tools.Line.stomp = true
                KP.Tools.Line.texture = { t.texture(KP.Current.color) }
            })
        }
        items.append(MenuItem(name: "Rainbow", icon: .img("img/tool-unknown.png")) { _ in
            KP.Tools.Line.stomp = false
            KP.Tools.Line.texture = { KP.Textures.RSolid() }
        })
        return items
    }
}
