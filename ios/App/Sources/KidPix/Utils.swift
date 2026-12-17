// JS Kid Pix's js/util/utils.js, in Swift with the same names. (bezierLength measured an SVG path in the browser; here
// it adds up short straight pieces along the curve instead, which gives the same length to well under a pixel.)
import CoreGraphics
import Foundation

func distanceBetween(_ ev1: Ev, _ ev2: Ev) -> Double {
    let dx = ev2._x - ev1._x, dy = ev2._y - ev1._y
    return (dx * dx + dy * dy).squareRoot()
}

func angleBetween(_ ev1: Ev, _ ev2: Ev) -> Double {
    let y = ev2._y - ev1._y
    let x = ev2._x - ev1._x
    return atan(y / (x == 0 ? 0.001 : x)) + (x < 0 ? .pi : 0)
}

func angleBetweenRad(_ ev1: Ev, _ ev2: Ev) -> Double { atan2(ev2._x - ev1._x, ev2._y - ev1._y) }

struct HSL { var h: Double, s: Double, l: Double }
struct RGB255 { var r: Int, g: Int, b: Int }

func rgbToHsl(_ r0: Double, _ g0: Double, _ b0: Double) -> HSL {
    let r = r0 / 255, g = g0 / 255, b = b0 / 255
    let mx = max(r, g, b), mn = min(r, g, b)
    var h = 0.0, s = 0.0
    let l = (mx + mn) / 2
    if mx != mn {
        let d = mx - mn
        s = l > 0.5 ? d / (2 - mx - mn) : d / (mx + mn)
        if mx == r { h = (g - b) / d + (g < b ? 6 : 0) } else if mx == g { h = (b - r) / d + 2 } else { h = (r - g) / d + 4 }
        h /= 6
    }
    return HSL(h: h, s: s, l: l)
}

func hslToRgb(_ h: Double, _ s: Double, _ l: Double) -> RGB255 {
    var r = l, g = l, b = l
    if s != 0 {
        func hue2rgb(_ p: Double, _ q: Double, _ t0: Double) -> Double {
            var t = t0
            if t < 0 { t += 1 }
            if t > 1 { t -= 1 }
            if t < 1.0 / 6 { return p + (q - p) * 6 * t }
            if t < 1.0 / 2 { return q }
            if t < 2.0 / 3 { return p + (q - p) * (2.0 / 3 - t) * 6 }
            return p
        }
        let q = l < 0.5 ? l * (1 + s) : l + s - l * s
        let p = 2 * l - q
        r = hue2rgb(p, q, h + 1.0 / 3)
        g = hue2rgb(p, q, h)
        b = hue2rgb(p, q, h - 1.0 / 3)
    }
    return RGB255(r: Int((r * 255).rounded()), g: Int((g * 255).rounded()), b: Int((b * 255).rounded()))
}

func hueShift(_ canvas: Canvas2D, _ context: Canvas2D, _ shift: Double) {
    if shift == 0 { return }
    let imageData = context.getImageData(0, 0, canvas.width, canvas.height)
    var i = 0
    while i < imageData.data.count {
        let red = imageData.data[i], green = imageData.data[i + 1], blue = imageData.data[i + 2], alpha = imageData.data[i + 3]
        if red == 0 && green == 0 && blue == 0 && alpha == 0 { i += 4; continue }
        let hsl = rgbToHsl(Double(red), Double(green), Double(blue))
        let s = hslToRgb(hsl.h + shift, hsl.s, hsl.l)
        imageData.data[i] = UInt8(clamping: s.r)
        imageData.data[i + 1] = UInt8(clamping: s.g)
        imageData.data[i + 2] = UInt8(clamping: s.b)
        imageData.data[i + 3] = alpha
        i += 4
    }
    context.putImageData(imageData, 0, 0)
}

func ziggurat() -> Double {
    ((JS.random() + JS.random() + JS.random() + JS.random() + JS.random() + JS.random()) - 3) / 3
}

func boxmuller() -> [Double] {
    let r = (-2 * log(JS.random())).squareRoot()
    let theta = 2 * Double.pi * JS.random()
    return [r * cos(theta), r * sin(theta)]
}

