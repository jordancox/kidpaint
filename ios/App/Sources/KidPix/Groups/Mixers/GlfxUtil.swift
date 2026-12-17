// js/util/glfx.js: glfx.js (Evan Wallace, MIT, evanw.github.com/glfx.js), the WebGL picture effects the Electric
// Mixer's whole-picture tool (js/tools/wholefx.js) runs. There's no WebGL here: each effect's fragment shader is the
// same formula, run on the pixels in Swift, and every read is done the way WebGL reads a glfx texture: LINEAR
// filtering, CLAMP_TO_EDGE, colours not premultiplied, the texture's first row at the picture's top. glfx keeps its
// working textures in floats when the browser allows it (Chrome does), so these do too; the picture is rounded to
// bytes only when update() shows it. gl_FragCoord is the pixel's centre, z 0.5, as glfx's flat rectangle gives.
// Only the effects Kid Pix calls are carried over (not curves, denoise, noise, sepia, unsharpMask, vibrance,
// vignette, tiltShift, colorHalftone, dotScreen, perspective or matrixWarp).
import CoreGraphics
import Dispatch
import Foundation

/// One texel: red, green, blue, alpha, 0…1 (a float texture holds values outside that too).
typealias FxPixel = SIMD4<Float>

/// fx (the glfx library): fx.canvas() makes an effects canvas.
enum fx {
    static func canvas() -> FxCanvas { FxCanvas() }
}

/// A picture handed to glfx (canvas.texture(element)): its pixels as WebGL uploads them, not premultiplied.
final class FxTexture {
    private(set) var width: Int
    private(set) var height: Int
    fileprivate(set) var data: [FxPixel]

    init(_ id: ImageData) {
        width = id.width
        height = id.height
        data = [FxPixel](repeating: .zero, count: id.width * id.height)
        id.data.withUnsafeBufferPointer { s in
            data.withUnsafeMutableBufferPointer { d in
                for i in 0..<d.count {
                    d[i] = FxPixel(Float(s[i * 4]), Float(s[i * 4 + 1]), Float(s[i * 4 + 2]), Float(s[i * 4 + 3])) / 255
                }
            }
        }
    }

    func destroy() {
        data = []
        width = 0
        height = 0
    }
}

/// How a shader reads a texture: texture2D() with WebGL's LINEAR filter and CLAMP_TO_EDGE, or one texel exactly.
struct FxSampler {
    let p: UnsafePointer<FxPixel>
    let w: Int, h: Int
    /// texSize
    let size: SIMD2<Float>

    init(_ p: UnsafePointer<FxPixel>, _ w: Int, _ h: Int) {
        self.p = p
        self.w = w
        self.h = h
        size = SIMD2(Float(w), Float(h))
    }

    /// texCoord: where the pixel's centre falls in the texture, 0…1.
    @inline(__always) func texCoord(_ x: Int, _ y: Int) -> SIMD2<Float> {
        SIMD2(Float(x) + 0.5, Float(y) + 0.5) / size
    }

    /// texture2D(texture, coord): the four nearest texels, mixed by distance (LINEAR); off the edge, the edge texel.
    @inline(__always) func texture2D(_ coord: SIMD2<Float>) -> FxPixel {
        var x = coord.x * size.x - 0.5, y = coord.y * size.y - 0.5
        // A coordinate that isn't a number (a shader dividing by nought) reads the first texel; GPUs differ here.
        if x.isNaN { x = 0 }
        if y.isNaN { y = 0 }
        x = Swift.min(Swift.max(x, -1), Float(w))
        y = Swift.min(Swift.max(y, -1), Float(h))
        let fx0 = x.rounded(.down), fy0 = y.rounded(.down)
        let tx = x - fx0, ty = y - fy0
        let ix = Int(fx0), iy = Int(fy0)
        let x0 = Swift.min(Swift.max(ix, 0), w - 1), x1 = Swift.min(Swift.max(ix + 1, 0), w - 1)
        let y0 = Swift.min(Swift.max(iy, 0), h - 1), y1 = Swift.min(Swift.max(iy + 1, 0), h - 1)
        let a = p[y0 * w + x0], b = p[y0 * w + x1], c = p[y1 * w + x0], d = p[y1 * w + x1]
        let top = a + (b - a) * tx
        let bottom = c + (d - c) * tx
        return top + (bottom - top) * ty
    }

