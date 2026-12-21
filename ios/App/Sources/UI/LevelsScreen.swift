// The level maker on the iPad: a sheet of grid paper filling the screen, a column of pieces on the left, Go at the
// top right. One finger draws. The paper stays put, however many fingers or hands are on it, unless the magnifying
// glass is on: then two fingers pinch to zoom and drag the paper about. The hand moves what's already there: a whole
// platform, a ladder, the house, or a man, the hero or a dinosaur while they're out. The men run while he builds.
// Pages are kept in the app's own folder; the toy opens on the page he had last.
#if os(iOS)
import SwiftUI
import UIKit

@MainActor
final class LevelsModel: ObservableObject {
    static let pages = 9

    @Published var tool: LevelTool = .block
    /// Two fingers zoom and move the paper.
    @Published var zooming = false
    @Published private(set) var pageIndex: Int
    @Published private(set) var running = false
    @Published private(set) var canUndo = false
    let world: LevelWorld
    private var undo: [LevelPage] = []
    private let demo: Bool

    init(demo: Bool) {
        self.demo = demo
        let index = demo ? 0 : min(LevelsModel.pages - 1, max(0, UserDefaults.standard.integer(forKey: "levels.page")))
        pageIndex = index
        world = LevelWorld(page: demo ? (Launch.beasts ? .beasts() : .demo()) : LevelsModel.load(index),
                           seed: demo ? 7 : .random(in: 1 ... .max))
        if demo { world.go(); world.advance(Launch.beasts ? 9 : 16) }
        running = world.busy
    }

    private static func file(_ i: Int) -> String { "levels-page-\(i + 1).txt" }

    static func load(_ i: Int) -> LevelPage {
        if let d = Store.read(file(i)), let s = String(data: d, encoding: .utf8), let p = LevelPage(text: s) { return p }
        return i == 0 ? .demo() : .fresh()
    }

    func save() {
        guard !demo else { return }
        let text = world.page.text, name = LevelsModel.file(pageIndex)
        Store.write(name) { text.data(using: .utf8) }
    }

    /// A finished drag: the page before it can come back with Undo.
    func drew(before: LevelPage) {
        guard before != world.page else { return }
        undo.append(before)
        if undo.count > 40 { undo.removeFirst() }
        canUndo = true
        save()
    }

    /// Everything off the page at once: back to a new page (floor, door, house). Undo brings it all back.
    func eraseAll() {
        let before = world.page
        world.page = .fresh()
        drew(before: before)
        Speaker.synth.play(.whoosh, pitch: 0.8, gain: 0.7)
    }

    func undoLast() {
        guard let p = undo.popLast() else { return }
        world.page = p
        canUndo = !undo.isEmpty
        Speaker.synth.play(.swoosh, pitch: 1.3, gain: 0.5)
        save()
    }

    func goOrStop() {
        if world.busy { world.stop() } else { world.go() }
        refresh()
    }

    func refresh() {
        if demo && !world.busy { world.go() } // the screenshots' demo: always men on the course
        if running != world.busy { running = world.busy }
    }

    func turn(_ by: Int) {
        let next = pageIndex + by
        guard next >= 0, next < LevelsModel.pages else { return }
        save()
        world.stop()
        pageIndex = next
        UserDefaults.standard.set(next, forKey: "levels.page")
        world.page = LevelsModel.load(next)
        undo.removeAll()
        canUndo = false
        refresh()
        Speaker.synth.play(.swoosh, pitch: 1, gain: 0.6)
    }
}

/// The orange border of a pad of millimetre graph paper, which the buttons sit on.
enum Pad {
    static let border = Ink.hex(0xef9362)
    static let edge = Ink.hex(0xc25a2c)
}

struct LevelsView: View {
    var home: () -> Void
    @StateObject private var model = LevelsModel(demo: Launch.demo)
    @State private var asking = Launch.ask

