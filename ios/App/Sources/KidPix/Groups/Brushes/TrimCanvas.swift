// js/util/trim-canvas.js: cuts the see-through border off a canvas. trimCanvas3 is the one the brushes use (connect
// the dots, prints); trimAndFlattenCanvas is the same, with see-through pixels turned white (saving with Alt).
// (trimCanvas and trimCanvas2 in the same file are never called; left out.)
// MIT http://rem.mit-license.org; https://gist.github.com/timdown/021d9c8f2aabc7092df564996f5afbbf
import Foundation

private func trimRowBlank(_ imageData: ImageData, _ width: Int, _ y: Int) -> Bool {
    imageData.data.withUnsafeBufferPointer { d in
        for x in 0..<width where d[y * width * 4 + x * 4 + 3] != 0 { return false }
        return true
    }
}

private func trimColumnBlank(_ imageData: ImageData, _ width: Int, _ x: Int, _ top: Int, _ bottom: Int) -> Bool {
    imageData.data.withUnsafeBufferPointer { d in
        var y = top
        while y < bottom {
            if d[y * width * 4 + x * 4 + 3] != 0 { return false }
            y += 1
        }
        return true
    }
}

private func trimCopy(_ canvas: Canvas2D, flatten: Bool) -> Canvas2D {
    let ctx = canvas.getContext("2d")
    let width = canvas.width
    let imageData = ctx.getImageData(0, 0, canvas.width, canvas.height)
    var top = 0, bottom = imageData.height, left = 0, right = imageData.width

    while top < bottom && trimRowBlank(imageData, width, top) { top += 1 }
    while bottom - 1 > top && trimRowBlank(imageData, width, bottom - 1) { bottom -= 1 }
    while left < right && trimColumnBlank(imageData, width, left, top, bottom) { left += 1 }
    while right - 1 > left && trimColumnBlank(imageData, width, right - 1, top, bottom) { right -= 1 }

    // (A wholly empty canvas leaves nothing to cut out: the web throws there; here it gives one see-through pixel.)
    let trimmed = ctx.getImageData(left, top, right - left, bottom - top)
    let copy = Canvas2D(trimmed.width, trimmed.height)
    if flatten { _ = flattenImage(trimmed) }
    copy.putImageData(trimmed, 0, 0)
    return copy
}

func trimCanvas3(_ canvas: Canvas2D) -> Canvas2D { trimCopy(canvas, flatten: false) }

func trimAndFlattenCanvas(_ canvas: Canvas2D) -> Canvas2D { trimCopy(canvas, flatten: true) }