    /// One texel, as texture2D reads it at a texel's centre (edges clamped).
    @inline(__always) func texel(_ x: Int, _ y: Int) -> FxPixel {
        p[Swift.min(Swift.max(y, 0), h - 1) * w + Swift.min(Swift.max(x, 0), w - 1)]
    }
}

// The shaders' little helpers, in GLSL's terms.
@inline(__always) private func fract(_ x: Float) -> Float { x - x.rounded(.down) }

@inline(__always) private func smoothstep(_ e0: Float, _ e1: Float, _ x: Float) -> Float {
    let t = Swift.min(Swift.max((x - e0) / (e1 - e0), 0), 1)
    return t * t * (3 - 2 * t)
}

@inline(__always) private func mix(_ a: Float, _ b: Float, _ t: Float) -> Float { a * (1 - t) + b * t }

@inline(__always) private func length(_ v: SIMD2<Float>) -> Float { (v * v).sum().squareRoot() }

@inline(__always) private func length(_ v: SIMD3<Float>) -> Float { (v * v).sum().squareRoot() }

@inline(__always) private func dot(_ a: SIMD3<Float>, _ b: SIMD3<Float>) -> Float { (a * b).sum() }

@inline(__always) private func rgb(_ c: FxPixel) -> SIMD3<Float> { SIMD3(c.x, c.y, c.z) }

/// sample.rgb *= sample.a
@inline(__always) private func premultiplied(_ c: FxPixel) -> FxPixel { FxPixel(c.x * c.w, c.y * c.w, c.z * c.w, c.w) }

/// glfx's random(scale, seed): fract(sin(dot(gl_FragCoord.xyz + seed, scale)) * 43758.5453 + seed).
@inline(__always) private func random(_ x: Int, _ y: Int, _ scale: SIMD3<Float>, _ seed: Float) -> Float {
    let fragCoord = SIMD3<Float>(Float(x) + 0.5, Float(y) + 0.5, 0.5)
    return fract(sin(dot(fragCoord + seed, scale)) * 43758.5453 + seed)
}

/// glfx's q(a, d, c): d kept between a and c.
private func q(_ a: Double, _ d: Double, _ c: Double) -> Double { max(a, min(d, c)) }

/// Runs body(y) for every row, the rows shared out among the processor's cores (the GPU's work, on the CPU).
private func eachRow(_ h: Int, _ body: (Int) -> Void) {
    let n = Swift.min(h, ProcessInfo.processInfo.activeProcessorCount * 4)
    DispatchQueue.concurrentPerform(iterations: n) { k in
        var y = h * k / n
        let end = h * (k + 1) / n
        while y < end {
            body(y)
            y += 1
        }
    }
}

/// The effects canvas fx.canvas() makes: draw(texture), then effects, then update() to show the result. It is a
/// picture other canvases can draw (drawImage(renderedGfx, 0, 0)).
final class FxCanvas: ImageSource {
    /// The canvas's own size, set to the texture's by draw() (B in glfx).
    private(set) var width = 0
    private(set) var height = 0
    private var isInitialized = false
    private var texture: [FxPixel] = []
    private var spareTexture: [FxPixel] = []
    private var extraTexture: [FxPixel] = []
    /// What the WebGL canvas shows after update().
    private let shown = Canvas2D(1, 1)

    var cgImage: CGImage? { shown.cgImage }

    /// canvas.texture(element): a texture holding the canvas's picture.
    func texture(_ element: Canvas2D) -> FxTexture {
        FxTexture(element.getImageData(0, 0, element.width, element.height))
    }

    /// B(): sizes the canvas and its textures.
    private func B(_ b: Int, _ d: Int) {
        width = b
        height = d
        shown.resize(b, d)
        texture = []
        spareTexture = []
        isInitialized = true
    }

