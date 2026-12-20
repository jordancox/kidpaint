// Every short sound, made from sine waves and noise when the app opens: no sound files, nothing borrowed.
// Each returns mono samples at 44.1 kHz, peaking below 1. tools/render checks them all.
import Foundation

enum SoundBank {
    static let rate = 44100.0

    static func make(_ s: Sound) -> [Float] {
        switch s {
        case .pop: return tone(0.11) { t in sweep(t, 900, 280, 0.08) } env: { t in decay(t, 0.035) * attack(t, 0.002) }
        case .ping: return bell(1320, 0.45, partials: [(1, 1), (2.01, 0.25), (3.2, 0.08)])
        case .thud: return mix(tone(0.18) { t in sweep(t, 150, 62, 0.12) } env: { t in decay(t, 0.06) * attack(t, 0.002) },
                               noise(0.03, lowpass: 0.3) { t in decay(t, 0.008) }, 0.5)
        case .boom: return boom()
        case .whoosh: return swept(0.7, from: 0.05, to: 0.35) { t in hump(t, 0.7) }
        case .swoosh: return swept(0.32, from: 0.08, to: 0.45) { t in hump(t, 0.32) }
        case .glug: return glug()
        case .zap: return saw(0.28) { t in sweep(t, 1400, 160, 0.28) } env: { t in decay(t, 0.12) * attack(t, 0.003) }
        case .magic: return arpeggio([523.25, 659.25, 783.99, 1046.5, 1318.5, 1568], step: 0.065, ring: 0.5)
        case .oops: return oops()
        case .click: return noise(0.012, lowpass: 0.8) { t in decay(t, 0.002) }
        case .shutter: return mix(noise(0.05, lowpass: 0.7) { t in decay(t, 0.006) },
                                  delayed(noise(0.06, lowpass: 0.5) { t in decay(t, 0.012) }, 0.07), 0.8)
        case .plip: return tone(0.07) { t in sweep(t, 1500, 700, 0.06) } env: { t in decay(t, 0.02) * attack(t, 0.001) }
        case .bubble: return tone(0.09) { t in sweep(t, 320, 1500, 0.07) } env: { t in hump(t, 0.09) }
        case .crackle: return crackle()
        case .boing: return tone(0.55) { t in 180 * (1 + 0.35 * sin(2 * .pi * 11 * t) * exp(-t * 5)) } env: { t in decay(t, 0.2) * attack(t, 0.003) }
        case .pat: return mix(noise(0.06, lowpass: 0.12) { t in decay(t, 0.015) * attack(t, 0.002) },
                              tone(0.06) { _ in 190 } env: { t in decay(t, 0.015) }, 0.5)
        case .chime: return bell(880, 1.2, partials: [(1, 1), (2.76, 0.4), (5.4, 0.15)])
        case .swirl: return swirl()
        case .fizz: return fizz()
        case .tick: return tone(0.04) { _ in 1900 } env: { t in decay(t, 0.008) }
        case .nope: return mix(square(0.12) { _ in 196 } env: { t in hump(t, 0.12) },
                               delayed(square(0.16) { _ in 147 } env: { t in hump(t, 0.16) }, 0.13), 0.5)
        case .roar: return growl(1.0, from: 95, to: 55, flutter: 19, breath: 0.4) { t in min(1, t / 0.12) * min(1, (1 - t) / 0.5) }
        case .burp: return growl(0.6, from: 130, to: 72, flutter: 27, breath: 0.15) { t in min(1, t / 0.03) * min(1, (0.6 - t) / 0.2) }
        case .clang: return bell(1750, 0.6, partials: [(1, 0.55), (1.47, 0.4), (2.09, 0.3), (2.56, 0.22)])
        case .whistle: return tone(0.42) { t in 420 + 900 * pow(t / 0.42, 1.4) } env: { t in hump(t, 0.42) }
        }
    }

    // MARK: Building blocks

    static func samples(_ seconds: Double, _ f: (Double) -> Double) -> [Float] {
        let n = Int(seconds * rate)
        return (0..<n).map { Float(f(Double($0) / rate)) }
    }

