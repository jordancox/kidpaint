# Scarabocchio (kidpaint)

A native iPad art app for a child: a picker that opens a few toys. The first toy is **JS Kid Pix**
(https://github.com/vikrum/kidpix, GPL-3.0, Vikrum Nijjar's rebuild of Craig Hickman's 1989 Kid Pix) **rebuilt in
Swift**: same screen, tools, menus, sounds, pictures and quirks, all drawing done natively. Not a web view, and not
our own design of a paint app: when in doubt, do what the JavaScript does. The second toy is a **level maker** with
its own look: a page of orange millimetre graph paper, like a real pad, where you draw blocks, ladders, slides, water,
springs, trap doors, banana peels, dragons, volcanoes, dinosaurs and a hero with a sword and shield, then press Go and
stick men walk out of a door and make their own way to a house. Slapstick, never hurt: a long fall knocks one flat with
stars and he gets up; fire and lava leave him sooty, hair on end, running back the way he came; a dinosaur swallows him
whole and burps him up slimy. This repo is public: nothing about the family goes in it (the hero is "the hero").

## Layout

- `ios/App/KidPix/`: Kid Pix's pictures and sounds, copied by `tools/vendor_kidpix.sh` at a pinned commit. The
  JavaScript itself is in `.cache/kidpix-<commit>/src/js/` (run the script to fetch it): the reference for the port.
- `ios/App/Sources/KidPix/`: the port. One Swift file per JavaScript file, same names (`KiddoPaint.Tools.Pencil` is
  `KP.Tools.Pencil`), so each can be read side by side with its original.
  - `Canvas2D.swift`: the web canvas's drawing commands on Core Graphics (fillStyle, arc, drawImage, patterns,
    getImageData, composite operations…), so tools carry over line by line.
  - `KP.swift`: KiddoPaint.Current, .Display (the five layers, undo), .Colors, submenus, ev_canvas.
  - `Utils.swift`, `Textures.swift`, `Sounds.swift` (made by `tools/gen_sounds.py`; don't edit).
  - `Tools/`, `Menus/`, `Stamps/`: the core tools and menus. `Groups/<name>/`: the rest, ported in groups.
- `ios/App/Sources/Levels/`: the level maker's page, men and drawing, in plain Swift and Core Graphics (no UIKit),
  so the Mac check runs the same code. Time moves in fixed steps of 1/120 s. `LevelWorld.swift` is the men and how
  they get about; `LevelBeasts.swift` the dragons, volcanoes, dinosaurs and the hero. Beasts doze, silent, until Go.
  - Every sound goes through `say`, which limits how often each one is heard, and a man who gets nowhere for ten
    seconds sits down and waits until the page changes: however badly a level traps them, it never turns into a racket.
  - A new piece needs: a character in `Piece`, a tool in `LevelTool` with its button picture, what it does, its
    drawing, its reach in `picture(over:)` if it's bigger than its square (for the eraser and the hand), and a check.
- `ios/App/Sources/UI/`: the iPad screens (SwiftUI/UIKit) and the synth the other toys use. `Store.swift` saves pages and
  pictures, one write at a time; the level maker's checks run it too.
- `tools/check.sh`: builds the port for the Mac and runs `tools/check/` (draws with every tool, checks results,
  saves pictures to `.cache/check/`), then `tools/levels.sh`. Run it after every change; look at the pictures.
- `tools/ipad.sh install`: builds the iPad app on the mini (Xcode from the App Store), signs it with rcodesign from the
  development certificate file (never a keychain), puts it on every paired iPad in reach and opens it; about 11 s.
  `shots` takes the cloud run's screenshots on a simulated iPad; `copy` only builds. The cloud run still builds on push.
- `tools/levels.sh`: the level maker's checks. Each piece gets a small page written as text, and the check makes sure
  the men do what that piece should. Random pages check that no man stays inside a block, leaves the paper or goes
  missing. Pictures go to `.cache/levels/`. `tools/levels.sh film` also films the demo course (`film beasts`: the
  beasts and the hero).

## Porting rules

- Translate, don't redesign. Keep names, order of operations, constants and bugs that change what's drawn. Write a
  one-line comment where Swift has to differ (a web API with no twin, a JavaScript quirk kept on purpose).
- Numbers are `Double`; `Int` only for pixel indices. A canvas is `Canvas2D`; a fill or stroke is `Style`
  (`.css("red")`, a pattern, a gradient); a CSS colour stays a `String`; an event is `Ev`.
- The keyboard's keys become tricks: `Groups/Main/Tricks.swift` gives each tool a few picture buttons under the
  colours, shown only while that tool is chosen, each holding down the key that tool reads (`KP.Current.modified`
  for Shift, `modifiedAlt`, `modifiedCtrl`, `modifiedMeta`, `modifiedTilde`). Rare tricks are left out. Main buttons
  go through `Tricks.press`. A right click is a long press: menu handlers get `long: true`.
- No glfx/WebGL: effects that used it are rewritten on pixels or Core Image, checked against the original's look.
