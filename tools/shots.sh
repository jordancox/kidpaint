#!/opt/homebrew/bin/bash
# Downloads a cloud run's screenshots into .cache/shots/<run>/, cuts each iPad one down to the app, and prints where
# they are. The simulator's screen stays upright, and iPadOS 26 shows a landscape-only app as a band across the middle
# of it (on the real iPad, turned sideways, it fills the screen), so the black above and below is cut off.
#   tools/shots.sh <run id>
set -euo pipefail
cd "$(dirname "$0")/.."
RUN=${1:?usage: tools/shots.sh <run id>}
D=.cache/shots/$RUN
rm -rf "$D" && mkdir -p "$D"
timeout -k 10 300 gh run download "$RUN" -n shots -D "$D"
shopt -s nullglob
for f in "$D"/shots/ipad-side-*.png; do
  python3 - "$f" <<'PY'
import sys
from PIL import Image
f = sys.argv[1]
im = Image.open(f).convert("RGB")
if im.height > im.width:  # upright screen: keep the rows that aren't black
    box = im.point(lambda v: 255 if v > 20 else 0).getbbox()
    if box: im.crop((0, box[1], im.width, box[3])).save(f)
PY
done
ls "$D"/shots/*.png
