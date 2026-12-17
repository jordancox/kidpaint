#!/opt/homebrew/bin/bash
# Builds the original JS Kid Pix, unchanged, into .cache/kidpix-ref/ (joined the way its build.sh joins it), so
# tools/ref/draw.mjs can draw with it in headless Chrome: the reference pictures the Swift port is checked against.
set -euo pipefail
cd "$(dirname "$0")/../.."
COMMIT=$(cat ios/App/KidPix/COMMIT)
S=.cache/kidpix-$COMMIT/src
[ -d "$S" ] || bash tools/vendor_kidpix.sh
OUT=.cache/kidpix-ref
rm -rf "$OUT" && mkdir -p "$OUT/js"
for d in init util tools textures submenus brushes builders stamps sounds; do
  for f in $(cd "$S/js/$d" && LC_ALL=C ls *.js); do
    cat "$S/js/$d/$f" >> "$OUT/js/app.js"
    printf '\n;\n' >> "$OUT/js/app.js"
  done
done
cp -R "$S/index.html" "$S/css" "$S/img" "$S/sndmp3" "$S/static" "$OUT/"
echo "reference Kid Pix in $OUT"
