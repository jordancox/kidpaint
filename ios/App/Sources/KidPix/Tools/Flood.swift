// js/tools/flood.js: the paint bucket. Fills the patch of one colour under the finger (or, with the second-colour
// switch, every pixel of that colour in the picture), then lays the chosen texture over just those pixels.
extension KP.Tools.Toolbox {
    final class Flood: KPTool {
        var gcop = "destination-in"
        var texture: (String) -> Style = { _ in KP.Textures.Solid(KP.Current.color) }

        func mousedown(_ ev: Ev) {
            if KP.Current.modifiedAlt {
                canvasWideReplace(ev)
            } else {
                boundedFill(ev)
            }
        }

        func canvasWideReplace(_ ev: Ev) {
            KP.Sounds.flood()
            let W = KP.Display.canvas.width, H = KP.Display.canvas.height
            let x = Int(ev._x), y = Int(ev._y)
            guard x >= 0, y >= 0, x < W, y < H else { return }
            let pixels = KP.Display.main_context.getImageData(0, 0, W, H)
            let changedPixels = ImageData(W, H)
            let linear_cords = (y * W + x) * 4
            let d = pixels.data
            let original_color = RGBA255(r: Int(d[linear_cords]), g: Int(d[linear_cords + 1]), b: Int(d[linear_cords + 2]),
                                         a: Int(d[linear_cords + 3]))
            let color = color2json(KP.Current.color)
            if colorsEqual(color, original_color) {
                return
            }
            let o = (UInt8(original_color.r), UInt8(original_color.g), UInt8(original_color.b), UInt8(original_color.a))
            let c = (UInt8(clamping: color.r), UInt8(clamping: color.g), UInt8(clamping: color.b), UInt8(clamping: color.a))
            var i = 0
            while i < d.count {
                if d[i] == o.0 && d[i + 1] == o.1 && d[i + 2] == o.2 && d[i + 3] == o.3 {
                    changedPixels.data[i] = c.0
                    changedPixels.data[i + 1] = c.1
                    changedPixels.data[i + 2] = c.2
                    changedPixels.data[i + 3] = c.3
                }
                i += 4
            }
            finish(changedPixels)
        }

        func boundedFill(_ ev: Ev) {
            KP.Sounds.flood()
            let W = KP.Display.canvas.width, H = KP.Display.canvas.height
            var x = Int(ev._x), y = Int(ev._y)
            guard x >= 0, y >= 0, x < W, y < H else { return }
            var pixel_stack: [(x: Int, y: Int)] = [(x, y)]
            var head = 0   // pixel_stack.shift(), without moving the array
            var touched: [Int] = []
            // read from main_context for underlying pixels
            let pixels = KP.Display.main_context.getImageData(0, 0, W, H)
            let changedPixels = ImageData(W, H)
            var linear_cords = (y * W + x) * 4
            let original_color = RGBA255(r: Int(pixels.data[linear_cords]), g: Int(pixels.data[linear_cords + 1]),
                                         b: Int(pixels.data[linear_cords + 2]), a: Int(pixels.data[linear_cords + 3]))
            let color = color2json(KP.Current.color)
            if colorsEqual(color, original_color) {
                return
            }
            let o = (UInt8(original_color.r), UInt8(original_color.g), UInt8(original_color.b), UInt8(original_color.a))
            let c = (UInt8(clamping: color.r), UInt8(clamping: color.g), UInt8(clamping: color.b), UInt8(clamping: color.a))
            pixels.data.withUnsafeMutableBufferPointer { p in
                func isOriginal(_ l: Int) -> Bool {
                    // Reads past either end of the picture are undefined on the web, which never equals a colour.
                    l >= 0 && l + 3 < p.count && p[l] == o.0 && p[l + 1] == o.1 && p[l + 2] == o.2 && p[l + 3] == o.3
                }
                while head < pixel_stack.count {
                    let new_pixel = pixel_stack[head]
                    head += 1
                    x = new_pixel.x
                    y = new_pixel.y
                    linear_cords = (y * W + x) * 4
                    while true {
                        let ok = y >= 0
                        y -= 1
                        if !(ok && isOriginal(linear_cords)) { break }
                        linear_cords -= W * 4
                    }
                    linear_cords += W * 4
                    y += 1
                    var reached_left = false
                    var reached_right = false
                    while true {
                        let ok = y < H
                        y += 1
                        if !(ok && isOriginal(linear_cords)) { break }
                        p[linear_cords] = c.0
                        p[linear_cords + 1] = c.1
                        p[linear_cords + 2] = c.2
                        p[linear_cords + 3] = c.3
                        touched.append(linear_cords)
                        if x > 0 {
                            if isOriginal(linear_cords - 4) {
                                if !reached_left {
                                    pixel_stack.append((x - 1, y))
                                    reached_left = true
                                }
                            } else if reached_left {
                                reached_left = false
                            }
                        }
                        if x < W - 1 {
                            if isOriginal(linear_cords + 4) {
                                if !reached_right {
                                    pixel_stack.append((x + 1, y))
                                    reached_right = true
                                }
                            } else if reached_right {
                                reached_right = false
                            }
                        }
                        linear_cords += W * 4
                    }
                    if head > 4096 && head * 2 > pixel_stack.count {
                        pixel_stack.removeFirst(head)
                        head = 0
                    }
                }
            }
            for l in touched {
                changedPixels.data[l] = c.0
                changedPixels.data[l + 1] = c.1
                changedPixels.data[l + 2] = c.2
                changedPixels.data[l + 3] = c.3
            }
            finish(changedPixels)
        }

        private func finish(_ changedPixels: ImageData) {
            let ctx = KP.Display.context
            ctx.putImageData(changedPixels, 0, 0)
            ctx.globalCompositeOperation = gcop
            ctx.fillStyle = texture(KP.Current.color)
            ctx.fillRect(0, 0, Double(KP.Display.canvas.width), Double(KP.Display.canvas.height))
            ctx.globalCompositeOperation = "source-over"
            KP.Display.saveMain() // corrupts alpha
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let Flood = Toolbox.Flood()
}
