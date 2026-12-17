// js/submenus/truck.js: the Moving Van's row: how big a box it picks up (half its length and width; the box is twice
// each). The last choice was never made; it plays Kid Pix's "not yet" chord. (Every name after the first is "Truck 2"
// in the JavaScript; kept.)
extension KP.Submenu {
    static var truck: [MenuItem] {
        let boxes: [(name: String, img: Int, length: Double, width: Double)] = [
            ("Truck 1", 192, 50, 50),
            ("Truck 2", 193, 25, 25),
            ("Truck 2", 194, 10, 10),
            ("Truck 2", 195, 5, 5),
            ("Truck 2", 196, 1, 1),
            ("Truck 2", 197, 50, 25),
            ("Truck 2", 198, 25, 10),
            ("Truck 2", 199, 10, 5),
            ("Truck 2", 200, 5, 2),
            ("Truck 2", 201, 25, 50),
            ("Truck 2", 202, 10, 25),
            ("Truck 2", 203, 5, 10),
            ("Truck 2", 204, 2, 5),
        ]
        var items = boxes.map { b in
            MenuItem(name: b.name, icon: .img("img/tool-submenu-truck-\(b.img).png")) { _ in
                KP.Tools.Cut.length = b.length
                KP.Tools.Cut.width = b.width
            }
        }
        items.append(MenuItem(name: "Truck 2", icon: .img("img/tool-submenu-truck-205.png")) { _ in
            KP.Sounds.unimpl()
        })
        return items
    }
}
