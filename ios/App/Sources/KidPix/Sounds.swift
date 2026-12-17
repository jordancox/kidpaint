// Made by tools/gen_sounds.py from JS Kid Pix's js/sounds/sounds.js (commit 99c67f3427): don't edit by hand.
// Every sound by the same name as in Kid Pix: KiddoPaint.Sounds.pencil() → KP.Sounds.pencil().
import Foundation

/// Plays sound files from the app's KidPix folder. A web page's Audio: play() on one already playing carries on.
protocol KPAudio: AnyObject {
    func play(_ file: String)
    /// A new player each time, so the same sound can overlap itself (the letters).
    func playFresh(_ file: String)
    /// Plays, then calls back when it ends (the doorbell eraser's ding-dong, then its creak).
    func play(_ file: String, then: @escaping () -> Void)
}

extension KP {
    enum Sounds {
        nonisolated(unsafe) static var player: KPAudio?

        enum Library {
            nonisolated(unsafe) static var enabled = true
            static let files: [String: [String]] = [
                "explosion": ["sndmp3/kidpix-tool-eraser-tnt-explosion.wav.mp3"],
                "oops": ["sndmp3/oops0.wav.mp3", "sndmp3/oops1.wav.mp3", "sndmp3/oops2.wav.mp3", "sndmp3/oops3.wav.mp3"],
                "bubblepops": ["sndmp3/bubble-pop-2WAVSOUND.R_0004edd3.wav.mp3", "sndmp3/bubble-pop-3WAVSOUND.R_0004fccd.wav.mp3", "sndmp3/bubble-pop-4WAVSOUND.R_0004f480.wav.mp3", "sndmp3/bubble-pop-WAVSOUND.R_00050452.wav.mp3", "sndmp3/bubble-pop-WAVSOUND.R_000031f6.wav.mp3"],
                "pencil": ["sndmp3/kidpix-tool-pencil.wav.mp3"],
                "stamp": ["sndmp3/stamp0.wav.mp3"],
                "flood": ["sndmp3/flood0.wav.mp3"],
                "mainmenu": ["sndmp3/kidpix-menu-click-main-tools.wav.mp3"],
                "submenucolor": ["sndmp3/kidpix-menu-click-submenu-color.wav.mp3"],
                "submenuoption": ["sndmp3/kidpix-menu-click-submenu-options.wav.mp3"],
                "box": ["sndmp3/kidpix-tool-box-during-approx.wav.mp3"],
                "circle": ["sndmp3/kidpix-tool-circle-during-approx.wav.mp3"],
                "eraserfade": ["sndmp3/eraser-tool-fade-2WAVSOUND.R_0002f58b.wav.mp3"],
                "doordingdong": ["sndmp3/kidpix-eraser-doorbell-ding-dong.wav.mp3"],
                "doorcreak": ["sndmp3/kidpix-eraser-doorbell-door-creak.wav.mp3"],
                "doorwow": ["sndmp3/kidpix-eraser-doorbell-wwoooowwww.wav.mp3"],
                "brushbubbly": ["sndmp3/kidpix-submenu-brush-bubbly.wav.mp3"],
                "brushleakypen": ["sndmp3/kidpix-submenu-brush-leaky-pen.wav.mp3"],
                "brushzigzag": ["sndmp3/kidpix-submenu-brush-zigzag.wav.mp3"],
                "brushdots": ["sndmp3/kidpix-submenu-brush-dots.wav.mp3"],
                "brushpies": ["sndmp3/kidpix-submenu-brush-pies.wav.mp3"],
                "brushecho": ["sndmp3/kidpix-submenu-brush-owl.wav.mp3"],
                "brushnorthern": ["sndmp3/kidpix-submenu-brush-northern.wav.mp3"],
                "brushfuzzer": ["sndmp3/kidpix-submenu-brush-fuzzer.wav.mp3"],
                "brushzoom": ["sndmp3/kidpix-submenu-brush-zoom.wav.mp3"],
                "brushpines": ["sndmp3/kidpix-submenu-brush-pines.wav.mp3"],
                "brushtwirly": ["sndmp3/kidpix-submenu-brush-twirly.wav.mp3"],
                "brushkaliediscope": ["sndmp3/kidpix-submenu-brush-kaliediscope.wav.mp3"],
                "brushrollingdots": ["sndmp3/kidpix-submenu-brush-rollingdots.wav.mp3"],
                "brushinvert": ["sndmp3/kidpix-submenu-brush-inverter.wav.mp3"],
                "brushguil": ["sndmp3/kidpix-submenu-brush-guilloche.wav.mp3"],
                "brushtree": ["sndmp3/kidpix-submenu-brush-tree.wav.mp3"],
                "brushstars": ["sndmp3/kidpix-submenu-brush-stars.wav.mp3"],
                "brushxos": ["sndmp3/kidpix-submenu-brush-xos.wav.mp3"],
                "brushcards": ["sndmp3/kidpix-submenu-brush-cards.wav.mp3"],
                "brushshapes": ["sndmp3/kidpix-submenu-brush-shapes.wav.mp3"],
                "brushprints": ["sndmp3/kidpix-submenu-brush-prints.wav.mp3"],
                "brushspraypaint": ["sndmp3/kidpix-submenu-brush-spraypaint.wav.mp3"],
                "mixerwallpaper": ["sndmp3/electric-mixer-wallpaper-jitter-boingo-WAVSOUND.R_00024fcc.wav.mp3"],
                "mixerinvert": ["sndmp3/electric-mixer-inverter-rolling-sound-WAVSOUND.R_0001fcfa.wav.mp3"],
                "mixervenetian": ["sndmp3/electric-mixer-venetian-WAVSOUND.R_0001df56.wav.mp3"],
                "mixershadowbox": ["sndmp3/electric-mixer-shadow-boxes-WAVSOUND.R_0002a07a.wav.mp3"],
                "mixerpip": ["sndmp3/electric-mixer-pip-drum-crash-1WAVSOUND.R_0002d96e.wav.mp3"],
                "mixerframe": ["sndmp3/western-gun-shot-twirl-WAVSOUND.R_0005ed70.wav.mp3"],
                "unimpl": ["sndmp3/chord.wav.mp3"],
                "line": ["sndmp3/kidpix-tool-line-start.wav.mp3", "sndmp3/kidpix-tool-line-start.wav.mp3", "sndmp3/kidpix-tool-line-end.wav.mp3"],
                "truck": ["sndmp3/kidpix-truck-truckin.wav.mp3", "sndmp3/kidpix-truck-truckin-go.wav.mp3", "sndmp3/kidpix-truck-skid.wav.mp3"],
                "xy": ["sndmp3/kidpix-submenu-brush-xy-start.wav.mp3", "sndmp3/kidpix-submenu-brush-xy-during.wav.mp3", "sndmp3/kidpix-submenu-brush-xy-end.wav.mp3"],
            ]
            static let english: [String: String] = [
                "A": "sndmp3/english/alpha-a-WAVSOUND.R_0007d8f2.wav.mp3",
                "B": "sndmp3/english/alpha-b-WAVSOUND.R_0007ee1f.wav.mp3",
                "C": "sndmp3/english/alpha-c-WAVSOUND.R_000803fc.wav.mp3",
                "D": "sndmp3/english/alpha-d-WAVSOUND.R_000815df.wav.mp3",
                "E": "sndmp3/english/alpha-e-WAVSOUND.R_00082fcc.wav.mp3",
                "F": "sndmp3/english/alpha-f-WAVSOUND.R_00084629.wav.mp3",
                "G": "sndmp3/english/alpha-g-WAVSOUND.R_000853d0.wav.mp3",
                "H": "sndmp3/english/alpha-h-WAVSOUND.R_00086213.wav.mp3",
                "I": "sndmp3/english/alpha-i-WAVSOUND.R_00087a00.wav.mp3",
                "J": "sndmp3/english/alpha-j-WAVSOUND.R_00088ced.wav.mp3",
                "K": "sndmp3/english/alpha-k-WAVSOUND.R_0008a72e.wav.mp3",
                "L": "sndmp3/english/alpha-l-WAVSOUND.R_0008bda3.wav.mp3",
                "M": "sndmp3/english/alpha-m-WAVSOUND.R_0008d0f8.wav.mp3",
                "N": "sndmp3/english/alpha-n-WAVSOUND.R_0008e695.wav.mp3",
                "O": "sndmp3/english/alpha-o-WAVSOUND.R_0008fcaa.wav.mp3",
                "P": "sndmp3/english/alpha-p-WAVSOUND.R_00091bdb.wav.mp3",
                "Q": "sndmp3/english/alpha-q-WAVSOUND.R_00092aee.wav.mp3",
                "R": "sndmp3/english/alpha-r-WAVSOUND.R_0009639f.wav.mp3",
                "S": "sndmp3/english/alpha-s-WAVSOUND.R_00097948.wav.mp3",
                "T": "sndmp3/english/alpha-t-WAVSOUND.R_00099085.wav.mp3",
                "U": "sndmp3/english/alpha-u-WAVSOUND.R_0009a406.wav.mp3",
                "V": "sndmp3/english/alpha-v-WAVSOUND.R_0009bbcf.wav.mp3",
                "W": "sndmp3/english/alpha-w-WAVSOUND.R_0009d8cc.wav.mp3",
                "X": "sndmp3/english/alpha-x-WAVSOUND.R_0009ff1d.wav.mp3",
                "Y": "sndmp3/english/alpha-y-WAVSOUND.R_000a177a.wav.mp3",
                "Z": "sndmp3/english/alpha-z-WAVSOUND.R_000a2fe7.wav.mp3",
                "0": "sndmp3/english/number-0-WAVSOUND.R_000a7832.wav.mp3",
                "1": "sndmp3/english/number-1-WAVSOUND.R_000a9f1f.wav.mp3",
                "2": "sndmp3/english/number-2-WAVSOUND.R_000ab58c.wav.mp3",
                "3": "sndmp3/english/number-3-WAVSOUND.R_000aca17.wav.mp3",
                "4": "sndmp3/english/number-4-WAVSOUND.R_000ae7a4.wav.mp3",
                "5": "sndmp3/english/number-5-WAVSOUND.R_000afbb1.wav.mp3",
                "6": "sndmp3/english/number-6-WAVSOUND.R_000b205a.wav.mp3",
                "7": "sndmp3/english/number-7-WAVSOUND.R_000b43e7.wav.mp3",
                "8": "sndmp3/english/number-8-WAVSOUND.002_000555ac.wav.mp3",
                "9": "sndmp3/english/number-9-WAVSOUND.R_000b7db1.wav.mp3",
                "&": "sndmp3/english/number-ampersand-WAVSOUND.R_000be96f.wav.mp3",
                "=": "sndmp3/english/number-equals-WAVSOUND.R_000bce22.wav.mp3",
                "-": "sndmp3/english/number-minus-WAVSOUND.R_000bb0e5.wav.mp3",
                "+": "sndmp3/english/number-plus-WAVSOUND.R_000b9a58.wav.mp3",
                "?": "sndmp3/english/number-question-mark-WAVSOUND.R_000a661d.wav.mp3",
                "!": "sndmp3/english/number-eclamation-WAVSOUND.R_000a5774.wav.mp3",
            ]

