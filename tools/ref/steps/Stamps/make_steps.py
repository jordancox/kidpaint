# Writes the JSON steps files in this folder: the same actions, at the same places, as
# tools/check/StampsCheck.swift, for tools/ref/draw.mjs to do in the original JS Kid Pix. Change both together.
#   python3 tools/ref/steps/Stamps/make_steps.py tools/ref/steps/Stamps
# The first stamp after a sheet change waits 400 ms: the web loads the sheet before the stamp is ready.
import json, sys, os
out = sys.argv[1]
def nth(k): return {"eval": f"document.querySelectorAll('#genericsubmenu button')[{k}].click()"}
W = {"wait": 80}
def tap(x, y): return {"tap": [x, y]}
def key(k, down=True): return {"key": k, "down": down}

# A. sprites
A = [{"tool": "stamp"}, {"wait": 300}]
navs = [[], [("Next Page", False)], [("Next Stamp Pack", False)], [("Next Stamp Pack", False)] * 2, [("Next Page", True)],
        [("Next Stamp Pack", True)] * 4, [("Next Page", True)], [("Next Stamp Pack", False)]]
for r, nav in enumerate(navs):
    for name, long in nav:
        A.append({"menu": name, "right": True} if long else {"menu": name})
    for j in range(14):
        A += [nth(j), {"wait": 400} if j == 0 else W, tap(45 + 72 * j, 40 + 88 * r)]
A += [nth(3), W, tap(500, 700), {"tool": "undo"}]

# B. sprites with the switches
B = [{"tool": "stamp"}, {"wait": 300}, tap(100, 100),
     key("Shift"), tap(250, 100), key("Shift", False),
     key("Meta"), tap(480, 130), key("Shift"), tap(850, 250), key("Shift", False), key("Meta", False),
     nth(2), W, tap(100, 250),
     key("Alt"), tap(100, 350), key("Alt", False),
     key("Control"), tap(250, 350), key("Alt"), tap(400, 350), key("Alt", False), key("Control", False)]

# C. stickers
C = [key("Meta"), {"tool": "stamp"}, key("Meta", False)]
for n, x, y in [(1, 140, 135), (2, 410, 135), (3, 680, 135), (4, 950, 135), (5, 140, 400)]:
    C += [{"menu": f"Kid Pix Sticker {n}"}, {"wait": 150}, tap(x, y)]
C += [tap(300, 650)]
C += [{"menu": "Kid Pix Sticker 1"}, {"wait": 150}, {"eval": "KiddoPaint.Current.modifiedRange = -50"}, tap(410, 400)]
C += [{"menu": "Kid Pix Sticker 6"}, {"wait": 150}, {"stroke": [[600, 400], [700, 400]]}]
C += [{"menu": "Kid Pix Sticker 3"}, {"wait": 150}, key("Control"), tap(950, 600), key("Control", False)]

# D. alphabet
colours = [7, 17, 12, 23, 29, 0, 20, 6, 14, 28, 9, 16, 25]
D = [{"tool": "alphabet"}]
def row(start, y):
    s = []
    for i in range(13):
        s += [{"tool": f"xal{start + i}"}, {"color": colours[i]}, tap(20 + 80 * i, y)]
    return s
D += row(0, 90) + row(13, 180) + [{"tool": "alnext"}] + row(0, 270) + row(13, 360) + [{"tool": "alnext"}]
ABC = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
def letter(l, c, x, pre, post, y=520):
    return [{"tool": f"xal{ABC.index(l)}"}, {"color": c}] + pre + [tap(x, y)] + post
D += letter("K", 17, 20, [key("Shift")], [key("Shift", False)])
D += letter("R", 7, 150, [key("Alt")], [key("Alt", False)])
D += letter("G", 12, 230, [key("Control")], [key("Control", False)])
D += letter("F", 23, 310, [key("Alt"), key("Control")], [key("Alt", False), key("Control", False)])
D += letter("B", 29, 400, [key("Shift"), {"eval": "KiddoPaint.Current.modifiedRange = 20"}], [key("Shift", False)])
D += letter("C", 7, 560, [{"eval": "KiddoPaint.Current.modifiedCtrlRange = 50"}], [])
D += letter("B", 20, 700, [key("Shift")], [key("Shift", False)])
D += letter("C", 7, 830, [], [])
D += letter("M", 23, 547, [{"eval": "KiddoPaint.Tools.Stamp.seed = 5; KiddoPaint.Current.multiplier = 3"}], [], y=700)

# E. truck
E = [{"tool": "stamp"}, {"wait": 300}, {"menu": "Next Stamp Pack"}]
for r in range(3):
    for j in range(14):
        E += [nth(j), {"wait": 400} if j == 0 else W, tap(45 + 72 * j, 40 + 72 * r)]
    E.append({"menu": "Next Page"})
E.append({"tool": "truck"})
for k in range(13):
    px, py = 45 + 72 * k, 40 + 72 * (k % 3)
    E += [nth(k), {"stroke": [[px, py], [px, 300 + 130 * (k % 3)]]}]
E += [nth(13), {"menu": "Truck 1"}, key("Control"), {"stroke": [[621, 112], [900, 660]]}, key("Control", False)]
E += [{"stroke": [[189, 184], [289, 364]]}]
E += [key("Space"), key("Space", False), tap(200, 680)]

for name, steps in [("A-sprites", A), ("B-sprites-switches", B), ("C-stickers", C), ("D-alphabet", D), ("E-truck", E)]:
    with open(os.path.join(out, name + ".json"), "w") as f:
        f.write("[\n" + ",\n".join(json.dumps(s, ensure_ascii=False) for s in steps) + "\n]\n")
    print(name, len(steps), "steps")