    /// C (canvas.draw(texture)): copies the texture into the canvas's working texture.
    @discardableResult
    func draw(_ a: FxTexture) -> FxCanvas {
        if !(isInitialized && a.width == width && a.height == height) { B(a.width, a.height) }
        texture = a.data // (Swift copies the pixels only if they are written to; no effect writes in place)
        return self
    }

    /// D (canvas.update()): shows the working texture on the canvas, each value clamped to 0…1 and rounded to a byte
    /// as WebGL writes it to the screen.
    @discardableResult
    func update() -> FxCanvas {
        guard width > 0, height > 0, texture.count == width * height else { return self }
        let out = ImageData(width, height)
        let w = width
        texture.withUnsafeBufferPointer { t in
            out.data.withUnsafeMutableBufferPointer { d in
                let tp = t.baseAddress!, dp = d.baseAddress!
                eachRow(height) { y in
                    for i in y * w..<(y + 1) * w {
                        let c = tp[i]
                        dp[i * 4] = unorm8(c.x)
                        dp[i * 4 + 1] = unorm8(c.y)
                        dp[i * 4 + 2] = unorm8(c.z)
                        dp[i * 4 + 3] = unorm8(c.w)
                    }
                }
            }
        }
        shown.putImageData(out, 0, 0)
        return self
    }

    @inline(__always) private func unorm8(_ c: Float) -> UInt8 {
        if !(c > 0) { return 0 }
        if c >= 1 { return 255 }
        return UInt8(c * 255 + 0.5)
    }

    private enum Slot { case texture, extra }

    /// f(): one shader pass. Reads `c` (the working texture unless given), draws into the spare texture, then swaps
    /// that with `e` (the working texture unless given). The shader gets a reader for the input and the pixel's
    /// column and row, and gives back its colour (gl_FragColor).
    @inline(__always)
    private func f(_ c: Slot = .texture, _ e: Slot = .texture, _ shader: (FxSampler, Int, Int) -> FxPixel) {
        let w = width, h = height
        guard w > 0, h > 0 else { return }
        if spareTexture.count != w * h { spareTexture = [FxPixel](repeating: .zero, count: w * h) }
        let input = c == .texture ? texture : extraTexture
        guard input.count == w * h else { return }
        input.withUnsafeBufferPointer { ip in
            spareTexture.withUnsafeMutableBufferPointer { op in
                let s = FxSampler(ip.baseAddress!, w, h)
                let o = op.baseAddress!
                eachRow(h) { y in
                    let row = y * w
                    for x in 0..<w { o[row + x] = shader(s, x, y) }
                }
            }
        }
        if e == .texture { swap(&spareTexture, &texture) } else { swap(&spareTexture, &extraTexture) }
    }

    /// extraTexture.ensureFormat(texture)
    private func ensureExtra() {
        if extraTexture.count != width * height { extraTexture = [FxPixel](repeating: .zero, count: width * height) }
    }

    // MARK: The effects (each one glfx's shader, line for line)

    /// H: brightness and contrast, each -1…1.
    @discardableResult
    func brightnessContrast(_ b: Double, _ d: Double) -> FxCanvas {
        let brightness = Float(q(-1, b, 1)), contrast = Float(q(-1, d, 1))
        f { s, x, y in
            var color = s.texel(x, y)
            let a = color.w
            color += brightness
            if contrast > 0 {
                color = (color - 0.5) / (1 - contrast) + 0.5
            } else {
                color = (color - 0.5) * (1 + contrast) + 0.5
            }
            color.w = a
            return color
        }
        return self
    }

    /// K: turns the hues round (-1…1 is -180°…180°) and adds or takes away colour (-1…1).
    @discardableResult
    func hueSaturation(_ b: Double, _ d: Double) -> FxCanvas {
        let hue = Float(q(-1, b, 1)), saturation = Float(q(-1, d, 1))
        let angle = hue * 3.14159265
        let s = sin(angle), c = cos(angle)
        let root3 = Float(3).squareRoot()
        let weights = (SIMD3<Float>(2 * c, -root3 * s - c, root3 * s - c) + 1) / 3
        let wzxy = SIMD3(weights.z, weights.x, weights.y), wyzx = SIMD3(weights.y, weights.z, weights.x)
        f { t, x, y in
            let color = t.texel(x, y)
            let c3 = rgb(color)
            var out = SIMD3(dot(c3, weights), dot(c3, wzxy), dot(c3, wyzx))
            let average = (out.x + out.y + out.z) / 3
            if saturation > 0 {
                out += (average - out) * (1 - 1 / (1.001 - saturation))
            } else {
                out += (average - out) * (-saturation)
            }
            return FxPixel(out.x, out.y, out.z, color.w)
        }
        return self
    }

