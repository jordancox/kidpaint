// Scarabocchio: a picker of toys, and the toys. Kid Pix (JS Kid Pix rebuilt in Swift) is the first.
#if os(iOS)
import SwiftUI

@main
struct ScarabocchioApp: App {
    var body: some Scene {
        WindowGroup { Root() }
    }
}

struct Root: View {
    @State private var screen = Launch.screen ?? "picker"
    @Environment(\.scenePhase) private var phase

    var body: some View {
        Group {
            switch screen {
            case "kidpix": KidPixView { screen = "picker" }.ignoresSafeArea()
            default: Picker { screen = $0 }
            }
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .defersSystemGestures(on: .all)
        .onChange(of: phase) { _, p in if p != .active { KidPixStore.saveNow() } }
    }
}

/// The first screen: one big picture per toy.
struct Picker: View {
    var open: (String) -> Void

    var body: some View {
        ZStack {
            Ink.desk.ignoresSafeArea()
            VStack(spacing: 40) {
                Text("Scarabocchio")
                    .font(letters(64))
                    .foregroundStyle(Ink.edge)
                HStack(spacing: 40) {
                    toy("kidpix", picture: "static/jskidpix.png")
                }
            }
        }
    }

    private func toy(_ name: String, picture: String) -> some View {
        Button { open(name) } label: {
            Group {
                if let img = KPImage.named(picture).cgImage {
                    Image(decorative: img, scale: 1).interpolation(.none).resizable().aspectRatio(contentMode: .fit)
                } else {
                    Text(name.uppercased()).font(letters(48))
                }
            }
            .frame(width: 420, height: 262)
            .padding(18)
        }
        .buttonStyle(Chunky(corner: 28, depth: 10))
    }
}
#endif
