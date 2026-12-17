// The Kid Pix screen on the iPad, laid out as JS Kid Pix's page is on a screen this size (index.html, kidpix.css):
// the colour bar (current colour, 32 swatches, palette arrows) and the column of thirteen tools down the left, two rows
// of the tool's choices along the top, the picture below them. Under the colours sit the tricks of the tool in use
// (Tricks.swift: what the web version read from the keyboard, as picture buttons that stay on until tapped again), and
// at the bottom of the tool column, the way home to the picker.
#if os(iOS)
import SwiftUI
import UIKit

struct KidPixView: UIViewControllerRepresentable {
    var onHome: () -> Void
    func makeUIViewController(context: Context) -> KidPixController { KidPixController(onHome: onHome) }
    func updateUIViewController(_ vc: KidPixController, context: Context) {}
}

/// Chrome's plain button, which Kid Pix's buttons are: a light grey face and a thin grey edge.
private enum Face {
    static let face = UIColor(white: 239 / 255, alpha: 1)
    static let pressed = UIColor(white: 210 / 255, alpha: 1)
    static let lit = UIColor(white: 120 / 255, alpha: 1)
    static let edge = UIColor(white: 118 / 255, alpha: 1)
    /// A trick that's on: yellow, so its picture still shows.
    static let trick = UIColor(red: 1, green: 0.86, blue: 0.35, alpha: 1)
}

final class KPButton: UIControl {
    var onTap: (() -> Void)?
    var onLong: (() -> Void)? { didSet { if onLong != nil && longPress == nil { addLong() } } }
    /// Act when the finger lands (Kid Pix's main buttons and swatches listen for mousedown), not when it lifts.
    var actOnDown = false
    /// A trick that's switched on.
    var lit = false { didSet { paint() } }
    /// The colour it lights up in, if not the usual grey.
    var litFace: UIColor? { didSet { paint() } }
    var tint: UIColor? { didSet { paint() } }
    private var longPress: UILongPressGestureRecognizer?