    /// The lens blur's sample(delta): 31 reads along delta from the pixel, from a random start, averaged.
    @inline(__always)
    private static func lensSample(_ s: FxSampler, _ x: Int, _ y: Int, _ delta: SIMD2<Float>) -> FxPixel {
        let offset = random(x, y, SIMD3(delta.x, delta.y, 151.7182), 0)
        let texCoord = s.texCoord(x, y)
        var color = FxPixel.zero
        var total: Float = 0
        for t in 0...30 {
            let percent = (Float(t) + offset) / 30
            color += s.texture2D(texCoord + delta * percent)
            total += 1
        }
        return color / total
    }

    /// Q: a blur like a camera lens's (b the radius in pixels, d the brightness -1…1, c the angle of its hexagon).
    @discardableResult
    func lensBlur(_ b: Double, _ d: Double, _ c: Double) -> FxCanvas {
        var e: [SIMD2<Float>] = []
        for g in 0..<3 {
            let l = c + 2 * Double(g) * Double.pi / 3
            e.append(SIMD2(Float(b * sin(l) / Double(width)), Float(b * cos(l) / Double(height))))
        }
        let power = Float(pow(10, q(-1, d, 1)))
        // lensBlurPrePass
        f { s, x, y in
            let color = s.texel(x, y)
            return FxPixel(pow(color.x, power), pow(color.y, power), pow(color.z, power), pow(color.w, power))
        }
        ensureExtra()
        // lensBlur0 (delta0 = e[0]) from the texture into the extra texture
        f(.texture, .extra) { s, x, y in FxCanvas.lensSample(s, x, y, e[0]) }
        // lensBlur1 (delta0 = e[1], delta1 = e[2]) from the extra texture into itself
        f(.extra, .extra) { s, x, y in (FxCanvas.lensSample(s, x, y, e[1]) + FxCanvas.lensSample(s, x, y, e[2])) * 0.5 }
        // lensBlur0 (delta0 = e[1])
        f { s, x, y in FxCanvas.lensSample(s, x, y, e[1]) }
        // lensBlur2 (power 1 / power, delta0 = e[2], texture1 the extra texture)
        let inv = 1 / power
        extraTexture.withUnsafeBufferPointer { ep in
            let texture1 = FxSampler(ep.baseAddress!, width, height)
            f { s, x, y in
                let color = (FxCanvas.lensSample(s, x, y, e[2]) + 2 * texture1.texel(x, y)) / 3
                return FxPixel(pow(color.x, inv), pow(color.y, inv), pow(color.z, inv), pow(color.w, inv))
            }
        }
        return self
    }

    /// S: a fast blur (b the radius in pixels), across then down.
    @discardableResult
    func triangleBlur(_ b: Double) -> FxCanvas {
        for delta in [SIMD2<Float>(Float(b / Double(width)), 0), SIMD2<Float>(0, Float(b / Double(height)))] {
            f { s, x, y in
                var color = FxPixel.zero
                var total: Float = 0
                let offset = random(x, y, SIMD3(12.9898, 78.233, 151.7182), 0)
                let texCoord = s.texCoord(x, y)
                for t in -30...30 {
                    let percent = (Float(t) + offset - 0.5) / 30
                    let weight = 1 - abs(percent)
                    let sample = premultiplied(s.texture2D(texCoord + delta * percent))
                    color += sample * weight
                    total += weight
                }
                var out = color / total
                let a = out.w + 0.00001
                out.x /= a
                out.y /= a
                out.z /= a
                return out
            }
        }
        return self
    }

