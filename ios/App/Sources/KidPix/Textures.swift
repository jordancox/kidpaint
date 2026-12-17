// JS Kid Pix's js/textures/textures.js and js/textures/gco.js: the little repeating patterns the pencil, line, box,
// circle and paint bucket fill with, under the same names. Each draws its tile pixel by pixel, as the original does.
// One change for speed only: Solid gives the colour itself rather than a one-pixel tile of it (same pixels).
import CoreGraphics
import Foundation

extension KP {
    enum Textures {
        /// A tile w×h, drawn by `draw`, made into a repeating pattern (document.createElement('canvas') + createPattern).
        private static func tile(_ w: Int, _ h: Int, _ draw: (Canvas2D) -> Void) -> Style {
            let c = Canvas2D(w, h)
            c.beginPath()
            draw(c)
            return .pat(KP.Display.context.createPattern(c, "repeat"))
        }

        private static func canvas(_ w: Int, _ h: Int, _ draw: (Canvas2D) -> Void) -> Canvas2D {
            let c = Canvas2D(w, h)
            c.beginPath()
            draw(c)
            return c
        }

        static func Solid(_ color1: String? = nil) -> Style { .css(color1 ?? "black") }

        static func Partial1(_ color1: String? = nil) -> Style {
            tile(4, 2) { c in
                c.fillStyle = .css(color1 ?? "black")
                c.fillRect(0, 0, 2, 1)
                c.fillRect(1, 1, 3, 1)
                c.fillRect(3, 0, 1, 1)
            }
        }

        static func Partial2(_ color1: String? = nil) -> Style {
            tile(2, 2) { c in
                c.fillStyle = .css(color1 ?? "black")
                c.fillRect(0, 0, 1, 1)
                c.fillRect(1, 1, 1, 1)
            }
        }

        static func Partial3(_ color1: String? = nil) -> Style {
            tile(2, 2) { c in
                c.fillStyle = .css(color1 ?? "black")
                c.fillRect(0, 0, 1, 1)
            }
        }

        static func PartialSquares(_ color1: String? = nil) -> Style {
            tile(16, 16) { c in
                c.strokeStyle = .css(color1 ?? "black")
                c.rect(0, 0, 12.5, 12.5)
                c.stroke()
            }
        }

        static func PartialArtifactAlias(_ color1: String? = nil) -> Style {
            tile(4, 2) { c in
                c.strokeStyle = .css(color1 ?? "black")
                c.rect(0, 0, 4.5, 2.5)
                c.stroke()
            }
        }

        static func RSolid(_ unused: String? = nil) -> Style { Solid(KP.Colors.randomAllColor()) }

        static func HueSolid(_ hue: Double) -> String { "hsl(\(hue), 100%, 55%)" }

        static func None(_ unused: String? = nil) -> Style { tile(1, 1) { _ in } }

        static func Stripes(_ color1: String? = nil) -> Style {
            tile(4, 4) { c in
                c.fillStyle = .css(color1 ?? "black")
                if KP.Current.modifiedAlt {
                    c.fillRect(1, 0, 1, 1)
                    c.fillRect(2, 1, 1, 1)
                    c.fillRect(3, 2, 1, 1)
                    c.fillRect(0, 3, 1, 1)
                } else {
                    c.fillRect(0, 2, 1, 1)
                    c.fillRect(1, 1, 1, 1)
                    c.fillRect(2, 0, 1, 1)
                    c.fillRect(3, 3, 1, 1)
                }
            }
        }

        static func Speckles(_ color1: String? = nil) -> Style {
            tile(8, 8) { c in
                c.fillStyle = .css(color1 ?? "black")
                c.fillRect(1, 0, 2, 2)
                c.fillRect(4, 0, 2, 1)
                c.fillRect(6, 1, 2, 2)
                c.fillRect(2, 3, 2, 2)
                c.fillRect(5, 4, 2, 2)
                c.fillRect(0, 5, 2, 2)
                c.fillRect(4, 7, 2, 1)
            }
        }

        /// The tiles drawn as a list of rectangles filled together.
        private static func rects(_ w: Int, _ h: Int, _ color1: String?, _ rs: [(Double, Double, Double, Double)]) -> Style {
            tile(w, h) { c in
                c.fillStyle = .css(color1 ?? "black")
                for r in rs { c.rect(r.0, r.1, r.2, r.3) }
                c.fill()
                c.closePath()
            }
        }

        static func Bubbles(_ color1: String? = nil) -> Style {
            rects(8, 8, color1, [(2, 0, 5, 1), (0, 1, 2, 1), (3, 1, 3, 1), (7, 1, 1, 1), (1, 2, 2, 3), (0, 3, 2, 3), (6, 2, 1, 3),
                                 (7, 3, 1, 3), (3, 5, 3, 1), (2, 6, 1, 2), (3, 7, 4, 1), (5, 6, 2, 1)])
        }

