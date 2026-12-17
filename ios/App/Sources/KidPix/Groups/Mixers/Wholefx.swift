// js/tools/wholefx.js: the Electric Mixer's whole-picture effects. Press, and the picture is lifted off the page;
// drag, and the effect grows with how far the finger has gone from where it pressed (redrawn from the picture as it
// was at the press, every move); let go, and it is kept. The Electric Mixer's own button picks INVERT; the menu
// picks the swirl and the pancake stack. The glfx effects are in GlfxUtil.swift.
import Foundation

/// JumbleFx: the names of the effects.
enum JumbleFx {
    static let PINCH = "pinch"
    static let SWIRL = "swirl"
    static let LENSBLUR = "lensblur"
    static let TRIBLUR = "triblur"
    static let ZOOM = "zoom"
    static let HEXAGON = "hexagon"
    static let INK = "ink"
    static let EDGE = "edge"
    static let PANCAKE = "pancake"
    static let PIXELATE = "pixelate"
    static let HUE = "hue"
    static let SAT = "sat"
    static let NIGHTVISION = "nightvision"
    static let INVERT = "invert"
    static let SUNSHINE = "sunshine"
    static let DITHER = "dither"
    static let THRESHOLD = "threshold"
}

extension KP.Tools.Toolbox {
    final class WholeCanvasEffect: KPTool {
        var isDown = false
        let gfx = fx.canvas() // expensive; create once
        var textureGfx: FxTexture?
        var mainImageData: ImageData?
        var initialClick: Ev?
        var effect = JumbleFx.PANCAKE

        func mousedown(_ ev: Ev) {
            isDown = true
            initialClick = ev
            mainImageData = KP.Display.main_context.getImageData(0, 0, KP.Display.main_canvas.width, KP.Display.main_canvas.height)
            textureGfx = gfx.texture(KP.Display.main_canvas)
            KP.Display.saveUndo()
            KP.Display.clearMain() // this causes the bug where if the mouse move off screen, the mouseout even clears tmp context and everything is lost; but we need the main clear incase there's alpha it gets double rendered on preview...
            mousemove(ev)
        }

        func mousemove(_ ev: Ev) {
            guard isDown, let initialClick, let textureGfx, let mainImageData else { return }
            KP.Display.clearTmp()
            let drawDistance = distanceBetween(ev, initialClick)
            var renderedGfx: ImageSource?
            switch effect {
            case JumbleFx.PINCH:
                let strength = remap(0, 500, -1, 1, drawDistance)
                renderedGfx = gfx.draw(textureGfx).bulgePinch(initialClick._x, initialClick._y, 200, strength).update()
            case JumbleFx.SWIRL:
                let horizDist = abs(ev._x - initialClick._x)
                let vertDist = ev._y - initialClick._y
                let swirlAngle = remap(-300, 300, -Double.pi * 2, Double.pi * 2, vertDist)
                renderedGfx = gfx.draw(textureGfx).swirl(initialClick._x, initialClick._y, horizDist, swirlAngle).update()
            case JumbleFx.LENSBLUR:
                let strength = remap(0, 500, 0, 50, drawDistance)
                renderedGfx = gfx.draw(textureGfx).lensBlur(strength, 0.88, 0.70841).update()
            case JumbleFx.TRIBLUR:
                renderedGfx = gfx.draw(textureGfx).triangleBlur(drawDistance / 5.0).update()
            case JumbleFx.ZOOM:
                let strength = remap(0, 250, 0, 1, drawDistance)
                renderedGfx = gfx.draw(textureGfx).zoomBlur(initialClick._x, initialClick._y, strength).update()
            case JumbleFx.HEXAGON:
                renderedGfx = gfx.draw(textureGfx).hexagonalPixelate(initialClick._x, initialClick._y, drawDistance / 10.0).update()
            case JumbleFx.INK:
                let strength = remap(0, 250, -1, 1, drawDistance)
                renderedGfx = gfx.draw(textureGfx).ink(strength).update()
            case JumbleFx.HUE:
                let strength = remap(0, 1000, -1, 1, drawDistance)
                renderedGfx = gfx.draw(textureGfx).hueSaturation(strength, 0).update()
            case JumbleFx.SAT:
                let strength = remap(0, 500, -1, 1, drawDistance)
                renderedGfx = gfx.draw(textureGfx).hueSaturation(0, strength).update()
            case JumbleFx.EDGE:
                renderedGfx = gfx.draw(textureGfx).edgeWork(drawDistance / 10.0).update()
            case JumbleFx.PANCAKE:
                let pancake = gfx.draw(textureGfx).brightnessContrast(0, 0).update()
                renderedGfx = pancake
                let howManyPancakes = 2 + (drawDistance / 64)
                let increment = KP.Current.modifiedAlt ? 4.0 : 16.0
                let furthestAway = howManyPancakes * increment

                let deltax = ev._x - initialClick._x
                let deltay = ev._y - initialClick._y

                var i = 1.0
                while i < howManyPancakes {
                    KP.Display.context.globalAlpha = i / (howManyPancakes * 1.0)
                    KP.Display.context.drawImage(pancake, (furthestAway - (i * increment)) * jsSign(deltax),
                                                 (furthestAway - (i * increment)) * jsSign(deltay))
                    i += 1
                }
                KP.Display.context.globalAlpha = 1
            case JumbleFx.PIXELATE:
                let flat = gfx.draw(textureGfx).brightnessContrast(0, 0).update()
                let blocks = remap(0, 500, 50, 7, clamp(0, 500, drawDistance))
                renderedGfx = pixelateCanvas(flat, blocks)
            case JumbleFx.NIGHTVISION:
                let s = Filters.sobel(mainImageData)
                renderedGfx = KP.Display.imageTypeToCanvas(s)
            case JumbleFx.INVERT:
                // (Kid Pix's clamp takes the value first, so clamp(0, 500, d) is min(500, d): the same here)
                let alpha = remap(0, 500, 1, 0, clamp(0, 500, drawDistance))
                renderedGfx = Filters.gcoInvert(mainImageData, alpha)
            case JumbleFx.SUNSHINE:
                let alpha = remap(0, 500, 1, 0, clamp(0, 500, drawDistance))
                renderedGfx = Filters.gcoOverlay(mainImageData, alpha)
            case JumbleFx.DITHER:
                // (These change the lifted picture itself, so the next move dithers the dithered one, as in Kid Pix.)
                let s: ImageData
                if KP.Current.modifiedCtrl {
                    let threshold = remap(0, 500, 192, 0, clamp(0, 500, drawDistance))
                    s = Dither.bayer(mainImageData, threshold)
                } else if KP.Current.modifiedMeta {
                    s = Dither.atkinson(mainImageData)
                } else {
                    s = Dither.floydsteinberg(mainImageData)
                }
                renderedGfx = KP.Display.imageTypeToCanvas(s)
            case JumbleFx.THRESHOLD:
                // var threshold = remap(0, 500, 1, 255, clamp(0, 500, drawDistance));
                let s = Dither.threshold(mainImageData, 100)
                renderedGfx = KP.Display.imageTypeToCanvas(s)
            default:
                break // (an unknown effect: the web's drawImage(undefined) throws, and nothing is drawn)
            }
            if let renderedGfx { KP.Display.context.drawImage(renderedGfx, 0, 0) }
        }

        func mouseup(_ ev: Ev) {
            if isDown {
                isDown = false
                textureGfx?.destroy()
                textureGfx = nil
                mainImageData = nil
                initialClick = nil
                KP.Display.saveMainSkipUndo()
            }
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let WholeCanvasEffect = Toolbox.WholeCanvasEffect()
}
