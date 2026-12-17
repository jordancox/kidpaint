#!/opt/homebrew/bin/bash
# Builds the Swift Kid Pix for the Mac (no Xcode needed) and runs tools/check/, which draws with the ported tools
# through ev_canvas, as a finger would, and checks the results. Pictures land in .cache/check/ to be looked at.
# iPad-only code sits behind #if os(iOS) and isn't built here.
#   tools/check.sh                  build everything and run every check
#   (Without KP_ONLY it also runs the level maker's checks, tools/levels.sh.)
#   tools/check.sh typecheck        only type-check every Swift file (fast); without KP_ONLY, also the iPad screens,
#                                   through the Mac's copy of UIKit (Mac Catalyst), so they're checked without Xcode
#   KP_ONLY=Brushes tools/check.sh  the core plus one folder of Groups/ and its check (tools/check/BrushesCheck.swift),
#                                   so one group's work can be checked while another group's is half done
set -euo pipefail
cd "$(dirname "$0")/.."
SDK=$(ls -d /Library/Developer/CommandLineTools/SDKs/MacOSX26*.sdk | head -1)
K=ios/App/Sources/KidPix
mapfile -t SRC < <(find $K ios/App/Sources/Engine -name '*.swift' -not -path "$K/Groups/*" | sort)
CHECKS=(tools/check/main.swift)
DEFS=()
if [ -n "${KP_ONLY:-}" ]; then GROUPS_ON=("$KP_ONLY"); else
  mapfile -t GROUPS_ON < <(ls $K/Groups 2>/dev/null || true); fi
for g in ${GROUPS_ON[@]+"${GROUPS_ON[@]}"}; do
  [ -d "$K/Groups/$g" ] || { echo "no folder $K/Groups/$g"; exit 1; }
  mapfile -t -O "${#SRC[@]}" SRC < <(find "$K/Groups/$g" -name '*.swift' | sort)
  if [ -f "tools/check/${g}Check.swift" ]; then
    CHECKS+=("tools/check/${g}Check.swift")
    DEFS+=(-D "CHECK_$(echo "$g" | tr '[:lower:]' '[:upper:]')")
  fi
done
FLAGS=(-swift-version 5 -target arm64-apple-macos15 -sdk "$SDK")
start=$SECONDS
if [ "${1:-}" = typecheck ]; then
  timeout -k 10 300 swiftc -typecheck "${FLAGS[@]}" ${DEFS[@]+"${DEFS[@]}"} "${SRC[@]}" "${CHECKS[@]}"
  if [ -z "${KP_ONLY:-}" ]; then
    mapfile -t APP < <(find ios/App/Sources -name '*.swift' | sort)
    timeout -k 10 300 swiftc -typecheck -swift-version 5 -target arm64-apple-ios17.0-macabi -sdk "$SDK" \
      -F "$SDK/System/iOSSupport/System/Library/Frameworks" "${APP[@]}"
  fi
  echo "typecheck ok ($((SECONDS - start)) s)"
  exit 0
fi
TAG=${KP_ONLY:-all}
mkdir -p .cache/bin
timeout -k 10 600 swiftc -O "${FLAGS[@]}" ${DEFS[@]+"${DEFS[@]}"} -o ".cache/bin/kpcheck-$TAG" "${SRC[@]}" "${CHECKS[@]}"
echo "built in $((SECONDS - start)) s"
timeout -k 10 300 ".cache/bin/kpcheck-$TAG" "$PWD" "$TAG"
# With everything built, the level maker's checks too (tools/levels.sh).
if [ -z "${KP_ONLY:-}" ]; then tools/levels.sh; fi