        static func Thatch(_ color1: String? = nil) -> Style {
            rects(8, 8, color1, [(2, 1, 5, 1), (4, 0, 1, 4), (3, 0, 3, 3), (7, 0, 1, 1), (7, 0, 1, 1), (1, 2, 1, 1), (0, 3, 1, 5),
                                 (1, 4, 1, 3), (1, 4, 1, 3), (2, 5, 1, 1), (3, 6, 1, 1), (4, 7, 1, 1), (5, 4, 1, 1), (6, 5, 1, 1),
                                 (7, 6, 1, 1), (7, 4, 1, 2)])
        }

        static func Shingles(_ color1: String? = nil) -> Style {
            rects(8, 8, color1, [(0, 0, 5, 1), (2, 1, 1, 2), (1, 3, 1, 1), (0, 4, 1, 1), (3, 3, 1, 1), (4, 4, 4, 1), (6, 5, 1, 2),
                                 (5, 7, 1, 1), (7, 7, 1, 1)])
        }

        static func Diamond(_ color1: String? = nil) -> Style {
            var rs: [(Double, Double, Double, Double)] = []
            var startx = 3.0, starty = 0.0
            while starty < 4 {
                for i in 0..<4 { rs.append((startx + Double(i), starty + Double(i), 1, 1)) }
                startx -= 1; starty += 1
            }
            return rects(8, 8, color1, rs)
        }

        static func Ribbon(_ color1: String? = nil) -> Style {
            rects(8, 8, color1, [(4, 1, 1, 1), (3, 2, 1, 1), (2, 3, 1, 1), (6, 5, 1, 1), (7, 6, 1, 1), (0, 7, 1, 1)])
        }

        static func Sand(_ color1: String? = nil) -> Style {
            rects(8, 8, color1, [(0, 0, 1, 1), (5, 1, 1, 1), (2, 2, 1, 1), (7, 3, 1, 1), (3, 4, 1, 1), (6, 5, 1, 1), (1, 6, 1, 1),
                                 (4, 7, 1, 1)])
        }

        static func Brick(_ color1: String? = nil) -> Style {
            rects(8, 8, color1, [(0, 0, 1, 3), (0, 3, 8, 1), (4, 4, 1, 3), (0, 7, 8, 1)])
        }

        static func Chevron(_ color1: String? = nil) -> Style {
            rects(8, 5, color1, [(0, 0, 1, 1), (1, 1, 1, 1), (2, 2, 1, 1), (3, 3, 1, 1), (4, 4, 1, 1), (5, 3, 1, 1), (6, 2, 1, 1),
                                 (7, 1, 1, 1)])
        }

        static func Stairs(_ color1: String? = nil) -> Style {
            rects(8, 8, color1, [(0, 0, 5, 1), (4, 1, 1, 4), (5, 4, 3, 1), (0, 4, 1, 4)])
        }

        static func Cross(_ color1: String? = nil) -> Style {
            var rs: [(Double, Double, Double, Double)] = []
            for i in 0..<8 { rs.append((Double(i), Double(i), 1, 1)) }
            for i in 1..<8 { rs.append((Double(i), Double(8 - i), 1, 1)) }
            return rects(8, 8, color1, rs)
        }

        static func DiagBrick(_ color1: String? = nil) -> Style {
            rects(8, 8, color1, [(2, 0, 1, 1), (1, 1, 1, 1), (0, 2, 1, 2), (1, 3, 1, 1), (2, 4, 1, 1), (3, 5, 3, 1), (4, 6, 1, 1),
                                 (3, 7, 1, 1), (6, 4, 1, 1), (7, 3, 1, 1)])
        }

        static func CornerStair(_ color1: String? = nil) -> Style {
            if KP.Current.modifiedCtrl {
                return rects(8, 8, color1, [(0, 0, 6, 2), (0, 2, 4, 2), (0, 4, 2, 2)])
            }
            return rects(8, 8, color1, [(2, 6, 6, 2), (4, 4, 4, 2), (6, 2, 2, 2)])
        }

        static func Houndstooth(_ color1: String? = nil) -> Style {
            rects(9, 11, color1, [(0, 4, 1, 2), (1, 3, 1, 2), (6, 0, 1, 1), (5, 1, 2, 1), (2, 2, 7, 1), (2, 3, 6, 1), (2, 4, 5, 2),
                                  (2, 6, 7, 1), (8, 5, 1, 1), (4, 7, 2, 1), (3, 8, 2, 1), (2, 9, 2, 1), (2, 10, 1, 1)])
        }

