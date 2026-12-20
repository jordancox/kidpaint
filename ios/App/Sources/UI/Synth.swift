// Plays the tools' sounds: the short ones from SoundBank, and a drone that follows the finger (a pencil scratches
// louder the faster it moves, a spray can hisses while held). One audio node mixes everything; the audio thread
// never allocates or waits: it takes new sounds only when the main thread isn't writing them (a try-lock).
import AVFoundation
#if targetEnvironment(macCatalyst)
import CoreAudio // the Mac's copy of UIKit, used to type-check on the Mac mini (tools/check.sh)
#endif
import Foundation
import os

/// The short sounds the toys ask for (made in SoundBank, no files).
enum Sound: String, CaseIterable {
    case pop, ping, thud, boom, whoosh, swoosh, glug, zap, magic, oops, click, shutter, plip, bubble, crackle, boing,
         pat, chime, swirl, fizz, tick, nope, whistle, roar, burp, clang
}

/// A sound that lasts while a finger moves; its level falls back to silence by itself when not kept up.
enum Drone: Int, CaseIterable {
    case scratch, felt, hiss, buzz, rustle, hum, rub, wobble, stretch, pour, silk
}

protocol Sfx: AnyObject {
    func play(_ s: Sound, pitch: Double, gain: Double)
    func drone(_ d: Drone, level: Double, pitch: Double)
}

extension Sfx {
    func play(_ s: Sound, pitch: Double = 1) { play(s, pitch: pitch, gain: 1) }
}

final class Synth: Sfx {
    private let engine = AVAudioEngine()
    private var node: AVAudioSourceNode?
    private let core = Core()
    private var started = false

    init() {
        for s in Sound.allCases { core.load(s, SoundBank.make(s)) }
        let format = AVAudioFormat(standardFormatWithSampleRate: SoundBank.rate, channels: 1)!
        let core = self.core
        let node = AVAudioSourceNode(format: format) { _, _, frames, buffers in
            let abl = UnsafeMutableAudioBufferListPointer(buffers)
            guard let out = abl.first?.mData?.assumingMemoryBound(to: Float.self) else { return noErr }
            core.render(into: out, frames: Int(frames))
            for extra in abl.dropFirst() {
                extra.mData?.assumingMemoryBound(to: Float.self).update(from: out, count: Int(frames))
            }
            return noErr
        }
        self.node = node
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        start()
    }

    /// Starts (or restarts, after a call or another app took the sound) the audio.
    func start() {
        #if os(iOS)
        try? AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        #endif
        if !engine.isRunning {
            do { try engine.start(); started = true } catch { started = false }
        }
    }

    func play(_ s: Sound, pitch: Double, gain: Double) {
        core.trigger(s, rate: pitch, gain: gain)
    }

    func drone(_ d: Drone, level: Double, pitch: Double) {
        core.setDrone(d, level: level, pitch: pitch)
    }
}

/// What the audio thread reads. Everything is allocated once, up front.
private final class Core {
    struct Voice { var sample = -1; var pos = 0.0; var rate = 1.0; var gain: Float = 0 }
    struct Trigger { var sample: Int; var rate: Double; var gain: Float }

    private var banks: [UnsafeMutableBufferPointer<Float>] = []
    private var index: [Sound: Int] = [:]
    private let voices = UnsafeMutablePointer<Voice>.allocate(capacity: 16)
    private let queue = UnsafeMutablePointer<Trigger>.allocate(capacity: 32)
    private var queued = 0
    private let lock = UnsafeMutablePointer<os_unfair_lock>.allocate(capacity: 1)

    // The drone's settings, written by the main thread, read by the audio thread (a whole number or a double is
    // written in one go on these chips, so no lock is needed).
    private var droneKind = Drone.scratch.rawValue
    private var droneTarget = 0.0
    private var dronePitch = 1.0

    // The drone's own state: audio thread only.
    private var level = 0.0, pitchNow = 1.0, phase = 0.0, phase2 = 0.0, low = 0.0, band = 0.0, held = 0.0
    private var dice = Dice(17)
    private var kindNow = Drone.scratch.rawValue

    init() {
        voices.initialize(repeating: Voice(), count: 16)
        queue.initialize(repeating: Trigger(sample: 0, rate: 1, gain: 0), count: 32)
        lock.initialize(to: os_unfair_lock())
    }

    func load(_ s: Sound, _ samples: [Float]) {
        let buf = UnsafeMutableBufferPointer<Float>.allocate(capacity: max(1, samples.count))
        _ = buf.initialize(from: samples)
        index[s] = banks.count
        banks.append(buf)
    }

