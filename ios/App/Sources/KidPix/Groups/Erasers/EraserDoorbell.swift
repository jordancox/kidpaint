// js/tools/eraser-doorbell.js ("Slip-Sliding Away"): a tap rings the doorbell; when the ding-dong ends, the picture
// splits down the middle and slides away like two doors (with a creak), showing a big hidden picture behind, in
// negative, with a face in the middle; then that slides away too (with a "wow"), leaving a blank page.
import CoreGraphics
import Foundation
import ImageIO

extension KP.Tools.Toolbox {
    final class Doorbell: KPTool {
        var isDown = false
        var leftside: ImageData?
        var rightside: ImageData?
        var centerGraphic = [
            "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAPoAAADIAQAAAADpJcE2AAAABGdBTUEAALGPC/xhBQAAACBjSFJNAAB6JgAAgIQAAPoAAACA6AAAdTAAAOpgAAA6mAAAF3CculE8AAAAAmJLR0QAAd2KE6QAAAAHdElNRQflCAMBLh5YUprGAAAA3ElEQVRYw+3YPQ6DMAyG4Q8xMPYI3KS5WEU4Wo7CERg9INwB0jb87S+ql0joWSJjy7GEitp9woM4SbX7jAZtv5zV2WUJoBmKrPV8sGYOCGxbRSMUlDl6JB4IknzU6+eXe8JBNHVYsNxuzqAyJFhizpIIbCd5oE25FbPBvnXdAxTljwM5bXcGCmjwmcTcRAXfLnc6wxCAbgOKQfhwKqaB6uiFggBrfpqBC5pBUphy+XfiAtXuxTKCBopvm2c8E0QTFSjmOx4sgjhA7kkKbqf7RwSQgnu6XAYjwD/o8QYamlM2v+DGWAAAACV0RVh0ZGF0ZTpjcmVhdGUAMjAyMS0wOC0wM1QwMTo0NjowOCswMDowMGhjP2IAAAAldEVYdGRhdGU6bW9kaWZ5ADIwMjEtMDgtMDNUMDE6NDY6MDgrMDA6MDAZPofeAAAAAElFTkSuQmCC",
            "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAPEAAAC9AQAAAABKKqazAAAABGdBTUEAALGPC/xhBQAAACBjSFJNAAB6JgAAgIQAAPoAAACA6AAAdTAAAOpgAAA6mAAAF3CculE8AAAAAmJLR0QAAd2KE6QAAAAHdElNRQflCAMBLiXpWXPiAAABOklEQVRYw9XYMXKFIBCA4d+hsOQIHMWLOYTMu5hH4QiUFExIoUEx+JKOhcbis3CdZXcBykrHU3maq7erUL8nzdEO41gY1bGzX/Um0ldITBEVUJ7Zj+YqoIIF9JaYItIcvaEdwAIWec5S9p9xg7k98qPUt9lzzfPePkVUOOuC+Yyl2A3hezwqfwE6pyNeQY55hUt9mOI9Rfq6hfXSF4xr5Y9gb8crx/d+oPJe39LRL8bxvV9Uft+fXf2hn0hxXZJjzufwuAzjZ3wXb8bfycs8c3ojf+R6e54U5BhXn89+1bvOzgoq7ys9xCPaVbicL5/m944u/nzw9/kBPiIqbzzM752ddNSHN/cjXV36/ct/7mfqvibMsbe+NpD/FLeygiCfck7VPHG7Z+rsOmcPS/X5rzyOS/+/4vPzjX8DdoGgLPOs1MUAAAAldEVYdGRhdGU6Y3JlYXRlADIwMjEtMDgtMDNUMDE6NDY6MDgrMDA6MDBoYz9iAAAAJXRFWHRkYXRlOm1vZGlmeQAyMDIxLTA4LTAzVDAxOjQ2OjA4KzAwOjAwGT6H3gAAAABJRU5ErkJggg==",
        ]

        func mousedown(_ ev: Ev) {
            isDown = true

            let mw = KP.Display.main_canvas.width, mh = KP.Display.main_canvas.height
            // main_canvas.width / 2: getImageData's arguments are whole numbers on the web (a .5 is cut off).
            leftside = KP.Display.main_context.getImageData(0, 0, Int(Double(mw) / 2), mh)
            rightside = KP.Display.main_context.getImageData(Int(Double(mw) / 2), 0, Int(Double(mw) / 2), mh)
            animate(ev)
        }

        func mousemove(_ ev: Ev) {}

        func mouseup(_ ev: Ev) {
            if isDown {
                isDown = false
                leftside = nil
                rightside = nil
            }
        }