    var body: some View {
        ZStack(alignment: .topLeading) {
            PaperView(model: model).ignoresSafeArea()
            VStack(spacing: 12) {
                HStack(spacing: 8) {
                    Button(action: home) {
                        Image(systemName: "house.fill").font(.system(size: 26, weight: .bold)).foregroundStyle(Pad.edge)
                            .frame(width: 60, height: 52)
                    }
                    .buttonStyle(Chunky(edge: Pad.edge, corner: 16, depth: 5))
                    Button { model.zooming.toggle() } label: {
                        Image(systemName: "plus.magnifyingglass").font(.system(size: 24, weight: .bold)).foregroundStyle(Pad.edge)
                            .frame(width: 60, height: 52)
                    }
                    .buttonStyle(Chunky(face: model.zooming ? Ink.on : Ink.face, edge: model.zooming ? Ink.onEdge : Pad.edge,
                                        corner: 16, depth: 5, on: model.zooming))
                }
                LazyVGrid(columns: [GridItem(.fixed(60), spacing: 8), GridItem(.fixed(60), spacing: 8)], spacing: 8) {
                    ForEach(LevelTool.allCases.filter { $0 != .hand }, id: \.self) { toolButton($0) }
                    Button { model.undoLast() } label: {
                        Image(systemName: "arrow.uturn.backward").font(.system(size: 24, weight: .heavy))
                            .foregroundStyle(model.canUndo ? Ink.oopsEdge : Pad.edge.opacity(0.45)).frame(width: 60, height: 56)
                    }
                    .buttonStyle(Chunky(edge: Pad.edge, corner: 14, depth: 5))
                }
                HStack(spacing: 8) {
                    toolButton(.hand)
                    Button { asking = true } label: {
                        Image(systemName: "trash.fill").font(.system(size: 24, weight: .bold)).foregroundStyle(Ink.oopsEdge)
                            .frame(width: 60, height: 56)
                    }
                    .buttonStyle(Chunky(edge: Pad.edge, corner: 14, depth: 5))
                }
                HStack(spacing: 8) {
                    pageButton("chevron.left", -1, enabled: model.pageIndex > 0)
                    Text("\(model.pageIndex + 1)").font(letters(26)).foregroundStyle(.white).frame(width: 30)
                    pageButton("chevron.right", 1, enabled: model.pageIndex < LevelsModel.pages - 1)
                }
                Spacer()
            }
            .padding(.leading, 12).padding(.top, 12)
            .frame(width: 156, alignment: .top)
            .frame(maxHeight: .infinity, alignment: .top)
            .background(Pad.border.ignoresSafeArea())

            HStack {
                Spacer()
                Button { model.goOrStop() } label: {
                    Image(systemName: model.running ? "stop.fill" : "play.fill")
                        .font(.system(size: 40, weight: .black)).foregroundStyle(.white)
                        .frame(width: 96, height: 84)
                }
                // Stop is red: the oops orange vanished against the pad's orange border.
                .buttonStyle(Chunky(face: model.running ? Ink.hex(0xe5484d) : Ink.hex(0x3ecf6e),
                                    edge: model.running ? Ink.hex(0xa8282d) : Ink.hex(0x1f9e4a), corner: 26, depth: 8))
                .padding(.trailing, 20).padding(.top, 16)
            }

            if asking { eraseBox }
        }
    }

