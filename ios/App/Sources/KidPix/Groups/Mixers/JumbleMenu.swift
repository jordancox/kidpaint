// js/submenus/jumble.js: the Electric Mixer's row of choices. (The canvas cursor changes are left out: no cursor on
// the iPad.)
extension KP.Submenu {
    static var jumble: [MenuItem] {
        [
            MenuItem(name: "Invert", icon: .img("img/tool-submenu-wacky-mixer-164.png")) { _ in
                KP.Current.tool = KP.Tools.ElectricMixerInvert
            },
            MenuItem(name: "Raindrops", icon: .img("img/tool-submenu-wacky-mixer-165.png")) { _ in
                KP.Current.tool = KP.Tools.AnimBrush
                KP.Tools.AnimBrush.reset()
                KP.Tools.AnimBrush.animInterval = 50
                KP.Tools.AnimBrush.postprocess = {} // (only set the cursor)
                KP.Tools.AnimBrush.texture = { _, _ in
                    KP.Sounds.bubblepops()
                    let color = KP.Colors.randomAllColor()
                    return KP.Brushes.Raindrops(color)
                }
            },
            MenuItem(name: "Checkerboard", icon: .img("img/tool-submenu-wacky-mixer-166.png")) { _ in
                KP.Current.tool = KP.Tools.WackyMixerCheckerboard
            },
            MenuItem(name: "Wallpaper", icon: .img("img/tool-submenu-wacky-mixer-167.png")) { _ in
                KP.Current.tool = KP.Tools.WackyMixerWallpaper
            },
            MenuItem(name: "Venetian Blinds", icon: .img("img/tool-submenu-wacky-mixer-168.png")) { _ in
                KP.Current.tool = KP.Tools.WackyMixerVenetianBlinds
            },
            MenuItem(name: "The Outliner", icon: .img("img/tool-submenu-wacky-mixer-169.png")) { _ in
                KP.Sounds.unimpl()
            },
            MenuItem(name: "Shadow Boxes", icon: .img("img/tool-submenu-wacky-mixer-170.png")) { _ in
                KP.Current.tool = KP.Tools.WackyMixerShadowBoxes
            },
            MenuItem(name: "Zoom In", icon: .img("img/tool-submenu-wacky-mixer-171.png")) { _ in
                KP.Sounds.unimpl()
            },
            MenuItem(name: "Broken Glass", icon: .img("img/tool-submenu-wacky-mixer-172.png")) { _ in
                KP.Sounds.unimpl()
            },
            MenuItem(name: "Picture In A Picture", icon: .img("img/tool-submenu-wacky-mixer-173.png")) { _ in
                KP.Current.tool = KP.Tools.ElectricMixerPip
            },
            MenuItem(name: "The Highlighter", icon: .img("img/tool-submenu-wacky-mixer-174.png")) { _ in
                KP.Sounds.unimpl()
            },
            MenuItem(name: "Pattern Maker", icon: .img("img/tool-submenu-wacky-mixer-175.png")) { _ in
                KP.Current.tool = KP.Tools.WackyMixerPattern
            },
            MenuItem(name: "Wrap Around", icon: .img("img/tool-submenu-wacky-mixer-176.png")) { _ in
                KP.Sounds.unimpl()
            },
            // (Snow Flakes And Rain Drops, img/tool-submenu-wacky-mixer-177.png, is commented out in Kid Pix.)
            MenuItem(name: "Swirl", icon: .emoji("🍭")) { _ in
                KP.Tools.WholeCanvasEffect.effect = JumbleFx.SWIRL
                KP.Current.tool = KP.Tools.WholeCanvasEffect
            },
            MenuItem(name: "Pancake Stack", icon: .emoji("🥞")) { _ in
                KP.Tools.WholeCanvasEffect.effect = JumbleFx.PANCAKE
                KP.Current.tool = KP.Tools.WholeCanvasEffect
            },
        ]
    }
}