        func animate(_ ev: Ev) {
            guard let leftside, let rightside else { return }
            var iter = 1.0
            let right = flattenImage(rightside)
            let left = flattenImage(leftside)
            let mw = Double(KP.Display.main_canvas.width), mh = Double(KP.Display.main_canvas.height)
            let bnim = KP.Display.bnimContext, anim = KP.Display.animContext

            bnim.fillStyle = "white"
            bnim.fillRect(0, 0, mw, mh)
            // (Kid Pix draws these two pictures in their onload, a moment later; here they are ready at once. They sit
            // under the doors, so nothing shows the difference.)
            let image = KPImage.named(KP.Tools.EraserHiddenPicture.hiddenPictures.random())
            if image.width > 0, image.height > 0 {
                let cw = Double(KP.Display.canvas.width), ch = Double(KP.Display.canvas.height)
                let wrh = Double(image.width) / Double(image.height)
                var newWidth = cw
                var newHeight = newWidth / wrh
                if newHeight > ch {
                    newHeight = ch
                    newWidth = newHeight * wrh
                }
                let xOffset = newWidth < cw ? ((cw - newWidth) / 2) : 0
                let yOffset = newHeight < ch ? ((ch - newHeight) / 2) : 0
                bnim.imageSmoothingEnabled = false
                bnim.save()
                bnim.drawImage(image, xOffset, yOffset, newWidth, newHeight)
                bnim.globalCompositeOperation = "difference"
                bnim.fillStyle = "white"
                bnim.fillRect(0, 0, mw, mh)
                bnim.globalCompositeOperation = "source-over"
                bnim.restore()

                let cimage = dataURLImage(centerGraphic.random())
                let cxOffset = cw / 2 - Double(cimage.width)
                let cyOffset = ch / 2 - Double(cimage.height)
                bnim.drawImage(cimage, cxOffset, cyOffset, Double(cimage.width * 2), Double(cimage.height * 2))
            }

            anim.putImageData(left, 0, 0)
            anim.putImageData(right, Int(mw / 2), 0)
            KP.Display.clearAll()

            KP.Sounds.Library.pplaySingle("doordingdong") { [self] in
                KP.Sounds.Library.playSingle("doorcreak") // estimated duration: 2.153560 sec
                var intervalID: Int?

                func drawSlideOut() {
                    let totalIter = 107.0 // 107 frames
                    let step = (mw / 2) / totalIter

                    KP.Display.clearAnim()
                    // putImageData's place is whole numbers on the web: the fraction is cut off (toward zero).
                    anim.putImageData(left, Int(0 - (iter * step)), 0)
                    anim.putImageData(right, Int((mw / 2) + (iter * step)), 0)
                    iter += 1
                    if iter > totalIter {
                        JS.clearInterval(intervalID)
                        KP.Display.clearAnim()
                        animatenext(ev)
                    }
                }

                intervalID = JS.setInterval(drawSlideOut, 20) // 20ms frames
                drawSlideOut()
            }
        }

        func animatenext(_ ev: Ev) {
            KP.Sounds.Library.playSingle("doorwow") // estimated duration: 1.337959 sec

            var iter = 1.0
            let mw = Double(KP.Display.main_canvas.width), mh = KP.Display.main_canvas.height
            let half = Int(mw / 2)
            let anim = KP.Display.animContext

            let left = KP.Display.bnimContext.getImageData(0, 0, half, mh)
            let right = KP.Display.bnimContext.getImageData(half, 0, half, mh)

            anim.putImageData(left, 0, 0)
            anim.putImageData(right, half, 0)

            KP.Display.clearBnim()

            var intervalID: Int?

            func drawSlideOut() {
                let totalIter = 67.0 // 67 frames
                let step = (mw / 2) / totalIter

                KP.Display.clearAnim()
                anim.putImageData(left, Int(0 - (iter * step)), 0)
                anim.putImageData(right, Int((mw / 2) + (iter * step)), 0)
                iter += 1
                if iter > totalIter {
                    JS.clearInterval(intervalID)
                    KP.Display.clearAnim()
                }
            }

            intervalID = JS.setInterval(drawSlideOut, 20) // 20ms frames
            drawSlideOut()
        }
    }
}

extension KP.Tools {
    nonisolated(unsafe) static let Doorbell = Toolbox.Doorbell()
}

/// A picture written into the code as a data: URL (the doorbell's faces).
fileprivate func dataURLImage(_ url: String) -> KPImage {
    guard let comma = url.firstIndex(of: ","), let data = Data(base64Encoded: String(url[url.index(after: comma)...])),
          let src = CGImageSourceCreateWithData(data as CFData, nil) else { return KPImage(nil) }
    return KPImage(CGImageSourceCreateImageAtIndex(src, 0, nil))
}
