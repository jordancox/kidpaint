// js/submenus/eraser.js: the Eraser's row of choices. (The Eraser main button is KP.MainBar.press(.eraser).)
// (The cursor changes are left out: the iPad has no cursor. Drop Out and Sweep are commented out in Kid Pix too.)
extension KP.Submenu {
    static var eraser: [MenuItem] {
        [
            // (The name's spelling is Kid Pix's own.)
            MenuItem(name: "Eraser Squre 20", icon: .img("img/tool-submenu-eraser-178.png")) { _ in
                KP.Tools.Eraser.size = 20
                KP.Tools.Eraser.isSquareEraser = true
                KP.Current.tool = KP.Tools.Eraser
            },
            MenuItem(name: "Eraser Circle 15", icon: .img("img/tool-submenu-eraser-179.png")) { _ in
                KP.Tools.Eraser.size = 10
                KP.Tools.Eraser.isSquareEraser = false
                KP.Current.tool = KP.Tools.Eraser
            },
            MenuItem(name: "Eraser", icon: .img("img/tool-submenu-eraser-180.png")) { _ in
                KP.Tools.Eraser.size = 10
                KP.Tools.Eraser.isSquareEraser = true
                KP.Current.tool = KP.Tools.Eraser
            },
            MenuItem(name: "Eraser", icon: .img("img/tool-submenu-eraser-181.png")) { _ in
                KP.Tools.Eraser.size = 2
                KP.Tools.Eraser.isSquareEraser = true
                KP.Current.tool = KP.Tools.Eraser
            },
            MenuItem(name: "Firecracker", icon: .img("img/tool-submenu-eraser-182.png")) { _ in
                KP.Current.tool = KP.Tools.Tnt
            },
            MenuItem(name: "Hidden Pictures", icon: .img("img/tool-submenu-eraser-183.png")) { _ in
                KP.Tools.EraserHiddenPicture.reset()
                KP.Current.tool = KP.Tools.EraserHiddenPicture
            },
            MenuItem(name: "White Circles", icon: .img("img/tool-submenu-eraser-184.png")) { _ in
                KP.Tools.EraserWhiteCircles.reset()
                KP.Current.tool = KP.Tools.EraserWhiteCircles
            },
            MenuItem(name: "Slip-Sliding Away", icon: .img("img/tool-submenu-eraser-185.png")) { _ in
                KP.Current.tool = KP.Tools.Doorbell
            },
            MenuItem(name: "#$%!*!!", icon: .img("img/tool-submenu-eraser-186.png")) { _ in
                KP.Current.tool = KP.Tools.EraserLetters
            },
            MenuItem(name: "Fade Away", icon: .img("img/tool-submenu-eraser-187.png")) { _ in
                KP.Current.tool = KP.Tools.EraserFadeAway
            },
            // Not built in Kid Pix either: the eraser as it was, and the "unimplemented" chord.
            MenuItem(name: "Black Hole", icon: .img("img/tool-submenu-eraser-189.png")) { _ in
                KP.Current.tool = KP.Tools.Eraser
                KP.Sounds.unimpl()
            },
            MenuItem(name: "Count Down", icon: .img("img/tool-submenu-eraser-190.png")) { _ in
                KP.Current.tool = KP.Tools.Eraser
                KP.Sounds.unimpl()
            },
        ]
    }
}
