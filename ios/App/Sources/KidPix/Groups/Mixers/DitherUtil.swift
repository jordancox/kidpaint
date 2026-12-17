// js/util/dither.js: CanvasDither (github.com/NielsLeenheer/CanvasDither), which turns a picture into black and
// white dots. The Electric Mixer's DITHER and THRESHOLD effects use it. As in JavaScript, every method but bayer
// changes the picture it is given and returns it; numbers stored into pixels are clamped and rounded as a
// Uint8ClampedArray does, and writes past the end of the picture are dropped.
import Foundation

final class CanvasDither: Sendable {
    /// Change the image to grayscale
    func grayscale(_ image: ImageData) -> ImageData {
        image.data.withUnsafeMutableBufferPointer { d in
            var i = 0
            while i < d.count {
                let luminance = (Double(d[i]) * 0.299) + (Double(d[i + 1]) * 0.587) + (Double(d[i + 2]) * 0.114)
                let v = u8(luminance)
                d[i] = v; d[i + 1] = v; d[i + 2] = v
                i += 4
            }
        }
        return image
    }

    /// Change the image to black and white using a simple threshold (0-255)
    func threshold(_ image: ImageData, _ threshold: Double) -> ImageData {
        image.data.withUnsafeMutableBufferPointer { d in
            var i = 0
            while i < d.count {
                let luminance = (Double(d[i]) * 0.299) + (Double(d[i + 1]) * 0.587) + (Double(d[i + 2]) * 0.114)
                let value: UInt8 = luminance < threshold ? 0 : 255
                d[i] = value; d[i + 1] = value; d[i + 2] = value
                i += 4
            }
        }
        return image
    }

    /// Change the image to black and white using the Bayer algorithm (a new picture; the alpha is kept)
    func bayer(_ image: ImageData, _ threshold: Double) -> ImageData {
        let thresholdMapA = [
            [15, 135, 45, 165],
            [195, 75, 225, 105],
            [60, 180, 30, 150],
            [240, 120, 210, 90],
        ]
        let thresholdMap = thresholdMapA.map { $0.map(Double.init) }

        let ret = ImageData(image.width, image.height)
        let width = image.width
        image.data.withUnsafeBufferPointer { s in
            ret.data.withUnsafeMutableBufferPointer { d in
                var i = 0
                while i < s.count {
                    let luminance = (Double(s[i]) * 0.299) + (Double(s[i + 1]) * 0.587) + (Double(s[i + 2]) * 0.114)
                    let x = i / 4 % width
                    let y = i / 4 / width
                    // (indexed [x][y], across the map's rows, as Kid Pix does)
                    let map = ((luminance + thresholdMap[x % 4][y % 4]) / 2).rounded(.down)
                    let value: UInt8 = map < threshold ? 0 : 255
                    d[i] = value; d[i + 1] = value; d[i + 2] = value
                    d[i + 3] = s[i + 3]
                    i += 4
                }
            }
        }
        return ret
    }

    /// Change the image to black and white using the Floyd-Steinberg algorithm
    func floydsteinberg(_ image: ImageData) -> ImageData {
        let width = image.width
        var luminance = [UInt8](repeating: 0, count: image.width * image.height)
        image.data.withUnsafeMutableBufferPointer { d in
            luminance.withUnsafeMutableBufferPointer { lum in
                var l = 0, i = 0
                while i < d.count {
                    lum[l] = u8((Double(d[i]) * 0.299) + (Double(d[i + 1]) * 0.587) + (Double(d[i + 2]) * 0.114))
                    l += 1; i += 4
                }
                /// luminance[k] += v, dropped past the end, as a typed array does.
                func add(_ k: Int, _ v: Int) {
                    if k < lum.count { lum[k] = UInt8(clamping: Int(lum[k]) + v) }
                }
                l = 0; i = 0
                while i < d.count {
                    let value = lum[l] < 129 ? 0 : 255
                    let error = Int((Double(Int(lum[l]) - value) / 16).rounded(.down))
                    let v = UInt8(value)
                    d[i] = v; d[i + 1] = v; d[i + 2] = v

                    add(l + 1, error * 7)
                    add(l + width - 1, error * 3)
                    add(l + width, error * 5)
                    add(l + width + 1, error * 1)
                    l += 1; i += 4
                }
            }
        }
        return image
    }

    /// Change the image to black and white using the Atkinson algorithm
    func atkinson(_ image: ImageData) -> ImageData {
        let width = image.width
        var luminance = [UInt8](repeating: 0, count: image.width * image.height)
        image.data.withUnsafeMutableBufferPointer { d in
            luminance.withUnsafeMutableBufferPointer { lum in
                var l = 0, i = 0
                while i < d.count {
                    lum[l] = u8((Double(d[i]) * 0.299) + (Double(d[i + 1]) * 0.587) + (Double(d[i + 2]) * 0.114))
                    l += 1; i += 4
                }
                func add(_ k: Int, _ v: Int) {
                    if k < lum.count { lum[k] = UInt8(clamping: Int(lum[k]) + v) }
                }
                l = 0; i = 0
                while i < d.count {
                    let value = lum[l] < 129 ? 0 : 255
                    let error = Int((Double(Int(lum[l]) - value) / 8).rounded(.down))
                    let v = UInt8(value)
                    d[i] = v; d[i + 1] = v; d[i + 2] = v

                    add(l + 1, error)
                    add(l + 2, error)
                    add(l + width - 1, error)
                    add(l + width, error)
                    add(l + width + 1, error)
                    add(l + 2 * width, error)
                    l += 1; i += 4
                }
            }
        }
        return image
    }
}

let Dither = CanvasDither()