        static func Rainbow(_ unused: String? = nil) -> Style {
            tile(35, 20) { ctx in
                for (i, col) in ["red", "orange", "yellow", "green", "lightblue", "blue", "purple"].enumerated() {
                    ctx.fillStyle = .css(col)
                    ctx.fillRect(Double(i * 5), 0, Double(i * 5 + 5), 20)
                }
            }
        }

        static func RainbowBar(_ unused: String? = nil) -> Style {
            let size = 50 * KP.Current.scaling
            let canvas = Canvas2D(Int(size * 2), Int(size * 2))
            let gradient = canvas.createLinearGradient(10, 0, size * 2, 0)
            gradient.addColorStop(0, "red")
            gradient.addColorStop(1.0 / 6, "orange")
            gradient.addColorStop(2.0 / 6, "yellow")
            gradient.addColorStop(3.0 / 6, "green")
            gradient.addColorStop(4.0 / 6, "blue")
            gradient.addColorStop(5.0 / 6, "indigo")
            gradient.addColorStop(1, "violet")
            canvas.fillStyle = .gradient(gradient)
            canvas.rotate(20 * .pi / 180)
            canvas.fillRect(0, 0, size * 2, 16)
            return .pat(KP.Display.context.createPattern(canvas, "repeat"))
        }

        static func RainbowGrad(_ start: Ev?, _ end: Ev?) -> Style {
            guard let start, let end else { return None() }
            let grad = KP.Display.context.createLinearGradient(start._x, start._y, start._x, end._y)
            grad.addColorStop(0, "red")
            grad.addColorStop(1.0 / 6, "orange")
            grad.addColorStop(2.0 / 6, "yellow")
            grad.addColorStop(3.0 / 6, "green")
            grad.addColorStop(4.0 / 6, "blue")
            grad.addColorStop(5.0 / 6, "indigo")
            grad.addColorStop(1, "violet")
            return .gradient(grad)
        }

        static func BigGrid(_ unused: String? = nil) -> Style {
            let size = 64.0, hsize = size / 2
            return tile(64, 64) { c in
                c.fillStyle = "white"
                c.fillRect(0, 0, size, size)
                c.fillStyle = "black"
                c.fillRect(0, 0, hsize, hsize)
                c.fillRect(hsize, hsize, size, size)
            }
        }

        static func Screen1() -> Style { tile(2, 2) { c in c.fillStyle = "white"; c.fillRect(0, 0, 1, 1) } }
        static func Screen2() -> Style { tile(2, 2) { c in c.fillStyle = "white"; c.fillRect(1, 1, 2, 2) } }
        static func Screen3() -> Style { tile(2, 2) { c in c.fillStyle = "white"; c.fillRect(0, 1, 2, 1) } }
        static func Screen4() -> Style { tile(2, 2) { c in c.fillStyle = "white"; c.fillRect(1, 0, 1, 2) } }

        // The spray paint tiles are canvases, not patterns: the spray tool stamps them.
        private static func dots(_ color1: String?, _ pts: [(Double, Double)]) -> Canvas2D {
            canvas(16, 16) { c in
                c.fillStyle = .css(color1 ?? "black")
                for p in pts { c.fillRect(p.0, p.1, 1, 1) }
            }
        }

        static func SprayPaint2(_ color1: String? = nil) -> Canvas2D {
            dots(color1, [(7, 0), (11, 1), (2, 2), (8, 2), (5, 3), (10, 4), (14, 4), (0, 5), (6, 5), (3, 6), (9, 6), (12, 6),
                          (7, 7), (15, 7), (5, 8), (9, 8), (0, 9), (3, 9), (12, 9), (6, 10), (10, 10), (14, 10), (4, 11),
                          (1, 12), (7, 12), (10, 12), (13, 13), (4, 14), (8, 15)])
        }

        static func SprayPaint3(_ color1: String? = nil) -> Canvas2D {
            dots(color1, [(8, 2), (4, 3), (11, 3), (6, 5), (10, 5), (3, 6), (13, 6), (7, 7), (10, 8), (2, 9), (5, 10), (8, 10),
                          (12, 10), (3, 12), (6, 13), (10, 13)])
        }

        static func SprayPaint4(_ color1: String? = nil) -> Canvas2D {
            dots(color1, [(15, 0), (13, 2), (11, 4), (9, 6), (7, 8), (5, 10), (3, 12), (1, 14)])
        }

        static func SprayPaint5(_ color1: String? = nil) -> Canvas2D {
            var pts: [(Double, Double)] = []
            for y in [1.0, 4, 7, 10, 13] { for x in [1.0, 4, 7, 10, 13] { pts.append((x, y)) } }
            return dots(color1, pts)
        }

        static func SprayPaint6(_ color1: String? = nil) -> Canvas2D {
            dots(color1, [(7, 1), (4, 4), (10, 4), (1, 7), (7, 7), (13, 7), (4, 10), (10, 10), (7, 13)])
        }