    /// "Erase the whole page?" in pictures: the bin, then a cross to keep the page and a tick to wipe it.
    private var eraseBox: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
                .onTapGesture { asking = false }
            VStack(spacing: 22) {
                Image(systemName: "trash.fill").font(.system(size: 64, weight: .bold)).foregroundStyle(Ink.oopsEdge)
                HStack(spacing: 28) {
                    Button { asking = false } label: {
                        Image(systemName: "xmark").font(.system(size: 44, weight: .black)).foregroundStyle(Pad.edge)
                            .frame(width: 120, height: 96)
                    }
                    .buttonStyle(Chunky(edge: Pad.edge, corner: 24, depth: 8))
                    Button { asking = false; model.eraseAll() } label: {
                        Image(systemName: "checkmark").font(.system(size: 44, weight: .black)).foregroundStyle(.white)
                            .frame(width: 120, height: 96)
                    }
                    .buttonStyle(Chunky(face: Ink.oops, edge: Ink.oopsEdge, corner: 24, depth: 8))
                }
            }
            .padding(.horizontal, 40).padding(.vertical, 32)
            .background(RoundedRectangle(cornerRadius: 32, style: .continuous).fill(Ink.hex(0xfef1e6)))
            .overlay(RoundedRectangle(cornerRadius: 32, style: .continuous).stroke(Pad.border, lineWidth: 8))
        }
    }

    private func toolButton(_ t: LevelTool) -> some View {
        Button { model.tool = t } label: {
            Image(uiImage: LevelIcons.image(t)).resizable().frame(width: 52, height: 52).frame(width: 60, height: 56)
        }
        .buttonStyle(Chunky(face: model.tool == t ? Ink.on : Ink.face, edge: model.tool == t ? Ink.onEdge : Pad.edge,
                            corner: 14, depth: 5, on: model.tool == t))
    }

    private func pageButton(_ symbol: String, _ by: Int, enabled: Bool) -> some View {
        Button { model.turn(by) } label: {
            Image(systemName: symbol).font(.system(size: 20, weight: .heavy))
                .foregroundStyle(enabled ? Pad.edge : Pad.edge.opacity(0.35)).frame(width: 36, height: 40)
        }
        .buttonStyle(Chunky(edge: Pad.edge, corner: 12, depth: 4))
        .disabled(!enabled)
    }
}

/// The buttons' pictures, drawn once by LevelDraw; and the toy's card on the first screen.
@MainActor
enum LevelIcons {
    /// The demo course part way through, men and all.
    static let card: UIImage = {
        let world = LevelWorld(page: .demo())
        world.go()
        world.advance(9.5)
        let size = CGSize(width: 420, height: 262)
        return UIGraphicsImageRenderer(size: size).image { r in
            let s = 11.5
            LevelDraw.draw(r.cgContext, world, LevelDraw.View(s: s, ox: -1 * s, oy: -8 * s), size: size)
        }
    }()

    private static var made: [LevelTool: UIImage] = [:]

    static func image(_ t: LevelTool) -> UIImage {
        if let i = made[t] { return i }
        let size = 52.0
        // The eraser is Kid Pix's own (its toolbar's), the one he knows; blown up square by square, as Kid Pix shows it.
        let kidPix = t == .eraser ? UIImage(contentsOfFile: KPImage.root.appendingPathComponent("img/kp-m_35.png").path) : nil
        let img = UIGraphicsImageRenderer(size: CGSize(width: size, height: size)).image { r in
            if let k = kidPix {
                r.cgContext.interpolationQuality = .none
                k.draw(in: CGRect(x: 4, y: 4, width: size - 8, height: size - 8))
            } else {
                LevelDraw.icon(t, r.cgContext, size: size)
            }
        }
        made[t] = img
        return img
    }
}

struct PaperView: UIViewRepresentable {
    let model: LevelsModel
    func makeUIView(context: Context) -> LevelPaperView { LevelPaperView(model: model) }
    func updateUIView(_ v: LevelPaperView, context: Context) {}
}

/// The paper itself: draws the page every frame, moves time on, and turns touches into pieces or zoom.
final class LevelPaperView: UIView {
    private let model: LevelsModel
    private var world: LevelWorld { model.world }
    private var view = LevelDraw.View(s: 20, ox: 0, oy: 0)
    private var fitted = false
    private var link: CADisplayLink?
    private var last: CFTimeInterval = 0

    private var stroke: LevelStroke?
    /// The hand has hold of a man or a dinosaur.
    private var lifting = false
    private var strokeStarted: CFTimeInterval = 0
    private var fingers: [UITouch] = []
    private var pinch: (centre: CGPoint, distance: Double, view: LevelDraw.View)?

