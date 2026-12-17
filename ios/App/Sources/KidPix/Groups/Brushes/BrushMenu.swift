// js/submenus/brush.js: the Wacky Brush's row of choices. (Each handler's cursor change is dropped: the iPad shows
// no cursor. Drippy Paint, Alphabet Line, Caterpillars and Roll The Dice are commented out in Kid Pix; left out.)
extension KP.Submenu {
    static var wackybrush: [MenuItem] {
        var items: [MenuItem] = []
        items.append(MenuItem(name: "Leaky Pen", icon: .img("img/tool-menu-wacky-brush-70.png")) { _ in
            KP.Current.tool = KP.Tools.AnimBrush
            KP.Tools.AnimBrush.reset()
            KP.Tools.AnimBrush.texture = { _, distancePrev in
                KP.Sounds.brushleakypen() // sound
                return KP.Brushes.LeakyPen(KP.Current.color, distancePrev)
            }
        })
        items.append(MenuItem(name: "Zig Zag", icon: .img("img/tool-menu-wacky-brush-71.png")) { _ in
            KP.Current.tool = KP.Tools.Scribble
        })
        items.append(MenuItem(name: "Dots", icon: .img("img/tool-menu-wacky-brush-72.png")) { _ in
            KP.Current.tool = KP.Tools.PlainBrush
            KP.Tools.PlainBrush.reset()
            KP.Tools.PlainBrush.soundduring = KP.Sounds.brushdots
            KP.Tools.PlainBrush.texture = { _, _ in
                KP.Tools.PlainBrush.spacing = 22 * KP.Current.scaling
                return KP.Current.modifiedMeta ? KP.Brushes.RCircles() : KP.Brushes.Circles(KP.Current.color)
            }
        })
        items.append(MenuItem(name: "Bubbly", icon: .img("img/tool-menu-wacky-brush-73.png")) { _ in
            KP.Current.tool = KP.Tools.AnimBrush
            KP.Tools.AnimBrush.reset()
            KP.Tools.AnimBrush.texture = { _, _ in
                KP.Sounds.brushbubbly()
                return KP.Brushes.Bubbles(KP.Current.color)
            }
        })
        items.append(MenuItem(name: "Pies", icon: .img("img/tool-menu-wacky-brush-74.png")) { _ in
            KP.Current.tool = KP.Tools.PlainBrush
            KP.Tools.PlainBrush.reset()
            KP.Tools.PlainBrush.soundduring = KP.Sounds.brushpies
            KP.Tools.PlainBrush.texture = { _, _ in
                KP.Tools.PlainBrush.spacing = 40 * KP.Current.scaling
                return KP.Brushes.Pies(KP.Current.color)
            }
        })
        items.append(MenuItem(name: "Echoes", icon: .img("img/tool-menu-wacky-brush-75.png")) { _ in
            KP.Current.tool = KP.Tools.PlainBrush
            KP.Tools.PlainBrush.reset()
            KP.Tools.PlainBrush.soundduring = KP.Sounds.brushecho
            KP.Tools.PlainBrush.spacing = 1
            KP.Tools.PlainBrush.texture = { step, _ in
                KP.Brushes.Concentric(KP.Current.color, step)
            }
        })
        items.append(MenuItem(name: "Northern Lights", icon: .img("img/tool-menu-wacky-brush-76.png")) { _ in
            KP.Current.tool = KP.Tools.Contours
        })
        items.append(MenuItem(name: "Fuzzer", icon: .img("img/tool-menu-wacky-brush-77.png")) { _ in
            KP.Current.tool = KP.Tools.Fuzzer
        })
        items.append(MenuItem(name: "Magnifying Glass", icon: .img("img/tool-menu-wacky-brush-78.png")) { _ in
            KP.Current.tool = KP.Tools.Magnify
        })
        items.append(MenuItem(name: "Spray Paint", icon: .img("img/tool-menu-wacky-brush-79.png")) { long in
            KP.Tools.SpritePlacer.image = KP.Textures.SprayPaint2(KP.Current.color)
            KP.Tools.SpritePlacer.soundBefore = {}
            KP.Tools.SpritePlacer.soundDuring = {
                KP.Sounds.brushspraypaint()
            }
            KP.Current.tool = KP.Tools.SpritePlacer
            if long { // (e.ctrlKey: a long press on the iPad)
                show_generic_submenu("spray")
            }
        })
        items.append(MenuItem(name: "Pine Needles", icon: .img("img/tool-menu-wacky-brush-80.png")) { _ in
            KP.Current.tool = KP.Tools.Pines
        })
        items.append(MenuItem(name: "3-D", icon: .img("img/tool-menu-wacky-brush-81.png")) { _ in
            KP.Current.tool = KP.Tools.ThreeDBrush
        })
        items.append(MenuItem(name: "Kaliediscope", icon: .img("img/tool-menu-wacky-brush-82.png")) { _ in
            KP.Current.tool = KP.Tools.Kaleidoscope
        })
        items.append(MenuItem(name: "Connect The Dots", icon: .img("img/tool-menu-wacky-brush-84.png")) { _ in
            KP.Current.tool = KP.Tools.PlainBrush
            KP.Tools.PlainBrush.reset()
            KP.Tools.PlainBrush.spacing = 25
            KP.Tools.PlainBrush.soundduring = KP.Sounds.brushtwirly
            KP.Tools.PlainBrush.texture = { _, pstep in
                KP.Brushes.ConnectTheDots(KP.Current.modifiedMeta ? KP.Colors.nextColor() : KP.Current.color, pstep)
            }
        })
        items.append(MenuItem(name: "Swirl", icon: .img("img/tool-menu-wacky-brush-86.png")) { _ in
            KP.Current.tool = KP.Tools.PlainBrush
            KP.Tools.PlainBrush.reset()
            KP.Tools.PlainBrush.spacing = 1
            KP.Tools.PlainBrush.soundduring = KP.Sounds.brushtwirly
            KP.Tools.PlainBrush.texture = { step, _ in
                KP.Brushes.Twirly(KP.Current.modifiedMeta ? KP.Colors.nextColor() : KP.Current.color, step)
            }
        })
        items.append(MenuItem(name: "Rotating Dots", icon: .img("img/br12.png")) { _ in
            KP.Current.tool = KP.Tools.PlainBrush
            KP.Tools.PlainBrush.reset()
            KP.Tools.PlainBrush.soundduring = KP.Sounds.brushrollingdots
            KP.Tools.PlainBrush.spacing = 1
            KP.Tools.PlainBrush.texture = { step, _ in
                let color = KP.Current.modifiedMeta ? KP.Colors.nextColor() : KP.Current.color
                return KP.Current.modifiedCtrl ? KP.Brushes.RotatingPentagon(color, step) : KP.Brushes.FollowingSine(color, step)
            }
        })
        items.append(MenuItem(name: "Inverter", icon: .img("img/tool-menu-wacky-brush-87.png")) { _ in
            KP.Current.tool = KP.Tools.Inverter
        })
        items.append(MenuItem(name: "Geometry", icon: .img("img/tool-menu-wacky-brush-88.png")) { _ in
            KP.Current.tool = KP.Tools.Guilloche
        })
        items.append(MenuItem(name: "XY to XY", icon: .img("img/br16.png")) { _ in
            KP.Current.tool = KP.Tools.Astroid
        })
        items.append(MenuItem(name: "Tree", icon: .img("img/tool-menu-wacky-brush-89.png")) { _ in
            KP.Current.tool = KP.Tools.Tree
        })
        items.append(MenuItem(name: "Splatter Paint", icon: .img("img/tool-menu-wacky-brush-91.png")) { _ in
            KP.Current.tool = KP.Tools.AnimBrush
            KP.Tools.AnimBrush.reset()
            KP.Tools.AnimBrush.animInterval = 100
            KP.Tools.AnimBrush.texture = { _, _ in
                KP.Sounds.brushbubbly()
                return KP.Current.modifiedMeta ? KP.Brushes.Triangles() : KP.Brushes.Splatters()
            }
        })
        items.append(MenuItem(name: "Starburst", icon: .img("img/br-starburst.png")) { _ in
            KP.Tools.Line.size = KP.Current.modified ? 3 : 2
            KP.Tools.Line.stomp = false
            KP.Tools.Line.texture = {
                KP.Textures.Solid(KP.Current.color)
            }
            KP.Current.tool = KP.Tools.Line
        })
        items.append(MenuItem(name: "The Looper", icon: .img("img/tool-menu-wacky-brush-92.png")) { _ in
            KP.Current.tool = KP.Tools.Looper
        })
        items.append(printsItem("A Galaxy of Stars", "img/tool-menu-wacky-brush-94.png", 2, KP.Sounds.brushstars))
        items.append(printsItem("Lots of Hugs and Xs", "img/tool-menu-wacky-brush-95.png", 1, KP.Sounds.brushxos))
        items.append(printsItem("A Full Deck of Cards", "img/tool-menu-wacky-brush-96.png", 3, KP.Sounds.brushcards))
        items.append(printsItem("Shapes and More Shapes", "img/tool-menu-wacky-brush-97.png", 4, KP.Sounds.brushshapes))
        items.append(MenuItem(name: "Paw Prints", icon: .emoji("🐾")) { _ in
            KP.Current.tool = KP.Tools.Brush
            KP.Tools.Brush.reset()
            KP.Tools.Brush.soundduring = KP.Sounds.brushprints
            KP.Tools.Brush.texture = { angle in
                KP.Builders.Prints(KP.Current.color, KP.Current.modifiedMeta ? "👣" : "🐾", angle).brush
            }
        })
        return items
    }

    /// The four choices that print the next symbol from a page of wingdings every 36 pixels. (Four handlers the
    /// same but for the page and the sound in the JavaScript.)
    private static func printsItem(_ name: String, _ img: String, _ page: Int, _ sound: @escaping () -> Void) -> MenuItem {
        MenuItem(name: name, icon: .img(img)) { _ in
            KP.Current.tool = KP.Tools.PlainBrush
            KP.Tools.PlainBrush.reset()
            KP.Tools.PlainBrush.spacing = 36
            KP.Tools.PlainBrush.soundduring = sound
            KP.Tools.PlainBrush.texture = { _, _ in
                KP.Builders.Prints(KP.Current.color, KP.Alphabet.nextWingding(page))
            }
        }
    }
}
