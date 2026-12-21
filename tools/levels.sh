#!/opt/homebrew/bin/bash
# The level maker's checks on the Mac: builds ios/App/Sources/Levels with tools/levels/main.swift and runs it.
#   tools/levels.sh        checks, and pictures in .cache/levels/
#   tools/levels.sh film   also a film of the demo course, .cache/levels/demo.mp4 (film dragon: the dragon page; film beasts: all of them)
set -euo pipefail
cd "$(dirname "$0")/.."
SDK=$(xcrun --sdk macosx --show-sdk-path)
mkdir -p .cache/bin
start=$SECONDS
mapfile -t SRC < <(find ios/App/Sources/Levels -name '*.swift' | sort)
timeout -k 10 300 swiftc -O -swift-version 5 -target arm64-apple-macos15 -sdk "$SDK" -o .cache/bin/levels-check \
  "${SRC[@]}" ios/App/Sources/Engine/Bitmap.swift ios/App/Sources/UI/Store.swift tools/levels/main.swift
echo "built in $((SECONDS - start)) s"
timeout -k 10 600 .cache/bin/levels-check "$PWD" "$@"
if [ "${1:-}" = film ]; then
  timeout -k 10 600 ffmpeg -loglevel error -y -framerate 30 -i .cache/levels/frames/f%05d.png \
    -c:v libx264 -pix_fmt yuv420p -crf 20 .cache/levels/demo.mp4
  echo "film: .cache/levels/demo.mp4"
fi
