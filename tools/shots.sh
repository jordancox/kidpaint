#!/opt/homebrew/bin/bash
# Downloads a cloud run's screenshots into .cache/shots/<run>/, turns the iPad's side-on ones the right way (the
# simulator's screen stays upright when the app turns), and prints where they are.
#   tools/shots.sh <run id>
set -euo pipefail
cd "$(dirname "$0")/.."
RUN=${1:?usage: tools/shots.sh <run id>}
D=.cache/shots/$RUN
rm -rf "$D" && mkdir -p "$D"
timeout -k 10 300 gh run download "$RUN" -n shots -D "$D"
shopt -s nullglob
for f in "$D"/shots/ipad-side-*.png; do
  w=$(sips -g pixelWidth "$f" | awk '/pixelWidth/{print $2}'); h=$(sips -g pixelHeight "$f" | awk '/pixelHeight/{print $2}')
  [ "$w" -lt "$h" ] && sips -r "${TURN:-90}" "$f" >/dev/null
done
ls "$D"/shots/*.png