    /// T: blurs towards a point (b, d) in pixels, by strength c (0…1).
    @discardableResult
    func zoomBlur(_ b: Double, _ d: Double, _ c: Double) -> FxCanvas {
        let center = SIMD2<Float>(Float(b), Float(d)), strength = Float(c)
        f { s, x, y in
            var color = FxPixel.zero
            var total: Float = 0
            let texCoord = s.texCoord(x, y)
            let toCenter = center - texCoord * s.size
            let offset = random(x, y, SIMD3(12.9898, 78.233, 151.7182), 0)
            for t in 0...40 {
                let percent = (Float(t) + offset) / 40
                let weight = 4 * (percent - percent * percent)
                let sample = premultiplied(s.texture2D(texCoord + toCenter * percent * strength / s.size))
                color += sample * weight
                total += weight
            }
            var out = color / total
            let a = out.w + 0.00001
            out.x /= a
            out.y /= a
            out.z /= a
            return out
        }
        return self
    }

    /// W: grey edges, like a pencil drawing (b the radius in pixels): two blurs of different widths, subtracted.
    @discardableResult
    func edgeWork(_ b: Double) -> FxCanvas {
        let delta1 = SIMD2<Float>(Float(b / Double(width)), 0)
        f { s, x, y in // edgeWork1
            var color = SIMD2<Float>.zero
            var total = SIMD2<Float>.zero
            let offset = random(x, y, SIMD3(12.9898, 78.233, 151.7182), 0)
            let texCoord = s.texCoord(x, y)
            for t in -30...30 {
                let percent = (Float(t) + offset - 0.5) / 30
                var weight = 1 - abs(percent)
                let sample = s.texture2D(texCoord + delta1 * percent)
                let average = (sample.x + sample.y + sample.z) / 3
                color.x += average * weight
                total.x += weight
                if abs(Float(t)) < 15 {
                    weight = weight * 2 - 1
                    color.y += average * weight
                    total.y += weight
                }
            }
            let ct = color / total
            return FxPixel(ct.x, ct.y, 0, 1)
        }
        let delta2 = SIMD2<Float>(0, Float(b / Double(height)))
        f { s, x, y in // edgeWork2
            var color = SIMD2<Float>.zero
            var total = SIMD2<Float>.zero
            let offset = random(x, y, SIMD3(12.9898, 78.233, 151.7182), 0)
            let texCoord = s.texCoord(x, y)
            for t in -30...30 {
                let percent = (Float(t) + offset - 0.5) / 30
                var weight = 1 - abs(percent)
                let sample = s.texture2D(texCoord + delta2 * percent)
                color.x += sample.x * weight
                total.x += weight
                if abs(Float(t)) < 15 {
                    weight = weight * 2 - 1
                    color.y += sample.y * weight
                    total.y += weight
                }
            }
            let c = Swift.min(Swift.max(10000 * (color.y / total.y - color.x / total.x) + 0.5, 0), 1)
            return FxPixel(c, c, c, 1)
        }
        return self
    }

    /// X: hexagon tiles of size c, centred on (b, d), each the colour at its middle.
    @discardableResult
    func hexagonalPixelate(_ b: Double, _ d: Double, _ c: Double) -> FxCanvas {
        let center = SIMD2<Float>(Float(b), Float(d)), scale = Float(c)
        f { s, x, y in
            var tex = (s.texCoord(x, y) * s.size - center) / scale
            tex.y /= 0.866025404
            tex.x -= tex.y * 0.5
            let a: SIMD2<Float>
            if tex.x + tex.y - tex.x.rounded(.down) - tex.y.rounded(.down) < 1 {
                a = SIMD2(tex.x.rounded(.down), tex.y.rounded(.down))
            } else {
                a = SIMD2(tex.x.rounded(.up), tex.y.rounded(.up))
            }
            let bb = SIMD2(tex.x.rounded(.up), tex.y.rounded(.down))
            let cc = SIMD2(tex.x.rounded(.down), tex.y.rounded(.up))
            let TEX = SIMD3(tex.x, tex.y, 1 - tex.x - tex.y)
            let A = SIMD3(a.x, a.y, 1 - a.x - a.y)
            let B = SIMD3(bb.x, bb.y, 1 - bb.x - bb.y)
            let C = SIMD3(cc.x, cc.y, 1 - cc.x - cc.y)
            let alen = length(TEX - A), blen = length(TEX - B), clen = length(TEX - C)
            var choice: SIMD2<Float>
            if alen < blen {
                choice = alen < clen ? a : cc
            } else {
                choice = blen < clen ? bb : cc
            }
            choice.x += choice.y * 0.5
            choice.y *= 0.866025404
            choice *= scale / s.size
            return s.texture2D(choice + center / s.size)
        }
        return self
    }

