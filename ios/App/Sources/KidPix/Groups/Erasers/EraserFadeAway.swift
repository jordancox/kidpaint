// js/tools/eraser-fade-away.js: a tap covers the page in white screens, a quarter of the pixels at a time, with a
// clunk and a fade sound, then clears it.
extension KP.Tools.Toolbox {
    final class EraserFadeAway: KPTool {
        func mousedown(_ ev: Ev) {
            let ctx = KP.Display.context
            JS.setTimeout({
                KP.Sounds.eraserfadeb()
                ctx.fillStyle = KP.Textures.Screen1()
                ctx.fillRect(0, 0, Double(KP.Display.canvas.width), Double(KP.Display.canvas.height))
            }, 500)
            JS.setTimeout({
                KP.Sounds.eraserfadea()
                ctx.fillStyle = KP.Textures.Screen2()
                ctx.fillRect(0, 0, Double(KP.Display.canvas.width), Double(KP.Display.canvas.height))
                ctx.fillStyle = KP.Textures.Screen3()
                ctx.fillRect(0, 0, Double(KP.Display.canvas.width), Double(KP.Display.canvas.height))
            }, 1200)
            JS.setTimeout({
                KP.Sounds.eraserfadeb()
                ctx.fillStyle = KP.Textures.Screen4()
                ctx.fillRect(0, 0, Double(KP.Display.canvas.width), Double(KP.Display.canvas.height))
            }, 1900)
            JS.setTimeout({
                KP.Display.clearAll()
            }, 2000)
        }

        func mousemove(_ ev: Ev) {}
        func mouseup(_ ev: Ev) {}
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let EraserFadeAway = Toolbox.EraserFadeAway()
}
