// js/init/kiddopaint.js's buttons: init_tool_bar (the column of thirteen tools), colorSelect and the palette arrows,
// show_sub_toolbar. The iPad screen draws the buttons and calls these; the Mac check calls them too.

/// The main column of tools, top to bottom, as index.html has them.
enum MainButton: String, CaseIterable {
    case save, pencil, line, square, circle, brush, jumble, flood, eraser, alphabet, stamp, truck, undo

    /// img/kp-m_27.png (save) to img/kp-m_39.png (the Undo Guy).
    var image: String { "img/kp-m_\(27 + MainButton.allCases.firstIndex(of: self)!).png" }

    var title: String {
        switch self {
        case .save: return "Save"
        case .pencil: return "Wacky Pencil"
        case .line: return "Line"
        case .square: return "Rectangle"
        case .circle: return "Oval"
        case .brush: return "Wacky Brush"
        case .jumble: return "Electric Mixer"
        case .flood: return "Paint Can"
        case .eraser: return "Eraser"
        case .alphabet: return "Text"
        case .stamp: return "Rubber Stamps"
        case .truck: return "Moving Van"
        case .undo: return "The Undo Guy"
        }
    }
}

extension KP {
    enum MainBar {
        /// Saving the picture is the screen's job (to Photos on the iPad); Kid Pix downloaded a PNG.
        nonisolated(unsafe) static var onSave: ((Canvas2D) -> Void)?

        /// A press on one of the main buttons (Kid Pix acts on mousedown).
        static func press(_ b: MainButton) {
            KP.Sounds.mainmenu()
            switch b {
            case .save:
                save_to_file()
            case .pencil:
                show_generic_submenu("pencil")
                KP.Current.tool = KP.Tools.Pencil
            case .line:
                show_generic_submenu("line")
                KP.Current.tool = KP.Tools.Line
            case .square:
                show_generic_submenu("square")
                KP.Current.tool = KP.Tools.Square
            case .circle:
                show_generic_submenu("circle")
                KP.Current.tool = KP.Tools.Circle
            case .brush:
                reset_ranges()
                show_generic_submenu("wackybrush")
                KP.Submenu.wackybrush.first?.handler(false)
            case .stamp:
                reset_ranges()
                stampButton()
            case .alphabet:
                alphabetButton()
            case .flood:
                show_generic_submenu("flood")
                KP.Current.tool = KP.Tools.Flood
            case .eraser:
                KP.Current.tool = KP.Tools.Eraser
                show_generic_submenu("eraser")
            case .truck:
                show_generic_submenu("truck")
                KP.Current.tool = KP.Tools.Cut
            case .undo:
                KP.Sounds.oops()
                KP.Display.undo(!KP.Current.modifiedAlt)
            case .jumble:
                show_generic_submenu("jumble")
                KP.Tools.WholeCanvasEffect.effect = JumbleFx.INVERT
                KP.Current.tool = KP.Tools.WholeCanvasEffect
            }
        }

        static func save_to_file() {
            let canvasToSave = KP.Current.modifiedAlt ? trimAndFlattenCanvas(KP.Display.main_canvas) : KP.Display.main_canvas
            onSave?(canvasToSave)
        }

        /// colorSelect: a tap picks the colour; a long press (the right button) picks the second colour.
        static func colorSelect(_ colorId: Int, long: Bool) {
            KP.Sounds.submenucolor()
            let colorSelected = KP.Colors.currentPalette()[colorId]
            if long {
                KP.Current.altColor = colorSelected
            } else {
                KP.Current.color = colorSelected
            }
        }

        static func colorprev() {
            KP.Sounds.submenucolor()
            KP.Colors.prevPalette()
        }

        static func colornext() {
            KP.Sounds.submenucolor()
            KP.Colors.nextPalette()
        }
    }
}

/// show_sub_toolbar: shows a row that isn't a generic menu (the alphabet's letters).
func show_sub_toolbar(_ subtoolbar: String) {
    reset_ranges()
    KP.Submenu.shown = subtoolbar
    KP.Submenu.onChange?()
}

/// init_subtool_bars → init_pencil_subtoolbar: the pencil is the tool at the start.
func init_subtool_bars() {
    show_generic_submenu("pencil")
}
