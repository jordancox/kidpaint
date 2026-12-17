#!/usr/bin/env python3
"""Writes ios/App/Sources/KidPix/Sounds.swift from JS Kid Pix's js/sounds/sounds.js: every sound list and every
named sound function, the same names in Swift, so no sound is missed or mistyped. Fails if sounds.js has a sound
function in a shape it doesn't know, or names a file the app doesn't have.
    python3 tools/gen_sounds.py   (after tools/vendor_kidpix.sh)
"""
import pathlib
import re
import sys

root = pathlib.Path(__file__).resolve().parent.parent
commit = (root / "ios/App/KidPix/COMMIT").read_text().strip()
src = (root / f".cache/kidpix-{commit}/src/js/sounds/sounds.js").read_text()
app = root / "ios/App/KidPix"

lists = {}
for name, body in re.findall(r"KiddoPaint\.Sounds\.Library\.(\w+) = \[(.*?)\];", src, re.S):
    lists[name] = re.findall(r"new Audio\('([^']+)'\)", body)
english = dict(re.findall(r"'(.)': '(sndmp3/english/[^']+)'", src))

funcs = []
unknown = []
for name, body in re.findall(r"^KiddoPaint\.Sounds\.(\w+) = function\(\) \{(.*?)\n\}", src, re.S | re.M):
    m = re.fullmatch(r"\s*KiddoPaint\.Sounds\.Library\.(playRand|playSingle|playIdx)\('(\w+)'(?:, (\d+))?\);\s*", body)
    if not m:
        unknown.append(name)
        continue
    how, lib, idx = m.groups()
    call = f'Library.{how}("{lib}"' + (f", {idx})" if idx else ")")
    funcs.append(f"        static func {name}() {{ {call} }}")
if unknown:
    sys.exit(f"sound functions of an unknown shape: {unknown}")

missing = [f for files in lists.values() for f in files if not (app / f).exists()]
missing += [f for f in english.values() if not (app / f).exists()]
if missing:
    sys.exit(f"{len(missing)} sound files named but not in the app, e.g. {missing[:3]}")

def arr(xs):
    return "[" + ", ".join(f'"{x}"' for x in xs) + "]"

out = f"""// Made by tools/gen_sounds.py from JS Kid Pix's js/sounds/sounds.js (commit {commit[:10]}): don't edit by hand.
// Every sound by the same name as in Kid Pix: KiddoPaint.Sounds.pencil() → KP.Sounds.pencil().
import Foundation

/// Plays sound files from the app's KidPix folder. A web page's Audio: play() on one already playing carries on.
protocol KPAudio: AnyObject {{
    func play(_ file: String)
    /// A new player each time, so the same sound can overlap itself (the letters).
    func playFresh(_ file: String)
    /// Plays, then calls back when it ends (the doorbell eraser's ding-dong, then its creak).
    func play(_ file: String, then: @escaping () -> Void)
}}

extension KP {{
    enum Sounds {{
        nonisolated(unsafe) static var player: KPAudio?

        enum Library {{
            nonisolated(unsafe) static var enabled = true
            static let files: [String: [String]] = [
{chr(10).join(f'                "{k}": {arr(v)},' for k, v in lists.items())}
            ]
            static let english: [String: String] = [
{chr(10).join(f'                "{k}": "{v}",' for k, v in english.items())}
            ]

            static func playRand(_ sound: String) {{
                guard enabled, let l = files[sound], !l.isEmpty else {{ return }}
                player?.play(l[Int(floor(JS.random() * Double(l.count)))])
            }}

            static func playKey(_ key: String) {{
                guard enabled, let f = english[key] else {{ return }}
                player?.playFresh(f)
            }}

            static func playIdx(_ sound: String, _ idx: Int) {{
                guard enabled, let l = files[sound], idx < l.count else {{ return }}
                player?.play(l[idx])
            }}

            static func playSingle(_ sound: String) {{
                guard enabled, let f = files[sound]?.first else {{ return }}
                player?.play(f)
            }}

            /// pplaySingle(...).then(...)
            static func pplaySingle(_ sound: String, then: @escaping () -> Void) {{
                guard enabled, let f = files[sound]?.first, let p = player else {{ then(); return }}
                p.play(f, then: then)
            }}
        }}

{chr(10).join(funcs)}
    }}
}}
"""
(root / "ios/App/Sources/KidPix/Sounds.swift").write_text(out)
print(f"Sounds.swift: {len(lists)} sound lists, {len(english)} letters, {len(funcs)} sound functions")