func randn_bm(_ min: Double, _ max: Double, _ skew: Double) -> Double {
    var u = 0.0, v = 0.0
    while u == 0 { u = JS.random() }
    while v == 0 { v = JS.random() }
    var num = (-2.0 * log(u)).squareRoot() * cos(2.0 * Double.pi * v)
    num = num / 10.0 + 0.5
    if num > 1 || num < 0 { return randn_bm(min, max, skew) }
    num = pow(num, skew)
    num *= max - min
    num += min
    return num
}

func extractSprite(_ img: ImageSource, _ size: Int, _ col: Int, _ row: Int, _ offset: Int) -> Canvas2D {
    let canvasIcon = Canvas2D(size, size)
    canvasIcon.imageSmoothingEnabled = false
    let sourceX = offset + col * size, sourceY = offset + row * size
    canvasIcon.drawImage(img, Double(sourceX), Double(sourceY), Double(size), Double(size), 0, 0, Double(size), Double(size))
    return canvasIcon
}

/// A square sample of a texture, for its button (Kid Pix's makeIcon).
func makeIcon(_ texture: () -> Style) -> CGImage? {
    let c = Canvas2D(50, 50)
    c.beginPath()
    c.lineWidth = 1
    c.strokeRect(10, 10, 30, 30)
    c.fillStyle = texture()
    c.fillRect(10, 10, 30, 30)
    c.closePath()
    return c.cgImage
}

func makeCircleIcon(_ texture: () -> Style) -> CGImage? {
    let c = Canvas2D(50, 50)
    c.beginPath()
    c.lineWidth = 1
    c.fillStyle = texture()
    c.arc(25, 25, 15, 0, 2 * .pi)
    c.fill()
    c.stroke()
    c.closePath()
    return c.cgImage
}

func guil(_ R: Double, _ r: Double, _ m: Double, _ theta: Double, _ p: Double, _ Q: Double, _ n: Double) -> (x: Double, y: Double) {
    // (The JavaScript names m twice; the second, n's neighbour, wins there too, so m here is that one.)
    let x = (R + r) * cos(m * theta) + (r + p) * cos(((R + r) / r) * m * theta) + Q * cos(n * theta)
    let y = (R + r) * sin(m * theta) - (r + p) * sin(((R + r) / r) * m * theta) + Q * sin(n * theta)
    return (x, y)
}

func scaleImageData(_ imageData: ImageData, _ scale: Double) -> ImageData { scaleImageDataCanvasAPIPixelatedAlt(imageData, scale) }
// (A whole-number scale, for callers that pass one; the same function.)
func scaleImageData(_ imageData: ImageData, _ scale: Int) -> ImageData { scaleImageDataCanvasAPIPixelatedAlt(imageData, Double(scale)) }

func scaleImageDataCanvasAPI(_ img: ImageSource, _ scale: Double) -> Canvas2D {
    let canvas = Canvas2D(img.width, img.height)
    canvas.drawImage(img, 0, 0)
    let sc = Canvas2D(Int(Double(img.width) * scale), Int(Double(img.height) * scale))
    sc.scale(scale, scale)
    sc.drawImage(canvas, 0, 0)
    return sc
}

func scaleImageDataCanvasAPIPixelatedAlt(_ imageData: ImageData, _ scale: Double) -> ImageData {
    let canvas = Canvas2D(imageData.width, imageData.height)
    canvas.imageSmoothingEnabled = false
    canvas.putImageData(imageData, 0, 0)
    // (A fractional size is cut down, as setting a canvas's width does on the web.)
    let sc = Canvas2D(Int(Double(imageData.width) * scale), Int(Double(imageData.height) * scale))
    sc.imageSmoothingEnabled = false
    sc.scale(scale, scale)
    sc.drawImage(canvas, 0, 0)
    return sc.getImageData(0, 0, sc.width, sc.height)
}

func scaleImageDataCanvasAPIPixelated(_ img: ImageSource, _ scale: Double) -> Canvas2D {
    let canvas = Canvas2D(img.width, img.height)
    canvas.imageSmoothingEnabled = false
    canvas.drawImage(img, 0, 0)
    let sc = Canvas2D(Int(Double(img.width) * scale), Int(Double(img.height) * scale))
    sc.imageSmoothingEnabled = false
    sc.scale(scale, scale)
    sc.drawImage(canvas, 0, 0)
    return sc
}