    /// Y: darkens edges like ink (b -1…1, used to the fifth power).
    @discardableResult
    func ink(_ b: Double) -> FxCanvas {
        let strength = Float(b * b * b * b * b)
        f { s, x, y in
            let color = s.texel(x, y)
            var bigTotal: Float = 0, smallTotal: Float = 0
            var bigAverage = SIMD3<Float>.zero, smallAverage = SIMD3<Float>.zero
            for dx in -2...2 {
                for dy in -2...2 {
                    let sample = rgb(s.texel(x + dx, y + dy))
                    bigAverage += sample
                    bigTotal += 1
                    if abs(dx) + abs(dy) < 2 {
                        smallAverage += sample
                        smallTotal += 1
                    }
                }
            }
            let edge = simd_max_zero(bigAverage / bigTotal - smallAverage / smallTotal)
            let k = dot(edge, edge) * strength * 100000
            return FxPixel(color.x - k, color.y - k, color.z - k, color.w)
        }
        return self
    }

    /// u(): the warp shaders' frame. `move` works out, in pixels, where to read from; what falls off the edge fades.
    @inline(__always)
    private static func warp(_ s: FxSampler, _ x: Int, _ y: Int, _ move: (inout SIMD2<Float>) -> Void) -> FxPixel {
        var coord = s.texCoord(x, y) * s.size
        move(&coord)
        var color = s.texture2D(coord / s.size)
        let clampedCoord = coord.clamped(lowerBound: .zero, upperBound: s.size)
        if coord != clampedCoord { color.w *= Swift.max(0, 1 - length(coord - clampedCoord)) }
        return color
    }

    /// Z: bulges (e > 0) or pinches (e < 0) a circle of radius c around (b, d).
    @discardableResult
    func bulgePinch(_ b: Double, _ d: Double, _ c: Double, _ e: Double) -> FxCanvas {
        let radius = Float(c), strength = Float(q(-1, e, 1)), center = SIMD2<Float>(Float(b), Float(d))
        f { s, x, y in
            FxCanvas.warp(s, x, y) { coord in
                coord -= center
                let distance = length(coord)
                if distance < radius {
                    let percent = distance / radius
                    if strength > 0 {
                        coord *= mix(1, smoothstep(0, radius / distance, percent), strength * 0.75)
                    } else {
                        coord *= mix(1, pow(percent, 1 + strength * 0.75) * radius / distance, 1 - percent)
                    }
                }
                coord += center
            }
        }
        return self
    }

    /// ba: swirls a circle of radius c around (b, d) by angle e (radians) at the middle, less towards the rim.
    @discardableResult
    func swirl(_ b: Double, _ d: Double, _ c: Double, _ e: Double) -> FxCanvas {
        let radius = Float(c), center = SIMD2<Float>(Float(b), Float(d)), angle = Float(e)
        f { s, x, y in
            FxCanvas.warp(s, x, y) { coord in
                coord -= center
                let distance = length(coord)
                if distance < radius {
                    let percent = (radius - distance) / radius
                    let theta = percent * percent * angle
                    let sn = sin(theta), cs = cos(theta)
                    coord = SIMD2(coord.x * cs - coord.y * sn, coord.x * sn + coord.y * cs)
                }
                coord += center
            }
        }
        return self
    }
}

/// GLSL's max(vec3(0.0), v)
@inline(__always) private func simd_max_zero(_ v: SIMD3<Float>) -> SIMD3<Float> {
    SIMD3(Swift.max(0, v.x), Swift.max(0, v.y), Swift.max(0, v.z))
}