    /// A sine whose frequency follows `hz(t)`.
    static func tone(_ seconds: Double, _ hz: (Double) -> Double, env: (Double) -> Double) -> [Float] {
        var phase = 0.0
        return samples(seconds) { t in
            phase += 2 * .pi * hz(t) / rate
            return sin(phase) * env(t) * 0.8
        }
    }

    static func square(_ seconds: Double, _ hz: (Double) -> Double, env: (Double) -> Double) -> [Float] {
        var phase = 0.0
        return samples(seconds) { t in
            phase += 2 * .pi * hz(t) / rate
            // A soft square: the first three odd harmonics.
            return (sin(phase) + sin(3 * phase) / 3 + sin(5 * phase) / 5) * env(t) * 0.5
        }
    }

    static func saw(_ seconds: Double, _ hz: (Double) -> Double, env: (Double) -> Double) -> [Float] {
        var phase = 0.0
        return samples(seconds) { t in
            phase += 2 * .pi * hz(t) / rate
            var v = 0.0
            for k in 1...6 { v += sin(Double(k) * phase) / Double(k) }
            return v * env(t) * 0.35
        }
    }

    static func noise(_ seconds: Double, lowpass k: Double, env: (Double) -> Double) -> [Float] {
        var dice = Dice(99)
        var y = 0.0
        return samples(seconds) { t in
            y += (dice.range(-1, 1) - y) * k
            return y * env(t) * (1.2 / max(0.3, k.squareRoot()))
        }
    }

    /// Noise through a band that slides from one place to another (0...0.5 of the sample rate).
    static func swept(_ seconds: Double, from a: Double, to b: Double, env: (Double) -> Double) -> [Float] {
        var dice = Dice(7)
        var low = 0.0, band = 0.0
        return samples(seconds) { t in
            let f = a + (b - a) * (t / seconds)
            let x = dice.range(-1, 1)
            // A state-variable filter: q fixed, frequency moving.
            let fc = 2 * sin(.pi * f * 0.5)
            low += fc * band
            let high = x - low - 0.5 * band
            band += fc * high
            return band * env(t) * 0.9
        }
    }

    static func bell(_ hz: Double, _ seconds: Double, partials: [(Double, Double)]) -> [Float] {
        samples(seconds) { t in
            var v = 0.0
            for (k, a) in partials { v += sin(2 * .pi * hz * k * t) * a * exp(-t * (3 + k * 2.5)) }
            return v * attack(t, 0.002) * 0.6
        }
    }

    static func arpeggio(_ notes: [Double], step: Double, ring: Double) -> [Float] {
        let total = step * Double(notes.count) + ring
        return samples(total) { t in
            var v = 0.0
            for (i, hz) in notes.enumerated() {
                let s = t - Double(i) * step
                guard s >= 0 else { continue }
                v += (sin(2 * .pi * hz * s) + 0.3 * sin(4 * .pi * hz * s)) * exp(-s * 6) * attack(s, 0.003)
            }
            return v * 0.32
        }
    }

    /// A throaty buzz that flutters as it falls, with some breath in it: a roar or a burp.
    static func growl(_ seconds: Double, from a: Double, to b: Double, flutter: Double, breath: Double, env: (Double) -> Double) -> [Float] {
        var dice = Dice(21)
        var phase = 0.0, y = 0.0
        return samples(seconds) { t in
            phase += 2 * .pi * sweep(t, a, b, seconds) * (1 + 0.05 * sin(2 * .pi * flutter * 0.37 * t)) / rate
            var v = 0.0
            for k in 1...9 { v += sin(Double(k) * phase) / (1 + abs(Double(k) - 4) * 0.5) } // loudest round the fourth: a throat
            y += (dice.range(-1, 1) - y) * 0.18
            let open = 0.55 + 0.45 * sin(2 * .pi * flutter * t)
            return (v * 0.15 + y * 0.9 * breath) * open * env(t)
        }
    }

    static func mix(_ a: [Float], _ b: [Float], _ gb: Float) -> [Float] {
        var out = a + [Float](repeating: 0, count: max(0, b.count - a.count))
        for i in b.indices { out[i] += b[i] * gb }
        let peak = out.map { abs($0) }.max() ?? 1
        return peak > 0.95 ? out.map { $0 / peak * 0.95 } : out
    }