    func trigger(_ s: Sound, rate: Double, gain: Double) {
        guard let i = index[s] else { return }
        os_unfair_lock_lock(lock)
        if queued < 32 {
            queue[queued] = Trigger(sample: i, rate: max(0.25, min(4, rate)), gain: Float(max(0, min(1.5, gain))))
            queued += 1
        }
        os_unfair_lock_unlock(lock)
    }

    func setDrone(_ d: Drone, level: Double, pitch: Double) {
        droneKind = d.rawValue
        droneTarget = max(droneTarget, max(0, min(1, level)))
        dronePitch = max(0.3, min(3, pitch))
    }

    func render(into out: UnsafeMutablePointer<Float>, frames: Int) {
        // New sounds, if the main thread isn't adding one right now (otherwise next time, 10 ms later).
        if os_unfair_lock_trylock(lock) {
            for k in 0..<queued {
                let t = queue[k]
                var slot = 0
                var oldest = -1.0
                for v in 0..<16 {
                    if voices[v].sample < 0 { slot = v; oldest = -2; break }
                    if voices[v].pos > oldest { oldest = voices[v].pos; slot = v }
                }
                voices[slot] = Voice(sample: t.sample, pos: 0, rate: t.rate, gain: t.gain)
            }
            queued = 0
            os_unfair_lock_unlock(lock)
        }

        let kind = droneKind
        if kind != kindNow { kindNow = kind; low = 0; band = 0 }
        let dt = 1 / SoundBank.rate
        for f in 0..<frames {
            var v: Float = 0
            for k in 0..<16 where voices[k].sample >= 0 {
                let bank = banks[voices[k].sample]
                let p = voices[k].pos
                let i = Int(p)
                if i + 1 >= bank.count {
                    voices[k].sample = -1
                    continue
                }
                let frac = Float(p - Double(i))
                v += (bank[i] * (1 - frac) + bank[i + 1] * frac) * voices[k].gain
                voices[k].pos = p + voices[k].rate
            }
            // The drone: its target falls away by itself unless the finger keeps it up.
            droneTarget *= 0.99975
            let goal = droneTarget
            level += (goal - level) * (goal > level ? 0.004 : 0.0009)
            pitchNow += (dronePitch - pitchNow) * 0.0015
            if level > 0.0005 { v += Float(droneSample(kind, dt) * level) }
            out[f] = max(-1, min(1, v * 0.8))
        }
    }

    /// One sample of the drone. Noise drones are noise through a band; tonal ones are sines.
    private func droneSample(_ kind: Int, _ dt: Double) -> Double {
        let p = pitchNow
        func filtered(_ centre: Double, _ damp: Double) -> Double {
            let x = dice.range(-1, 1)
            let fc = 2 * sin(.pi * min(0.45, centre / SoundBank.rate))
            low += fc * band
            let high = x - low - damp * band
            band += fc * high
            return band
        }
        switch Drone(rawValue: kind) ?? .scratch {
        case .scratch:
            // Graphite on paper: a bright band, with little catches.
            if dice.chance(0.002) { held = 1 }
            held *= 0.995
            return filtered(2600 * p, 0.5) * (0.55 + 0.45 * held) * 0.5
        case .felt: return filtered(950 * p, 0.25) * 0.28
        case .hiss: return filtered(6500, 1.4) * 0.35
        case .buzz:
            phase += 2 * .pi * 95 * p * dt
            return (sin(phase) + sin(2 * phase) * 0.6 + sin(3 * phase) * 0.45 + sin(5 * phase) * 0.3) * 0.18 + filtered(3000, 1.2) * 0.12
        case .rustle:
            if dice.chance(0.004) { held = 1 }
            held *= 0.998
            return filtered(1700, 0.9) * (0.3 + 0.7 * held) * 0.45
        case .hum:
            phase += 2 * .pi * 330 * p * dt
            phase2 += 2 * .pi * 495 * p * dt
            return (sin(phase) * 0.6 + sin(phase2) * 0.35) * 0.3
        case .rub: return filtered(520, 0.6) * 0.45
        case .wobble:
            phase2 += 2 * .pi * 6 * dt
            phase += 2 * .pi * 420 * p * (1 + 0.18 * sin(phase2)) * dt
            return sin(phase) * 0.28
        case .stretch:
            phase2 += 2 * .pi * 9 * dt
            phase += 2 * .pi * 260 * p * (1 + 0.02 * sin(phase2)) * dt
            return (sin(phase) * 0.7 + sin(2 * phase) * 0.2) * 0.3
        case .pour:
            // Sand: sparse grains, each a tiny click.
            if dice.chance(0.012 * p) { held = dice.range(0.4, 1) }
            held *= 0.93
            return filtered(3800, 0.7) * held * 0.9
        case .silk:
            phase += 2 * .pi * 440 * p * dt
            phase2 += 2 * .pi * 880 * p * dt
            return (sin(phase) * 0.5 + sin(phase2) * 0.15) * 0.3
        }
    }
}
