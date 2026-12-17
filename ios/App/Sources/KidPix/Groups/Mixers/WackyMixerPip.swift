// js/tools/wacky-mixer-pip.js: Picture In A Picture. A tap takes the whole picture a fifth of its size; the next tap
// puts it down there (with the Placer tool), then this tool comes back.
extension KP.Tools.Toolbox {
    final class ElectricMixerPip: KPTool {
        var isDown = false

        func mousedown(_ ev: Ev) {
            isDown = true
            KP.Sounds.mixerpip()
        }

        func mousemove(_ ev: Ev) {}

        func mouseup(_ ev: Ev) {
            if isDown {
                KP.Sounds.mixershadowbox()
                isDown = false
                let target = KP.Display.main_context.getImageData(0, 0, KP.Display.canvas.width, KP.Display.canvas.height)
                KP.Tools.Placer.image = KP.Display.imageTypeToCanvas(scaleImageData(target, 1.0 / 5.0))
                // (Kid Pix gives the width for both; the Placer only uses them to centre the picture, so it sits high.)
                KP.Tools.Placer.size = (width: Double(KP.Display.canvas.width) / 5.0, height: Double(KP.Display.canvas.width) / 5.0)
                KP.Current.tool = KP.Tools.Placer
                KP.Tools.Placer.prevTool = KP.Tools.ElectricMixerPip
            }
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let ElectricMixerPip = Toolbox.ElectricMixerPip()
}