func pixelateCanvas(_ img: ImageSource, _ block: Double) -> Canvas2D {
    let size = block / 100
    let w = Double(img.width) * size, h = Double(img.height) * size
    let canvas = Canvas2D(max(1, Int(w)), max(1, Int(h)))
    canvas.imageSmoothingEnabled = false
    canvas.drawImage(img, 0, 0, w, h)
    let canvas2 = Canvas2D(img.width, img.height)
    canvas2.imageSmoothingEnabled = false
    canvas2.drawImage(canvas, 0, 0, w, h, 0, 0, Double(canvas2.width), Double(canvas2.height))
    return canvas2
}

func greyscaleImageData(_ imageData: ImageData) -> ImageData {
    let grey = ImageData(imageData.width, imageData.height)
    var p = 0
    while p + 3 < imageData.data.count {
        let d = imageData.data
        if !(d[p] == 0 && d[p + 1] == 0 && d[p + 2] == 0 && d[p + 3] == 0) {
            let hsl = rgbToHsl(Double(d[p]), Double(d[p + 1]), Double(d[p + 2]))
            let desat = hslToRgb(hsl.h, 0, hsl.l)
            grey.data[p] = UInt8(clamping: desat.r)
            grey.data[p + 1] = UInt8(clamping: desat.g)
            grey.data[p + 2] = UInt8(clamping: desat.b)
            grey.data[p + 3] = d[p + 3]
        }
        p += 4
    }
    return grey
}

func ditherImageData(_ imageData: ImageData) -> ImageData {
    let threshold = 128
    let bayer = [[15, 135, 45, 165], [195, 75, 225, 105], [60, 180, 30, 150], [240, 120, 210, 90]]
    let dithered = ImageData(imageData.width, imageData.height)
    let d = imageData.data
    var i = 0
    while i + 2 < d.count {
        dithered.data[i] = UInt8(clamping: Int(floor(Double(d[i]) * 0.299 + Double(d[i + 1]) * 0.587 + Double(d[i + 2]) * 0.114)))
        i += 4
    }
    var p = 0
    while p + 3 < d.count {
        if !(d[p] == 0 && d[p + 1] == 0 && d[p + 2] == 0 && d[p + 3] == 0) {
            let x = (p / 4) % imageData.width, y = (p / 4) / imageData.width
            // (Kid Pix reads the original's red here, not the grey it just made; kept.)
            let map = (Int(d[p]) + bayer[x % 4][y % 4]) / 2
            let v: UInt8 = map < threshold ? 0 : 255
            dithered.data[p] = v; dithered.data[p + 1] = v; dithered.data[p + 2] = v
            dithered.data[p + 3] = 255
        }
        p += 4
    }
    return dithered
}

/// A small repeatable random sequence (srng).
final class SRNG {
    var seed: Double
    init(_ s: Double = 7) { seed = s == 0 ? 7 : s }
    func next() -> Double {
        seed *= pow(2, 11) + 1
        seed += 4241
        return seed.truncatingRemainder(dividingBy: 4243) / 4243
    }
}

func srng(_ seed: Double = 7) -> SRNG { SRNG(seed) }

func bresenham(_ x1i: Int, _ y1i: Int, _ x2: Int, _ y2: Int, _ callback: (Int, Int) -> Void) {
    var x1 = x1i, y1 = y1i
    var dx = x2 - x1, sx = 1, dy = y2 - y1, sy = 1
    var space = 0
    let spacing = 3
    if dx < 0 { sx = -1; dx = -dx }
    if dy < 0 { sy = -1; dy = -dy }
    dx <<= 1
    dy <<= 1
    if dy < dx {
        var fraction = dy - (dx >> 1)
        while x1 != x2 {
            if fraction >= 0 { y1 += sy; fraction -= dx }
            fraction += dy
            x1 += sx
            if space == spacing { callback(x1, y1); space = 0 } else { space += 1 }
        }
    } else {
        var fraction = dx - (dy >> 1)
        while y1 != y2 {
            if fraction >= 0 { x1 += sx; fraction -= dy }
            fraction += dx
            y1 += sy
            if space == spacing { callback(x1, y1); space = 0 } else { space += 1 }
        }
    }
    callback(x1, y1)
}