            static func playRand(_ sound: String) {
                guard enabled, let l = files[sound], !l.isEmpty else { return }
                player?.play(l[Int(floor(JS.random() * Double(l.count)))])
            }

            static func playKey(_ key: String) {
                guard enabled, let f = english[key] else { return }
                player?.playFresh(f)
            }

            static func playIdx(_ sound: String, _ idx: Int) {
                guard enabled, let l = files[sound], idx < l.count else { return }
                player?.play(l[idx])
            }

            static func playSingle(_ sound: String) {
                guard enabled, let f = files[sound]?.first else { return }
                player?.play(f)
            }

            /// pplaySingle(...).then(...)
            static func pplaySingle(_ sound: String, then: @escaping () -> Void) {
                guard enabled, let f = files[sound]?.first, let p = player else { then(); return }
                p.play(f, then: then)
            }
        }

        static func explosion() { Library.playRand("explosion") }
        static func oops() { Library.playRand("oops") }
        static func bubblepops() { Library.playRand("bubblepops") }
        static func lineStart() { Library.playIdx("line", 0) }
        static func lineDuring() { Library.playIdx("line", 1) }
        static func lineEnd() { Library.playIdx("line", 2) }
        static func truckStart() { Library.playIdx("truck", 0) }
        static func truckDuring() { Library.playIdx("truck", 1) }
        static func truckEnd() { Library.playIdx("truck", 2) }
        static func xyStart() { Library.playIdx("xy", 0) }
        static func xyDuring() { Library.playIdx("xy", 1) }
        static func xyEnd() { Library.playIdx("xy", 2) }
        static func pencil() { Library.playSingle("pencil") }
        static func box() { Library.playSingle("box") }
        static func circle() { Library.playSingle("circle") }
        static func stamp() { Library.playSingle("stamp") }
        static func flood() { Library.playSingle("flood") }
        static func mainmenu() { Library.playSingle("mainmenu") }
        static func submenucolor() { Library.playSingle("submenucolor") }
        static func submenuoption() { Library.playSingle("submenuoption") }
        static func unimpl() { Library.playSingle("unimpl") }
        static func brushzigzag() { Library.playSingle("brushzigzag") }
        static func brushleakypen() { Library.playSingle("brushleakypen") }
        static func brushbubbly() { Library.playSingle("brushbubbly") }
        static func brushdots() { Library.playSingle("brushdots") }
        static func brushpies() { Library.playSingle("brushpies") }
        static func brushecho() { Library.playSingle("brushecho") }
        static func brushnorthern() { Library.playSingle("brushnorthern") }
        static func brushfuzzer() { Library.playSingle("brushfuzzer") }
        static func brushzoom() { Library.playSingle("brushzoom") }
        static func brushpines() { Library.playSingle("brushpines") }
        static func brushtwirly() { Library.playSingle("brushtwirly") }
        static func brushkaliediscope() { Library.playSingle("brushkaliediscope") }
        static func brushrollingdots() { Library.playSingle("brushrollingdots") }
        static func brushinvert() { Library.playSingle("brushinvert") }
        static func brushguil() { Library.playSingle("brushguil") }
        static func brushtree() { Library.playSingle("brushtree") }
        static func brushstars() { Library.playSingle("brushstars") }
        static func brushxos() { Library.playSingle("brushxos") }
        static func brushcards() { Library.playSingle("brushcards") }
        static func brushshapes() { Library.playSingle("brushshapes") }
        static func brushprints() { Library.playSingle("brushprints") }
        static func brushspraypaint() { Library.playSingle("brushspraypaint") }
        static func mixerwallpaper() { Library.playSingle("mixerwallpaper") }
        static func mixerinvert() { Library.playSingle("mixerinvert") }
        static func mixervenetian() { Library.playSingle("mixervenetian") }
        static func mixershadowbox() { Library.playSingle("mixershadowbox") }
        static func mixerpip() { Library.playSingle("mixerpip") }
        static func mixerframe() { Library.playSingle("mixerframe") }
        static func eraserfadea() { Library.playSingle("eraserfade") }
        static func eraserfadeb() { Library.playSingle("mixerpip") }
    }
}
