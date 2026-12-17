// js/submenus/square.js and js/submenus/circle.js (the same menu; the circle's samples are round).
extension KP.Submenu {
    static var square: [MenuItem] {
        shapeMenu(icon: { t in makeIcon(t) }) { texture in KP.Tools.Square.texture = texture }
    }

    static var circle: [MenuItem] {
        shapeMenu(icon: { t in makeCircleIcon { t(nil) } }) { texture in KP.Tools.Circle.texture = texture }
    }

    private static func shapeMenu(icon: @escaping (@escaping (String?) -> Style) -> CGImage?,
                                  set: @escaping (@escaping (Ev?, Ev?) -> Style) -> Void) -> [MenuItem] {
        var items: [MenuItem] = []
        let list = [(name: "None", texture: KP.Textures.None)] + KP.Textures.menuList
        for t in list {
            items.append(MenuItem(name: t.name, icon: .js({ icon(t.texture) })) { _ in
                set { _, _ in t.texture(KP.Current.color) }
            })
        }
        items.append(MenuItem(name: "Texture ?", icon: .img("img/tool-unknown.png")) { _ in
            set { start, end in KP.Textures.RainbowGrad(start, end) }
        })
        return items
    }
}

import CoreGraphics