    /// The pieces' column covers the paper's left edge.
    static let column = 156.0

    init(model: LevelsModel) {
        self.model = model
        super.init(frame: .zero)
        isMultipleTouchEnabled = true
        contentMode = .redraw
        backgroundColor = UIColor(red: 0.81, green: 0.9, blue: 0.98, alpha: 1)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        link?.invalidate()
        guard window != nil else { endStroke(); return } // left for the first screen in the middle of a drag: it's kept
        let l = CADisplayLink(target: self, selector: #selector(tick(_:)))
        l.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
        l.add(to: .main, forMode: .common)
        link = l
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if !fitted && bounds.width > 0 { view = .whole(world.page, in: frameForPaper); fitted = true }
    }

    /// Where the paper goes: to the right of the column of pieces.
    private var frameForPaper: CGRect {
        CGRect(x: LevelPaperView.column + 12, y: 12, width: Double(bounds.width) - LevelPaperView.column - 24, height: Double(bounds.height) - 24)
    }

    @objc private func tick(_ l: CADisplayLink) {
        let now = l.timestamp
        let dt = last == 0 ? 1.0 / 60 : min(0.1, now - last) // a slow frame doesn't make the men jump
        last = now
        world.advance(dt)
        for s in world.sounds { play(s) }
        world.sounds.removeAll()
        model.refresh()
        setNeedsDisplay()
    }

    private func play(_ s: LevelSound) {
        let synth = Speaker.synth
        switch s {
        case .out: synth.play(.pop, pitch: 0.8, gain: 0.5)
        case .hop: synth.play(.plip, pitch: 1.2, gain: 0.35)
        case .boing: synth.play(.boing)
        case .whee: synth.play(.whistle, pitch: 1.1, gain: 0.45)
        case .splash: synth.play(.glug, pitch: 1, gain: 0.8); synth.play(.bubble, pitch: 0.8, gain: 0.5)
        case .slip: synth.play(.oops, pitch: 1.15, gain: 0.7)
        case .oof: synth.play(.pat, pitch: 1, gain: 0.7)
        case .splat: synth.play(.thud, pitch: 0.8)
        case .bonk: synth.play(.thud, pitch: 1.7, gain: 0.6)
        case .trap: synth.play(.shutter, pitch: 0.7)
        case .home: synth.play(.ping, pitch: Double.random(in: 1...1.3), gain: 0.6)
        case .allHome: synth.play(.magic)
        case .fire: synth.play(.whoosh, pitch: 0.45, gain: 0.8); synth.play(.crackle, pitch: 0.8, gain: 0.5)
        case .yowch: synth.play(.whistle, pitch: 1.9, gain: 0.35); synth.play(.fizz, pitch: 1.5, gain: 0.35)
        case .rumble: synth.play(.boom, pitch: 0.4, gain: 0.5)
        case .erupt: synth.play(.boom, pitch: 0.8, gain: 1); synth.play(.crackle, pitch: 0.6, gain: 0.6)
        case .roar: synth.play(.roar, pitch: 1, gain: 0.9)
        case .chomp: synth.play(.shutter, pitch: 0.5, gain: 0.9); synth.play(.thud, pitch: 1.2, gain: 0.5)
        case .gulp: synth.play(.bubble, pitch: 0.5, gain: 0.9)
        case .burp: synth.play(.burp, pitch: Double.random(in: 0.85...1.1), gain: 1)
        case .clang: synth.play(.clang, pitch: 1, gain: 0.6)
        }
    }

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        LevelDraw.draw(ctx, world, view, size: bounds.size, held: stroke?.held ?? [])
    }

    // MARK: Touches

    /// Where on the paper a finger is, in squares.
    private func spot(_ t: UITouch) -> (x: Double, y: Double) {
        let p = t.location(in: self)
        return ((Double(p.x) - view.ox) / view.s, (Double(p.y) - view.oy) / view.s)
    }

