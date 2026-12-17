// js/util/filters.js (from https://www.html5rocks.com/en/tutorials/canvas/imagefilters/): pixel filters the inverter
// brush and the Electric Mixer use.
import Foundation

/// A number stored into a web ImageData (a Uint8ClampedArray): clamped to 0…255 and rounded half to even.
@inline(__always) func u8(_ v: Double) -> UInt8 {
    if !(v > 0) { return 0 }
    if v >= 255 { return 255 }
    return UInt8(v.rounded(.toNearestOrEven))
}

/// The Float32 pixels convoluteFloat32 makes: same layout as ImageData, unclamped.
final class FloatImageData {
    let width: Int, height: Int
    var data: [Float]
    init(_ w: Int, _ h: Int) { width = w; height = h; data = [Float](repeating: 0, count: w * h * 4) }
}

enum Filters {
    static func grayscale(_ pixels: ImageData) -> ImageData {
        pixels.data.withUnsafeMutableBufferPointer { d in
            var i = 0
            while i < d.count {
                let r = Double(d[i]), g = Double(d[i + 1]), b = Double(d[i + 2])
                // CIE luminance for the RGB
                let v = u8(0.2126 * r + 0.7152 * g + 0.0722 * b)
                d[i] = v; d[i + 1] = v; d[i + 2] = v
                i += 4
            }
        }
        return pixels
    }

    static func brightness(_ pixels: ImageData, _ adjustment: Double) -> ImageData {
        pixels.data.withUnsafeMutableBufferPointer { d in
            var i = 0
            while i < d.count {
                d[i] = u8(Double(d[i]) + adjustment)
                d[i + 1] = u8(Double(d[i + 1]) + adjustment)
                d[i + 2] = u8(Double(d[i + 2]) + adjustment)
                i += 4
            }
        }
        return pixels
    }

    static func invert(_ pixels: ImageData) -> ImageData {
        pixels.data.withUnsafeMutableBufferPointer { d in
            var i = 0
            while i < d.count {
                d[i] = 255 - d[i]; d[i + 1] = 255 - d[i + 1]; d[i + 2] = 255 - d[i + 2]
                i += 4
            }
        }
        return pixels
    }

    static func gcoOpWithWhite(_ imageData: ImageData, _ alpha: Double, _ op: String) -> Canvas2D {
        let ctx = KP.Display.imageTypeToCanvas(imageData)
        ctx.globalCompositeOperation = op
        ctx.fillStyle = "white"
        ctx.globalAlpha = alpha
        ctx.fillRect(0, 0, Double(ctx.width), Double(ctx.height))
        return ctx
    }

    /// (The inverter calls it with no alpha: the web then ignores globalAlpha = undefined and keeps 1.)
    static func gcoInvert(_ imageData: ImageData, _ alpha: Double = 1) -> Canvas2D { gcoOpWithWhite(imageData, alpha, "difference") }
    static func gcoOverlay(_ imageData: ImageData, _ alpha: Double = 1) -> Canvas2D { gcoOpWithWhite(imageData, alpha, "overlay") }

    static func threshold(_ pixels: ImageData, _ threshold: Double) -> ImageData {
        pixels.data.withUnsafeMutableBufferPointer { d in
            var i = 0
            while i < d.count {
                let r = Double(d[i]), g = Double(d[i + 1]), b = Double(d[i + 2])
                let v: UInt8 = 0.2126 * r + 0.7152 * g + 0.0722 * b >= threshold ? 255 : 0
                d[i] = v; d[i + 1] = v; d[i + 2] = v
                i += 4
            }
        }
        return pixels
    }

    static func createImageData(_ w: Int, _ h: Int) -> ImageData { ImageData(w, h) }

    static func convoluteFloat32(_ pixels: ImageData, _ weights: [Double], _ opaque: Bool = false) -> FloatImageData {
        let side = Int(Double(weights.count).squareRoot().rounded())
        let halfSide = side / 2
        let sw = pixels.width, sh = pixels.height
        let w = sw, h = sh
        let output = FloatImageData(w, h)
        let alphaFac: Double = opaque ? 1 : 0
        pixels.data.withUnsafeBufferPointer { src in
            output.data.withUnsafeMutableBufferPointer { dst in
                for y in 0..<h {
                    for x in 0..<w {
                        let dstOff = (y * w + x) * 4
                        var r = 0.0, g = 0.0, b = 0.0, a = 0.0
                        for cy in 0..<side {
                            for cx in 0..<side {
                                let scy = min(sh - 1, max(0, y + cy - halfSide))
                                let scx = min(sw - 1, max(0, x + cx - halfSide))
                                let srcOff = (scy * sw + scx) * 4
                                let wt = weights[cy * side + cx]
                                r += Double(src[srcOff]) * wt
                                g += Double(src[srcOff + 1]) * wt
                                b += Double(src[srcOff + 2]) * wt
                                a += Double(src[srcOff + 3]) * wt
                            }
                        }
                        dst[dstOff] = Float(r)
                        dst[dstOff + 1] = Float(g)
                        dst[dstOff + 2] = Float(b)
                        dst[dstOff + 3] = Float(a + alphaFac * (255 - a))
                    }
                }
            }
        }
        return output
    }

    static func sobel(_ px0: ImageData) -> ImageData {
        let px = grayscale(px0)
        let vertical = convoluteFloat32(px, [-1, -2, -1, 0, 0, 0, 1, 2, 1])
        let horizontal = convoluteFloat32(px, [-1, 0, 1, -2, 0, 2, -1, 0, 1])
        let id = createImageData(vertical.width, vertical.height)
        var i = 0
        while i < id.data.count {
            let v = abs(Double(vertical.data[i]))
            id.data[i] = u8(v)
            let h = abs(Double(horizontal.data[i]))
            id.data[i + 1] = u8(h)
            id.data[i + 2] = u8((v + h) / 4)
            id.data[i + 3] = 255
            i += 4
        }
        return id
    }
}
