// The app's own files: pages and pictures. Plain Foundation, so the Mac check (tools/levels.sh) runs it too.
import Foundation

/// Where each toy keeps its picture between launches (the app's own folder: no Photos, no iCloud).
enum Store {
    static var folder: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Scarabocchio", isDirectory: true)
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base
    }

    static func url(_ name: String) -> URL { folder.appendingPathComponent(name) }

    /// One at a time, in the order they were asked for: on a shared queue an older save could land after a newer one.
    private static let line = DispatchQueue(label: "store", qos: .utility)

    /// Waits for writes already asked for, so it never gives back an old page.
    static func read(_ name: String) -> Data? { line.sync { try? Data(contentsOf: url(name)) } }

    /// Writes off the main thread; a newer write of the same file wins.
    static func write(_ name: String, _ data: @escaping () -> Data?) {
        line.async {
            guard let d = data() else { return }
            try? d.write(to: url(name), options: .atomic)
        }
    }
}