    override init(frame: CGRect) {
        super.init(frame: frame)
        layer.borderWidth = 1
        layer.borderColor = Face.edge.cgColor
        clipsToBounds = true
        paint()
        addTarget(self, action: #selector(down), for: .touchDown)
        addTarget(self, action: #selector(up), for: .touchUpInside)
    }

    required init?(coder: NSCoder) { fatalError() }

    override var isHighlighted: Bool { didSet { paint() } }

    private func paint() {
        if let tint { backgroundColor = tint; return }
        backgroundColor = lit ? (litFace ?? Face.lit) : (isHighlighted ? Face.pressed : Face.face)
        layer.borderWidth = lit && litFace != nil ? 3 : 1
    }

    private func addLong() {
        let g = UILongPressGestureRecognizer(target: self, action: #selector(long(_:)))
        g.minimumPressDuration = 0.45
        addGestureRecognizer(g)
        longPress = g
    }

    @objc private func down() { if actOnDown { onTap?() } }
    @objc private func up() { if !actOnDown { onTap?() } }
    @objc private func long(_ g: UILongPressGestureRecognizer) { if g.state == .began { onLong?() } }

    /// A picture from Kid Pix's img/ folder, shown with hard pixel edges at the given size (natural if nil).
    func picture(_ img: CGImage?, size: CGSize? = nil) {
        guard let img else { return }
        let v = UIImageView(image: UIImage(cgImage: img))
        v.layer.magnificationFilter = .nearest
        v.layer.minificationFilter = .nearest
        let s = size ?? CGSize(width: img.width, height: img.height)
        v.frame = CGRect(x: (bounds.width - s.width) / 2, y: (bounds.height - s.height) / 2, width: s.width, height: s.height)
        v.isUserInteractionEnabled = false
        addSubview(v)
    }

    func caption(_ text: String, font: UIFont, colour: UIColor = .black) {
        let l = UILabel(frame: bounds)
        l.text = text
        l.font = font
        l.textColor = colour
        l.textAlignment = .center
        l.adjustsFontSizeToFitWidth = true
        l.minimumScaleFactor = 0.4
        l.isUserInteractionEnabled = false
        addSubview(l)
    }
}

/// Where the finger draws. It hands Kid Pix mouse events: down, every move (the coalesced ones too, so fast strokes
/// stay smooth), up. A finger that slides off the picture ends the stroke there, as the mouse leaving the canvas did.
final class CanvasTouchView: UIView {
    private var tracking: UITouch?
    private var hovering = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        isMultipleTouchEnabled = false
        // An Apple Pencil held above the glass moves the "mouse" without pressing, as hovering did on the web.
        addGestureRecognizer(UIHoverGestureRecognizer(target: self, action: #selector(hover(_:))))
    }

    required init?(coder: NSCoder) { fatalError() }

    private func ev(_ type: String, _ p: CGPoint) -> Ev {
        Ev(type: type, _x: floor(Double(p.x)), _y: floor(Double(p.y)))
    }

    private func inside(_ p: CGPoint) -> Bool { p.x >= 0 && p.y >= 0 && p.x < bounds.width && p.y < bounds.height }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard tracking == nil, let t = touches.first else { return }
        tracking = t
        ev_canvas(ev("mousedown", t.location(in: self)))
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = tracking, touches.contains(t) else { return }
        for c in event?.coalescedTouches(for: t) ?? [t] {
            let p = c.location(in: self)
            if !inside(p) { leave(); return }
            ev_canvas(ev("mousemove", p))
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = tracking, touches.contains(t) else { return }
        tracking = nil
        let p = t.location(in: self)
        ev_canvas(ev("mouseup", CGPoint(x: min(max(p.x, 0), bounds.width - 1), y: min(max(p.y, 0), bounds.height - 1))))
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { touchesEnded(touches, with: event) }

    /// The web's mouseleave: the tool gets a mouseup where the finger last was, and the passing layers are wiped.
    private func leave() {
        tracking = nil
        if let last = KP.Current.ev { KP.Current.tool.mouseup(last) }
        KP.Display.clearPreview()
        KP.Display.clearAnim()
        KP.Display.clearBnim()
    }

    @objc private func hover(_ g: UIHoverGestureRecognizer) {
        guard tracking == nil else { return }
        switch g.state {
        case .began, .changed:
            hovering = true
            ev_canvas(ev("mousemove", g.location(in: self)))
        default:
            if hovering { hovering = false; leave() }
        }
    }
}

final class KidPixController: UIViewController {
    private let onHome: () -> Void
    private var built = false
    private let canvasView = CanvasTouchView()
    private var layerViews: [CALayer] = []
    private var link: CADisplayLink?
    private let submenu = UIView()
    private let currentColor = UIView()
    private var swatches: [KPButton] = []
    private var tricks: [(KPButton, Trick)] = []
    private var tricksShown = ""
    private var tricksTop: CGFloat = 0
    private var shownMenu = ""
    private static let audio = KidPixAudio()
    nonisolated(unsafe) private static var started = false

    init(onHome: @escaping () -> Void) {
        self.onHome = onHome
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if !built, view.bounds.width > 200 { build() }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if link == nil {
            let l = CADisplayLink(target: self, selector: #selector(frame))
            l.add(to: .main, forMode: .common)
            link = l
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        link?.invalidate()
        link = nil
        KidPixStore.saveNow()
    }

    // MARK: Building the screen

    private func build() {
        built = true
        let W = view.bounds.width, H = view.bounds.height
        let cw = Int(W - 101), ch = Int(H - 101)

        if !KidPixController.started || KP.Display.main_canvas.width != cw || KP.Display.main_canvas.height != ch {
            let had = KidPixController.started ? KP.Display.main_canvas.cgImage : KidPixStore.load()
            KP.Display.setup(width: cw, height: ch)
            KP.Sounds.player = KidPixController.audio
            KidPixController.audio.warm(KP.Sounds.Library.files.values.flatMap { $0 })
            KP.Submenu.registerAll()
            KP.Display.store = { _ in KidPixStore.saveSoon() }
            KP.MainBar.onSave = { c in KidPixStore.toPhotos(c) }
            KP.Display.loadFromLocalStorage(had)
            if !KidPixController.started {
                init_kiddo_defaults()
                init_subtool_bars()
            }
            KidPixController.started = true
        }
        KP.Submenu.onChange = { [weak self] in self?.refresh() }

        // The picture: a blue edge on the top and left, as the canvas's border, then the five layers.
        let edge = UIView(frame: CGRect(x: 100, y: 100, width: W - 100, height: H - 100))
        edge.backgroundColor = UIColor(red: 0, green: 0, blue: 1, alpha: 1)
        view.addSubview(edge)
        canvasView.frame = CGRect(x: 101, y: 101, width: CGFloat(cw), height: CGFloat(ch))
        canvasView.backgroundColor = .white
        view.addSubview(canvasView)
        for _ in KP.Display.layers {
            let l = CALayer()
            l.frame = canvasView.bounds
            l.magnificationFilter = .nearest
            l.minificationFilter = .nearest
            l.contentsGravity = .resize
            l.contentsScale = 1
            canvasView.layer.addSublayer(l)
            layerViews.append(l)
        }
        for c in KP.Display.layers { c.dirty = true }

        // The colour bar: the colour in use, 32 swatches two across, the palette arrows.
        currentColor.frame = CGRect(x: 0, y: 0, width: 50, height: 50)
        currentColor.layer.borderWidth = 1
        currentColor.layer.borderColor = Face.edge.cgColor
        view.addSubview(currentColor)
        for i in 0..<32 {
            let b = KPButton(frame: CGRect(x: CGFloat(i % 2) * 25, y: 51 + CGFloat(i / 2) * 25, width: 25, height: 25))
            b.onTap = { [weak self] in KP.MainBar.colorSelect(i, long: false); self?.refresh() }
            b.onLong = { [weak self] in KP.MainBar.colorSelect(i, long: true); self?.refresh() }
            view.addSubview(b)
            swatches.append(b)
        }
        let prev = KPButton(frame: CGRect(x: 0, y: 451, width: 25, height: 25))
        prev.caption("←", font: .systemFont(ofSize: 15))
        prev.actOnDown = true
        prev.onTap = { [weak self] in KP.MainBar.colorprev(); self?.refresh() }
        let next = KPButton(frame: CGRect(x: 25, y: 451, width: 25, height: 25))
        next.caption("→", font: .systemFont(ofSize: 15))
        next.actOnDown = true
        next.onTap = { [weak self] in KP.MainBar.colornext(); self?.refresh() }
        view.addSubview(prev)
        view.addSubview(next)

        // Under them, the tricks of the tool in use (Tricks.swift: the keyboard's keys, as pictures).
        tricksTop = 486

        // The tools.
        for (i, m) in MainButton.allCases.enumerated() {
            let b = KPButton(frame: CGRect(x: 50, y: CGFloat(i) * 50, width: 50, height: 50))
            b.picture(KPImage.named(m.image).cgImage, size: CGSize(width: 48, height: 48))
            b.accessibilityLabel = m.title
            b.actOnDown = true
            b.onTap = { [weak self] in Tricks.press(m); self?.refresh() }
            view.addSubview(b)
        }

        // Home, to the picker.
        let home = KPButton(frame: CGRect(x: 50, y: H - 50, width: 50, height: 50))
        let house = UIImageView(image: UIImage(systemName: "house.fill"))
        house.tintColor = .darkGray
        house.frame = CGRect(x: 12, y: 12, width: 26, height: 26)
        house.contentMode = .scaleAspectFit
        house.isUserInteractionEnabled = false
        home.addSubview(house)
        home.accessibilityLabel = "Home"
        home.onTap = { [weak self] in KidPixStore.saveNow(); self?.onHome() }
        view.addSubview(home)

        submenu.frame = CGRect(x: 100, y: 0, width: W - 100, height: 100)
        view.addSubview(submenu)
        shownMenu = ""
        refresh()
        if Launch.demo { KidPixDemo.run(tool: Launch.tool) ; refresh() }
    }

    // MARK: Keeping the buttons in step with Kid Pix

    private func refresh() {
        currentColor.backgroundColor = UIColor(cgColor: CSS.color(KP.Current.color).cg)
        let pal = KP.Colors.currentPalette()
        for (i, b) in swatches.enumerated() { b.tint = UIColor(cgColor: CSS.color(pal[i]).cg) }
        Tricks.apply()
        if Tricks.look() != tricksShown { buildTricks() }
        for (b, t) in tricks { b.lit = Tricks.on.contains(t) }
        if KP.Submenu.shown != shownMenu || KP.Submenu.shown == "sprites" || KP.Submenu.shown == "alphabettoolbar" {
            shownMenu = KP.Submenu.shown
            buildMenu()
        }
    }

    /// The tool's trick buttons, one under another below the colours, each a picture of what it does.
    private func buildTricks() {
        tricksShown = Tricks.look()
        for (b, _) in tricks { b.removeFromSuperview() }
        tricks = []
        for (i, t) in Tricks.list().enumerated() {
            let b = KPButton(frame: CGRect(x: 0, y: tricksTop + CGFloat(i) * 64, width: 50, height: 60))
            b.picture(Tricks.picture(t), size: CGSize(width: 46, height: 46))
            b.litFace = Face.trick
            b.accessibilityLabel = t.name
            b.actOnDown = true
            b.onTap = { [weak self] in Tricks.tap(t); self?.refresh() }
            view.addSubview(b)
            tricks.append((b, t))
        }
    }

    private func buildMenu() {
        submenu.subviews.forEach { $0.removeFromSuperview() }
        var x: CGFloat = 0, y: CGFloat = 0
        let width = submenu.bounds.width
        func place() -> CGRect {
            if x + 50 > width { x = 0; y += 50 }
            defer { x += 50 }
            return CGRect(x: x, y: y, width: 50, height: 50)
        }
        if shownMenu == "alphabettoolbar" {
            for letter in alphabetLetters() {
                let b = KPButton(frame: place())
                b.caption(letter, font: UIFont(name: "Helvetica-Bold", size: 40) ?? .boldSystemFont(ofSize: 40))
                b.onTap = { [weak self] in alphabetLetterTap(letter); self?.refresh() }
                submenu.addSubview(b)
            }
            let b = KPButton(frame: place())
            b.caption("↪", font: .boldSystemFont(ofSize: 34))
            b.actOnDown = true
            b.onTap = { [weak self] in alphabetNextPage(); self?.buildMenu() }
            submenu.addSubview(b)
            return
        }
        guard let items = KP.Submenu.menus[shownMenu]?() else { return }
        for item in items {
            let frame = place()
            if case .invisible = item.icon { continue }
            let b = KPButton(frame: frame)
            b.accessibilityLabel = item.name
            switch item.icon {
            case .img(let p): b.picture(KPImage.named(p).cgImage, size: CGSize(width: 36, height: 36))
            case .js(let f): b.picture(f())
            case .text(let t): b.caption(t, font: .systemFont(ofSize: 13))
            case .emoji(let e): b.caption(e, font: .systemFont(ofSize: 26))
            case .sprite(let sheet, let col, let row):
                b.picture(extractSprite(KPImage.named(sheet), 32, col, row, 0).cgImage)
            case .invisible: break
            }
            let handler = item.handler
            b.onTap = { [weak self] in KP.Sounds.submenuoption(); handler(false); self?.refresh() }
            b.onLong = { [weak self] in KP.Sounds.submenuoption(); handler(true); self?.refresh() }
            submenu.addSubview(b)
        }
    }

    // MARK: Showing the layers

    @objc private func frame() {
        let layers = KP.Display.layers
        var changed = false
        for (i, c) in layers.enumerated() where c.dirty && i < layerViews.count {
            if !changed { CATransaction.begin(); CATransaction.setDisableActions(true); changed = true }
            layerViews[i].contents = c.cgImage
            c.dirty = false
        }
        if changed { CATransaction.commit() }
    }
}

/// The picture between launches (Kid Pix kept it in the browser's local storage), and saving to Photos.
enum KidPixStore {
    private static let name = "kidpix.png"
    nonisolated(unsafe) private static var pending: DispatchWorkItem?

    static func load() -> CGImage? { Store.read(name).flatMap(Bitmap.load) }

    /// Kid Pix saved after every change; here the newest picture is written a second after the last change.
    static func saveSoon() {
        pending?.cancel()
        let w = DispatchWorkItem { saveNow() }
        pending = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: w)
    }

    static func saveNow() {
        pending?.cancel()
        pending = nil
        guard let img = KP.Display.main_canvas.cgImage else { return }
        Store.write(name) { Bitmap.png(img) }
    }

    /// The save button: the picture on white, into the Photos library.
    static func toPhotos(_ c: Canvas2D) {
        let flat = Canvas2D(c.width, c.height)
        flat.fillStyle = "white"
        flat.fillRect(0, 0, Double(c.width), Double(c.height))
        flat.drawImage(c, 0, 0)
        guard let img = flat.cgImage else { return }
        UIImageWriteToSavedPhotosAlbum(UIImage(cgImage: img), nil, nil, nil)
    }
}
#endif