        static func SprayPaint7(_ color1: String? = nil) -> Canvas2D {
            dots(color1, [(7, 0), (9, 0), (5, 1), (11, 1), (2, 2), (8, 2), (10, 2), (6, 3), (12, 3), (2, 4), (4, 4), (8, 4),
                          (10, 4), (14, 4), (0, 5), (6, 5), (12, 5), (3, 6), (9, 6), (14, 6), (2, 7), (7, 7), (11, 7), (15, 7),
                          (5, 8), (9, 8), (13, 8), (0, 9), (3, 9), (12, 9), (2, 10), (6, 10), (8, 10), (10, 10), (14, 10),
                          (4, 11), (12, 11), (1, 12), (5, 12), (7, 12), (10, 12), (3, 13), (13, 13), (4, 14), (6, 14),
                          (10, 14), (8, 15)])
        }
    }
}

// MARK: gco.js: the colour wheel and three overlapping lights the Mean Streak brush mixes

func lightMix() -> Canvas2D {
    let ctx = Canvas2D(360, 360)
    ctx.save()
    ctx.globalCompositeOperation = "lighter"
    ctx.beginPath()
    ctx.fillStyle = .css(KP.Current.color)
    ctx.arc(100, 200, 100, .pi * 2, 0, false)
    ctx.fill()
    ctx.beginPath()
    ctx.fillStyle = .css(KP.Current.altColor)
    ctx.arc(220, 200, 100, .pi * 2, 0, false)
    ctx.fill()
    ctx.beginPath()
    ctx.fillStyle = .css(KP.Current.terColor)
    ctx.arc(160, 100, 100, .pi * 2, 0, false)
    ctx.fill()
    ctx.restore()
    return ctx
}

func colorSphere() -> Canvas2D {
    let ctx = Canvas2D(360, 360)
    let width = 360.0
    let halfWidth = width / 2
    let rotate = (1.0 / 360) * .pi * 2
    let oleft = -20.0, otop = -20.0
    for n in 0...359 {
        let gradient = ctx.createLinearGradient(oleft + halfWidth, otop, oleft + halfWidth, otop + halfWidth)
        let color = HSV_RGB(H: Double((n + 300) % 360), S: 100, V: 100)
        gradient.addColorStop(0, KP.Current.modifiedToggle ? "rgba(255, 255, 255, 0)" : "rgba(0, 0, 0, 0)")
        gradient.addColorStop(0.7, "rgba(\(color.R),\(color.G),\(color.B),1)")
        gradient.addColorStop(1, "rgba(255,255,255,1)")
        ctx.beginPath()
        ctx.moveTo(oleft + halfWidth, otop)
        ctx.lineTo(oleft + halfWidth, otop + halfWidth)
        ctx.lineTo(oleft + halfWidth + 6, otop)
        ctx.fillStyle = .gradient(gradient)
        ctx.fill()
        ctx.translate(oleft + halfWidth, otop + halfWidth)
        ctx.rotate(rotate)
        ctx.translate(-(oleft + halfWidth), -(otop + halfWidth))
    }
    return ctx
}

/// Color.HSV_RGB. The original uses one variable, B, for blue and for a working value; kept, as it sets the colours.
func HSV_RGB(H h0: Double, S s0: Double, V v0: Double) -> (R: Double, G: Double, B: Double) {
    var H = h0 / 360
    let S = s0 / 100
    var V = v0 / 100
    var R = 0.0, G = 0.0, B = 0.0
    if S == 0 {
        R = (V * 255).rounded(); G = R; B = R
    } else {
        if H >= 1 { H = 0 }
        H = 6 * H
        let D = H - floor(H)
        let A = (255 * V * (1 - S)).rounded()
        B = (255 * V * (1 - (S * D))).rounded()
        let C = (255 * V * (1 - (S * (1 - D)))).rounded()
        V = (255 * V).rounded()
        switch Int(floor(H)) {
        case 0: R = V; G = C; B = A
        case 1: R = B; G = V; B = A
        case 2: R = A; G = V; B = C
        case 3: R = A; G = B; B = V
        case 4: R = C; G = A; B = V
        case 5: R = V; G = A
        default: break
        }
    }
    return (R, G, B)
}

func makeComposite(_ gco: String) -> Canvas2D {
    let ctx = Canvas2D(360, 360)
    ctx.drawImage(colorSphere(), 0, 0)
    ctx.globalCompositeOperation = gco
    ctx.drawImage(lightMix(), 0, 0)
    return ctx
}

/// makeIcon for a texture that takes a colour (makeIcon(KiddoPaint.Textures.Partial1) in the original).
func makeIcon(_ texture: (String?) -> Style) -> CGImage? { makeIcon { texture(nil) } }
