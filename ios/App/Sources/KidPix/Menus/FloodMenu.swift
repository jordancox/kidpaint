// js/submenus/flood.js
extension KP.Submenu {
    static var flood: [MenuItem] {
        var items: [MenuItem] = []
        for t in KP.Textures.menuList {
            items.append(MenuItem(name: t.name, icon: .js({ makeIcon(t.texture) })) { _ in
                KP.Tools.Flood.gcop = "destination-in"
                KP.Tools.Flood.texture = { _ in t.texture(KP.Current.color) }
            })
        }
        items.append(MenuItem(name: "Texture ?", icon: .img("img/tool-unknown.png")) { _ in
            KP.Tools.Flood.gcop = "source-atop"
            KP.Tools.Flood.texture = { _ in
                KP.Textures.RainbowGrad(Ev(type: "", _x: 0, _y: 0), Ev(type: "", _x: 0, _y: Double(KP.Display.main_canvas.height)))
            }
        })
        return items
    }
}
