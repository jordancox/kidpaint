#!/opt/homebrew/bin/bash
# Copies JS Kid Pix's pictures and sounds (https://github.com/vikrum/kidpix, GPL-3.0, by Vikrum Nijjar) into the app,
# at the commit below, into ios/App/KidPix/. The app is Kid Pix rebuilt in Swift (ios/App/Sources/KidPix/), which
# loads these files by the same names the JavaScript used ("img/kp-m_27.png", "sndmp3/oops0.wav.mp3"). The JavaScript
# itself stays in .cache/ as the reference the Swift is checked against; none of it goes in the app.
#   tools/vendor_kidpix.sh            fetch and copy (replaces ios/App/KidPix)
set -euo pipefail
cd "$(dirname "$0")/.."
COMMIT=99c67f3427d229f7db60b03dcf19df4d8c2a8ecf   # main on 3 Apr 2025
OUT=ios/App/KidPix
WORK=.cache/kidpix-$COMMIT
start=$SECONDS
if [ ! -d "$WORK/src" ]; then
  rm -rf "$WORK" && mkdir -p "$WORK/src"
  timeout -k 5 180 gh api "repos/vikrum/kidpix/tarball/$COMMIT" > "$WORK/kp.tgz"
  tar -xzf "$WORK/kp.tgz" -C "$WORK/src" --strip-components=1
fi
S=$WORK/src
rm -rf "$OUT" && mkdir -p "$OUT"
cp "$S/LICENSE" "$S/NOTICE" "$OUT/"
cp -R "$S/img" "$S/sndmp3" "$S/static" "$OUT/"
echo "$COMMIT" > "$OUT/COMMIT"
echo "JS Kid Pix $COMMIT pictures and sounds in $OUT: $(du -sh "$OUT" | cut -f1) ($((SECONDS - start)) s)"