    static func delayed(_ a: [Float], _ seconds: Double) -> [Float] {
        [Float](repeating: 0, count: Int(seconds * rate)) + a
    }

    static func sweep(_ t: Double, _ a: Double, _ b: Double, _ over: Double) -> Double {
        a * pow(b / a, min(1, t / over))
    }

    static func decay(_ t: Double, _ tau: Double) -> Double { exp(-t / tau) }
    static func attack(_ t: Double, _ over: Double) -> Double { min(1, t / over) }
    /// Up and down again, a smooth hump over `len` seconds.
    static func hump(_ t: Double, _ len: Double) -> Double { sin(.pi * min(1, t / len)) }

    // MARK: The longer ones

    static func boom() -> [Float] {
        var dice = Dice(3)
        var y = 0.0
        return samples(1.3) { t in
            let k = 0.02 + 0.5 * exp(-t * 7)              // bright at first, then dull rumble
            y += (dice.range(-1, 1) - y) * k
            let thump = sin(2 * .pi * sweep(t, 90, 38, 0.5) * t) * exp(-t * 4)
            return (y * 2.2 * exp(-t * 2.6) + thump * 0.7) * attack(t, 0.003) * 0.75
        }
    }

    static func glug() -> [Float] {
        samples(0.42) { t in
            var v = 0.0
            for (i, start) in [0.0, 0.13, 0.26].enumerated() {
                let s = t - start
                guard s >= 0, s < 0.12 else { continue }
                let base = 420.0 - Double(i) * 60
                v += sin(2 * .pi * sweep(s, base * 0.6, base * 1.4, 0.1) * s) * hump(s, 0.12)
            }
            return v * 0.7
        }
    }

    static func oops() -> [Float] {
        // A cartoon "uh-oh": two falling notes, the second with a wobble.
        var phase = 0.0
        return samples(0.62) { t in
            let hz: Double
            let env: Double
            if t < 0.2 {
                hz = sweep(t, 466, 415, 0.2)
                env = hump(t, 0.2)
            } else {
                let s = t - 0.22
                hz = sweep(max(0, s), 349, 262, 0.4) * (1 + 0.025 * sin(2 * .pi * 7 * max(0, s)))
                env = s < 0 ? 0 : sin(.pi * min(1, s / 0.4)) * 0.95
            }
            phase += 2 * .pi * hz / rate
            return (sin(phase) * 0.8 + sin(2 * phase) * 0.15 + sin(3 * phase) * 0.06) * env * 0.75
        }
    }

    static func crackle() -> [Float] {
        var dice = Dice(11)
        var hits: [(Double, Double)] = []
        var at = 0.05
        while at < 0.6 { hits.append((at, dice.range(0.4, 1))); at += dice.range(0.015, 0.06) }
        let whoosh = swept(0.12, from: 0.3, to: 0.08) { t in decay(t, 0.04) }
        let cracks = samples(0.7) { t in
            var v = 0.0
            for (h, a) in hits where t >= h && t < h + 0.01 {
                v += sin(Double(Int(t * rate) % 7) * 2.1) * a * exp(-(t - h) / 0.0025) * exp(-t * 2.5)
            }
            return v * 0.8
        }
        return mix(whoosh, cracks, 0.8)
    }

    static func swirl() -> [Float] {
        var phase = 0.0
        var dice = Dice(5)
        var wob = 0.0
        return samples(1.15) { t in
            wob += (dice.range(-1, 1) - wob) * 0.002
            let hz = sweep(t, 520, 120, 1.1) * (1 + 0.25 * sin(2 * .pi * (9 + 12 * t) * t) + wob * 0.4)
            phase += 2 * .pi * hz / rate
            return sin(phase) * hump(t, 1.15) * 0.6
        }
    }

    static func fizz() -> [Float] {
        var dice = Dice(8)
        var phase = 0.0
        return samples(1.5) { t in
            phase += 2 * .pi * sweep(t, 700, 110, 1.4) / rate
            let hiss = dice.range(-1, 1) * 0.22 * exp(-t * 1.5)
            return (sin(phase) * 0.45 + hiss) * hump(t, 1.5) * attack(t, 0.01)
        }
    }
}