    private func square(_ t: UITouch) -> (Int, Int) {
        let p = spot(t)
        return (Int(floor(p.x)), Int(floor(p.y)))
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches where !fingers.contains(t) {
            if !model.zooming, !fingers.isEmpty {
                // The paper stays put: the newest finger draws, and one already there (a hand resting on the glass)
                // stops drawing.
                endStroke()
                fingers.removeAll()
            }
            fingers.append(t)
        }
        if fingers.count == 1, let t = fingers.first {
            let (c, r) = square(t), p = spot(t)
            if model.tool == .hand, world.pickUp(p.x, p.y) {
                lifting = true
                return
            }
            stroke = LevelStroke(model.tool, on: world.page, at: c, r)
            strokeStarted = CACurrentMediaTime()
            apply()
        } else if fingers.count >= 2 {
            endStroke() // a second finger: zooming, not drawing
            startPinch()
        }
    }

    /// Another finger has come down: a drag only just begun is taken back, a longer one is kept.
    private func endStroke() {
        if lifting { world.letGo(); lifting = false }
        defer { stroke = nil }
        guard let s = stroke, s.isOn(world.page) else { return }
        if CACurrentMediaTime() - strokeStarted < 0.35 { world.page = s.before } else { model.drew(before: s.before) }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        if pinch != nil, fingers.count >= 2 {
            movePinch()
        } else if lifting, let t = fingers.first {
            let p = spot(t)
            world.carry(p.x, p.y)
        } else if var s = stroke, let t = fingers.first {
            let (c, r) = square(t)
            if (c, r) != s.last {
                s.move(to: c, r)
                stroke = s
                apply()
            }
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { finish(touches) }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { finish(touches) }

    private func finish(_ touches: Set<UITouch>) {
        fingers.removeAll { touches.contains($0) }
        if lifting, fingers.isEmpty { world.letGo(); lifting = false }
        if let s = stroke, fingers.isEmpty {
            if s.isOn(world.page) { model.drew(before: s.before) }
            stroke = nil
        }
        if fingers.count < 2 { pinch = nil }
        if fingers.count >= 2 { startPinch() }
    }

    private func apply() {
        guard var s = stroke else { return }
        guard s.isOn(world.page) else { stroke = nil; return }
        let next = s.draw()
        stroke = s
        guard next != world.page else { return }
        world.page = next
        switch s.tool {
        case .eraser: Speaker.synth.play(.swoosh, pitch: 1.6, gain: 0.25)
        case .block, .water, .ladder, .slide, .waterslide, .hand: Speaker.synth.play(.tick, pitch: 0.9 + Double(s.path.count % 5) * 0.06, gain: 0.35)
        default: Speaker.synth.play(.pop, pitch: 1, gain: 0.5)
        }
    }

    private func startPinch() {
        guard fingers.count >= 2 else { return }
        let a = fingers[0].location(in: self), b = fingers[1].location(in: self)
        pinch = (CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2), max(1, hypot(Double(a.x - b.x), Double(a.y - b.y))), view)
    }

    private func movePinch() {
        guard let p = pinch, fingers.count >= 2 else { return }
        let a = fingers[0].location(in: self), b = fingers[1].location(in: self)
        let centre = CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
        let d = max(1, hypot(Double(a.x - b.x), Double(a.y - b.y)))
        let s = min(80, max(LevelDraw.View.whole(world.page, in: frameForPaper).s, p.view.s * d / p.distance))
        // The spot of paper under the fingers stays under them, but the paper never leaves the screen.
        let wx = (Double(p.centre.x) - p.view.ox) / p.view.s, wy = (Double(p.centre.y) - p.view.oy) / p.view.s
        view = LevelDraw.View(s: s, ox: Double(centre.x) - wx * s, oy: Double(centre.y) - wy * s).kept(world.page, in: frameForPaper)
    }
}
#endif
