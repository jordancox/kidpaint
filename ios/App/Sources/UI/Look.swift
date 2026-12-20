// Colours, the chunky buttons, and where pictures are kept.
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

enum Ink {
    static func hex(_ v: UInt32) -> Color {
        Color(red: Double((v >> 16) & 0xff) / 255, green: Double((v >> 8) & 0xff) / 255, blue: Double(v & 0xff) / 255)
    }
    /// The desk the page lies on: a pale sky, so every crayon colour stands out against it.
    static let desk = hex(0xcfe6fb)
    static let deskDeep = hex(0xa9cdee)
    static let face = Color.white
    static let edge = hex(0x8fb3d6)
    /// The chosen tool or option: sunshine yellow.
    static let on = hex(0xffd21f)
    static let onEdge = hex(0xd49b00)
    static let oops = hex(0xff8a1e)
    static let oopsEdge = hex(0xc45a00)

    static func of(_ c: RGBA) -> Color { Color(red: c.r, green: c.g, blue: c.b) }
}

/// A heavy, rounded face for the few words there are (the name on the first screen).
func letters(_ size: CGFloat) -> Font { .system(size: size, weight: .black, design: .rounded) }

/// One speaker for the whole app.
@MainActor
enum Speaker {
    static let synth = Synth()
    static func press() { synth.play(.pop, pitch: 1.25, gain: 0.55) }
}

/// A chunky button: a face on a darker edge; pressed (or chosen), the face sinks into the edge. From Canta's
/// (canta/ios/App/Sources/Look.swift), with the sound swapped for this app's.
struct Chunky: ButtonStyle {
    var face: Color = Ink.face
    var edge: Color = Ink.edge
    var corner: CGFloat = 18
    var depth: CGFloat = 6
    var on = false
    var sound = true

    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed || on
        let sink = configuration.isPressed ? depth - 1 : (on ? depth * 0.6 : 0)
        return configuration.label
            .background(
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .fill(face)
                    .overlay(
                        RoundedRectangle(cornerRadius: corner, style: .continuous)
                            .fill(LinearGradient(colors: [.white.opacity(down ? 0.05 : 0.3), .clear],
                                                 startPoint: .top, endPoint: .center))
                    )
            )
            .offset(y: sink)
            .background(
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .fill(edge)
                    .offset(y: depth)
            )
            .padding(.bottom, depth)
            .animation(.spring(response: 0.16, dampingFraction: 0.55), value: configuration.isPressed)
            .animation(.spring(response: 0.2, dampingFraction: 0.6), value: on)
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed && sound { Speaker.press() }
            }
    }
}

/// Where each toy keeps its picture between launches (the app's own folder: no Photos, no iCloud).
enum Store {
    static var folder: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Scarabocchio", isDirectory: true)
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base
    }

    static func url(_ name: String) -> URL { folder.appendingPathComponent(name) }

    static func read(_ name: String) -> Data? { try? Data(contentsOf: url(name)) }

    /// Writes off the main thread; a newer write of the same file wins.
    static func write(_ name: String, _ data: @escaping () -> Data?) {
        DispatchQueue.global(qos: .utility).async {
            guard let d = data() else { return }
            try? d.write(to: url(name), options: .atomic)
        }
    }
}

/// Launch settings for screenshot runs: `-screen paint -demo YES -tool wacky`.
enum Launch {
    static var screen: String? { UserDefaults.standard.string(forKey: "screen") }
    static var demo: Bool { UserDefaults.standard.bool(forKey: "demo") }
    static var tool: String? { UserDefaults.standard.string(forKey: "tool") }
    /// Screenshots only: the level maker's demo with the beasts and the hero in it.
    static var beasts: Bool { UserDefaults.standard.bool(forKey: "beasts") }
    /// Screenshots only: open the level maker with its "erase the whole page?" box showing.
    static var ask: Bool { UserDefaults.standard.bool(forKey: "ask") }
}
