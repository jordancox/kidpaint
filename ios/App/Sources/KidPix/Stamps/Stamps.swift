// js/stamps/stamps.js: a letter or symbol drawn as a stamp, mirrored or upside down with the switches.
import Foundation

extension KP.Stamps {
    nonisolated(unsafe) static var currentFace = "sans-serif"
    nonisolated(unsafe) static var page = 0
    /// KiddoPaint.Stamps.grouping, set by the stamp pages (only its page count is used here).
    nonisolated(unsafe) static var groupingPages = 1

    static func stamp(_ stamp0: String?, _ alt: Bool, _ ctrl: Bool, _ size: Double, _ shiftAmount: Double, _ color: String?) -> Canvas2D {
        let stamp = stamp0 ?? ""
        let w = max(size + (size * 0.05), 24)
        var h = max(size + (size * 0.05), 24)
        h += 0.15 * h // prevent clipping on bottom
        let contextBrush = Canvas2D(Int(w), Int(h))
        let canvasHeight = Double(contextBrush.height)
        contextBrush.font = "\(jsNumber(size))px \(currentFace)"
        if let color { // chrome & safari compat hack
            contextBrush.fillStyle = .css(color)
        }
        contextBrush.save()
        if ctrl && alt {
            contextBrush.scale(-1, 1)
            contextBrush.scale(1, -1)
            contextBrush.translate(-size, -size)
            contextBrush.fillText(stamp, 0, size - (0.15 * canvasHeight))
        } else if ctrl {
            contextBrush.scale(1, -1)
            contextBrush.fillText(stamp, 0, -0.15 * canvasHeight)
        } else if alt {
            contextBrush.translate(size, size)
            contextBrush.scale(-1, 1)
            contextBrush.fillText(stamp, 0, 0)
        } else {
            contextBrush.fillText(stamp, 0, size)
        }
        contextBrush.restore()
        if shiftAmount != 0 {
            hueShift(contextBrush, contextBrush, shiftAmount)
        }
        return contextBrush
    }

    static func nextPage() {
        page += 1
        if page > groupingPages {
            page = 1
        }
    }

    static func prevPage() {
        page -= 1
        if page < 1 {
            page = groupingPages
        }
    }
}

/// A number as JavaScript writes it in a string: 48 not 48.0.
func jsNumber(_ v: Double) -> String {
    v == v.rounded() && abs(v) < 1e15 ? String(Int(v)) : String(v)
}