struct RGBA255: Equatable { var r: Int, g: Int, b: Int, a: Int }

func color2json(_ color: String) -> RGBA255 {
    let c = CSS.color(color)
    return RGBA255(r: Int((c.r * 255).rounded()), g: Int((c.g * 255).rounded()), b: Int((c.b * 255).rounded()), a: Int((c.a * 255).rounded()))
}

func colorsEqual(_ a: RGBA255, _ b: RGBA255) -> Bool { a == b }

func colorNearWhite(_ c: RGBA255) -> Bool {
    let basegrey = 221
    return c.r > basegrey && c.g > basegrey && c.b > basegrey && c.a > 235
}

func clamp(_ v: Double, _ lo: Double, _ hi: Double) -> Double { min(max(v, lo), hi) }
func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }
func invlerp(_ a: Double, _ b: Double, _ v: Double) -> Double { (v - a) / (b - a) }
func remap(_ imin: Double, _ imax: Double, _ omin: Double, _ omax: Double, _ v: Double) -> Double {
    lerp(omin, omax, invlerp(imin, imax, v))
}

func createFeatherGradient(_ radius: Double, _ hardness: Double) -> CanvasGradient {
    let inner = min(radius * hardness, radius - 1)
    let g = KP.Display.context.createRadialGradient(0, 0, inner, 0, 0, radius)
    g.addColorStop(0, "rgba(255, 0, 0, 0)")
    g.addColorStop(1, "rgba(0, 0, 255, 1)")
    return g
}

func getCubicBezierXYatPercent(_ s: [Double], _ c1: [Double], _ c2: [Double], _ e: [Double], _ t: Double) -> Ev {
    Ev(type: "", _x: CubicN(t, s[0], c1[0], c2[0], e[0]), _y: CubicN(t, s[1], c1[1], c2[1], e[1]))
}

func CubicN(_ T: Double, _ a: Double, _ b: Double, _ c: Double, _ d: Double) -> Double {
    let t2 = T * T, t3 = t2 * T
    return a + (-a * 3 + T * (3 * a - a * T)) * T + (3 * b + T * (-6 * b + b * 3 * T)) * T + (c * 3 - c * 3 * T) * t2 + d * t3
}

func bezierLength(_ s: [Double], _ c1: [Double], _ c2: [Double], _ e: [Double]) -> Double {
    var len = 0.0
    var last = getCubicBezierXYatPercent(s, c1, c2, e, 0)
    for i in 1...200 {
        let p = getCubicBezierXYatPercent(s, c1, c2, e, Double(i) / 200)
        len += distanceBetween(last, p)
        last = p
    }
    return len
}

func getRandomFloat(_ lo: Double, _ hi: Double) -> Double { JS.random() * (hi - lo) + lo }

func getRandomInt(_ lo0: Double, _ hi0: Double) -> Int {
    let lo = ceil(lo0), hi = floor(hi0)
    return Int(floor(JS.random() * (hi - lo) + lo))
}

func flattenImage(_ imageData: ImageData) -> ImageData {
    var i = 0
    while i + 3 < imageData.data.count {
        if imageData.data[i + 3] == 0 {
            imageData.data[i] = 255; imageData.data[i + 1] = 255; imageData.data[i + 2] = 255; imageData.data[i + 3] = 255
        }
        i += 4
    }
    return imageData
}

func getRandomLetter() -> String {
    let possible = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789")
    return String(possible[Int(floor(JS.random() * Double(possible.count)))])
}

func makePatternFromImage(_ image: ImageSource) -> CanvasPattern? {
    let c = Canvas2D(KP.Display.canvas.width, KP.Display.canvas.height)
    c.fillStyle = "white"
    c.fillRect(0, 0, Double(c.width), Double(c.height))
    let xOffset = Double(KP.Display.canvas.width) / 2 - Double(image.width)
    let yOffset = Double(KP.Display.canvas.height) / 2 - Double(image.height)
    c.imageSmoothingEnabled = false
    c.drawImage(image, xOffset, yOffset, Double(image.width * 2), Double(image.height * 2))
    return c.createPattern(c, "no-repeat")
}
