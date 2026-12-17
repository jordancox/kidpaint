// js/tools/stamp.js: the alphabet's tool. Prints the chosen letter (KP.Stamps.stamp) with its baseline at the finger,
// 64 pixels high, or its own big size with Shift; the sliders change that size and shift its colour.
extension KP.Tools.Toolbox {
    final class Stamp: KPTool {
        var isDown = false
        var stamp = "🚂"
        var size = 64.0
        var useColor = false
        var seed = 1.0

        func texture() -> Canvas2D {
            var altSize = KP.Cache.getStampSettings(stamp).altSize
            if KP.Current.modifiedRange != 0 {
                let modifiedSize = KP.Current.modifiedRange + 112
                KP.Cache.setStampSetting(stamp, \.altSize, modifiedSize)
                altSize = modifiedSize
            }
            size = KP.Current.modified ? altSize : 64

            var hueShift = KP.Cache.getStampSettings(stamp).hueShift
            if KP.Current.modifiedCtrlRange != 0 {
                let modifiedHue = KP.Current.modifiedCtrlRange / 100
                KP.Cache.setStampSetting(stamp, \.hueShift, modifiedHue)
                hueShift = modifiedHue
            }

            return KP.Stamps.stamp(stamp, KP.Current.modifiedAlt, KP.Current.modifiedMeta, size, hueShift,
                                   useColor ? KP.Current.color : nil)
        }

        func mousedown(_ ev: Ev) {
            let rng = srng(seed)
            isDown = true
            KP.Sounds.stamp()

            // (fillStyle = null is ignored by the web canvas, so it is only set when there is a colour.)
            if useColor { KP.Display.context.fillStyle = .css(KP.Current.color) }
            let brushFill = texture()
            // Math.round
            KP.Display.context.drawImage(brushFill, (ev._x + 0.5).rounded(.down), (ev._y - size + 0.5).rounded(.down))
            if KP.Current.multiplier > 1 {
                for _ in 0..<(2 * KP.Current.multiplier) {
                    let x = (ev._x + (1000 * rng.next() - 500) + 0.5).rounded(.down)
                    let y = (ev._y + (20 * rng.next() - 10) - size + 0.5).rounded(.down)
                    KP.Display.context.drawImage(brushFill, x, y)
                }
            }
        }

        /// A preview of the stamp under a hovering mouse (a finger never hovers, so the iPad doesn't get here).
        func mousemove(_ ev: Ev) {
            let rng = srng(seed)
            if !isDown {
                if useColor { KP.Display.previewContext.fillStyle = .css(KP.Current.color) }
                let brushFill = texture()
                KP.Display.previewContext.drawImage(brushFill, (ev._x + 0.5).rounded(.down), (ev._y - size + 0.5).rounded(.down))
                if KP.Current.multiplier > 1 {
                    for _ in 0..<(2 * KP.Current.multiplier) {
                        let x = (ev._x + (1000 * rng.next() - 500) + 0.5).rounded(.down)
                        let y = (ev._y + (20 * rng.next() - 10) - size + 0.5).rounded(.down)
                        KP.Display.previewContext.drawImage(brushFill, x, y)
                    }
                }
            }
        }

        func mouseup(_ ev: Ev) {
            isDown = false
            seed += 1
            KP.Display.saveMain()
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let Stamp = Toolbox.Stamp()
}
