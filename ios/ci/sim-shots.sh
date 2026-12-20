#!/bin/bash
# On the cloud Mac: runs the simulator build on an iPad Pro 11-inch (the family's iPad) and takes screenshots of the
# picker, of Kid Pix after its own demo drawing (-demo YES) with each tool's row of choices showing (-tool), and of
# the level maker's demo course.
# Pattern from canta/ios/ci/sim-shots.sh: each launch says how long it took, and SLOW when that's well over its wait.
# The simulator's screen stays upright and iPadOS 26 shows the landscape app as a band across it: tools/shots.sh on the
# mini cuts the black off.
set -euo pipefail
cd "$(dirname "$0")/../.."
APP=ios/build/dd/Build/Products/Debug-iphonesimulator/Scarabocchio.app
ID=org.jordancox.kidpaint
OUT=$PWD/ios/build/shots; mkdir -p "$OUT"
pick() { # the first iPad Pro 11-inch, else any iPad
  xcrun simctl list -j devices available | python3 -c '
import json, sys
d = json.load(sys.stdin)["devices"]
sims = [x for k, v in d.items() if "iOS" in k for x in v if x["name"].startswith("iPad")]
pro = sorted([x for x in sims if "Pro 11" in x["name"] or "Pro (11" in x["name"]], key=lambda x: x["name"])
print((pro or sims)[0]["udid"] if sims else "")'
}
limit() { # seconds, command…: stops the command if it runs longer than that, and says so (no `timeout` on the Mac)
  local secs=$1; shift
  "$@" & local pid=$! n=0
  while kill -0 "$pid" 2>/dev/null; do
    if [ "$n" -ge $((secs * 10)) ]; then kill -9 "$pid" 2>/dev/null; echo "  STOPPED after ${secs}s: $*"; return 1; fi
    sleep 0.1; n=$((n + 1))
  done
  wait "$pid"
}
WARM=
run() { # udid, name, seconds to wait, launch arguments…
  local udid=$1 name=$2 wait=$3; shift 3
  local start=$SECONDS slack=30 most=60
  [ -n "$WARM" ] || { slack=150; most=180; } # the first launch on a just-booted simulator can take a minute and a half
  WARM=1
  # The simulator now and then stalls opening the app (17 Dec 2026: one launch never came back and the step ran out
  # of time): each launch and screenshot has its own limit, and a stalled one is skipped, not waited on.
  if limit "$most" xcrun simctl launch --terminate-running-process --stdout="$OUT/$name.log" --stderr="$OUT/$name.log" \
       "$udid" "$ID" "$@" >/dev/null; then
    sleep "$wait"
    limit 30 xcrun simctl io "$udid" screenshot "$OUT/$name.png" >/dev/null 2>&1 || true
  else
    limit 20 xcrun simctl terminate "$udid" "$ID" >/dev/null 2>&1 || true
  fi
  local took=$((SECONDS - start))
  echo "  $name: ${took}s$([ $took -gt $((wait + slack)) ] && echo " SLOW (waits ${wait}s)")"
}

IPAD=$(pick); [ -n "$IPAD" ] || { echo "no iPad simulator"; exit 1; }
xcrun simctl list devices | grep "$IPAD"
xcrun simctl boot "$IPAD" 2>/dev/null || true
xcrun simctl bootstatus "$IPAD" -b >/dev/null
xcrun simctl install "$IPAD" "$APP"
run "$IPAD" ipad-side-picker 5
run "$IPAD" ipad-side-levels 6 -screen levels -demo YES # the level maker, its demo course with men on it
run "$IPAD" ipad-side-beasts 4 -screen levels -demo YES -beasts YES # the dragon, volcano, dinosaurs and hero
run "$IPAD" ipad-side-erase 4 -screen levels -demo YES -ask YES # its "erase the whole page?" box
run "$IPAD" ipad-side-splash 5 -screen kidpix # before any Kid Pix picture is kept: Kid Pix's splash
for tool in pencil brush jumble eraser stamp alphabet truck; do
  run "$IPAD" "ipad-side-$tool" 6 -screen kidpix -demo YES -tool "$tool"
done
xcrun simctl terminate "$IPAD" "$ID" || true
xcrun simctl shutdown "$IPAD" || true
