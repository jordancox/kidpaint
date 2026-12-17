// js/tools/wacky-mixer-checkerboard.js: a black and white checkerboard laid over the picture with "difference", so
// every other square comes out inverted.
extension KP.Tools.Toolbox {
    final class WackyMixerCheckerboard: KPTool {
        func mousedown(_ ev: Ev) {
            let ctx = KP.Display.context
            ctx.fillStyle = KP.Textures.BigGrid()
            ctx.fillRect(0, 0, Double(KP.Display.canvas.width), Double(KP.Display.canvas.height))
            KP.Display.saveMainGco("difference")
        }

        func mousemove(_ ev: Ev) {}

        func mouseup(_ ev: Ev) {}
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let WackyMixerCheckerboard = Toolbox.WackyMixerCheckerboard()
}
