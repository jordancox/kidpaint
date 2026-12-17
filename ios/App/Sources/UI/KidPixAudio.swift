// Kid Pix's sounds on the iPad: one player per sound file, kept, as the web page kept one Audio element per sound
// (a play() while it's playing lets it carry on; after it ends, it starts again from the top). The letters get a new
// player each time, as playKey made a new Audio, so they can overlap.
#if os(iOS)
import AVFoundation

final class KidPixAudio: NSObject, KPAudio, AVAudioPlayerDelegate {
    private var players: [String: AVAudioPlayer] = [:]
    private var fresh: Set<AVAudioPlayer> = []
    private var whenDone: [ObjectIdentifier: [() -> Void]] = [:]

    override init() {
        super.init()
        try? AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    /// Loads every sound ahead, off the main thread, so the first pencil stroke doesn't stall on a file.
    func warm(_ files: [String]) {
        DispatchQueue.global(qos: .utility).async {
            let made = files.compactMap { f -> (String, AVAudioPlayer)? in
                guard let p = try? AVAudioPlayer(contentsOf: KPImage.root.appendingPathComponent(f)) else { return nil }
                p.prepareToPlay()
                return (f, p)
            }
            DispatchQueue.main.async {
                for (f, p) in made where self.players[f] == nil { p.delegate = self; self.players[f] = p }
            }
        }
    }

    private func player(_ file: String) -> AVAudioPlayer? {
        if let p = players[file] { return p }
        guard let p = try? AVAudioPlayer(contentsOf: KPImage.root.appendingPathComponent(file)) else { return nil }
        p.delegate = self
        players[file] = p
        return p
    }

    func play(_ file: String) {
        guard let p = player(file) else { return }
        if !p.isPlaying {
            p.currentTime = 0
            p.play()
        }
    }

    func playFresh(_ file: String) {
        guard let p = try? AVAudioPlayer(contentsOf: KPImage.root.appendingPathComponent(file)) else { return }
        p.delegate = self
        fresh.insert(p)
        p.play()
    }

    func play(_ file: String, then: @escaping () -> Void) {
        guard let p = player(file) else { then(); return }
        whenDone[ObjectIdentifier(p), default: []].append(then)
        play(file)
    }

    func audioPlayerDidFinishPlaying(_ p: AVAudioPlayer, successfully flag: Bool) {
        fresh.remove(p)
        if let done = whenDone.removeValue(forKey: ObjectIdentifier(p)) { done.forEach { $0() } }
    }
}
#endif
