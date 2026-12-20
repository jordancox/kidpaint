#!/opt/homebrew/bin/bash
# The iPad app, built on the mini with Xcode (from the App Store) instead of on GitHub's cloud Mac: minutes, no queue.
#   tools/ipad.sh shots   build for a simulated iPad and take the same screenshots as the cloud run, cut down to the
#                         app, in .cache/shots/local/
#   tools/ipad.sh install build the copy for the registered iPad and iPhones, put it on every one paired with the mini
#                         that it can reach (by cable, or on the same network), and open it there. Waits 10 minutes
#                         for one that's asleep; WAIT=7200 in front waits two hours
#   tools/ipad.sh copy    only build it, as .cache/adhoc/local/Scarabocchio.ipa (for a link: the skill's adhoc-install.py)
# A device meets the mini once: plugged in by cable, Trust tapped on it. The first copy signed this way then needs
# the developer trusted on the device too (Settings, General, VPN & Device Management), once; until then it installs
# but won't open, and the install step says so.
# The copy is signed with the one development certificate (~/.config/apple/cloud-dev.*, valid to Oct 2027) by
# rcodesign, straight from the certificate file: never through a keychain, which on the mini can raise a box nobody
# sees and wait for ever. The profile listing the devices comes from Apple's API (the skill's asc.py) and is made
# again when a device is added. The cloud run (.github/workflows/ios.yml) still builds and takes screenshots on push.
set -euo pipefail
cd "$(dirname "$0")/.."
MODE=${1:?usage: tools/ipad.sh shots|install|copy}
export DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}
[ -d "$DEVELOPER_DIR" ] || { echo "no Xcode at $DEVELOPER_DIR (it comes from the App Store)"; exit 1; }
APPLE=~/.config/apple
SKILL=~/.claude/skills/ios-testflight/scripts
BUNDLE=org.jordancox.kidpaint
step() { echo "$(date +%H:%M:%S) $*"; }
took() { echo "  ($((SECONDS - $1)) s)"; }

t=$SECONDS; step "Xcode project"
(cd ios && timeout -k 10 120 xcodegen generate --quiet)
took $t
mkdir -p ios/build

case $MODE in
shots)
  t=$SECONDS; step "build for the simulator"
  # The same build as the cloud's (ios.yml), so the screenshots script finds the app where it expects it.
  timeout -k 30 900 xcodebuild -project ios/Scarabocchio.xcodeproj -scheme Scarabocchio -configuration Debug \
    -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' -derivedDataPath ios/build/dd \
    ARCHS=arm64 ONLY_ACTIVE_ARCH=YES ENABLE_DEBUG_DYLIB=NO CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= \
    build > ios/build/xcodebuild.log 2>&1 || { grep -E "error:" ios/build/xcodebuild.log | head -40; exit 1; }
  took $t
  t=$SECONDS; step "screenshots"
  rm -rf ios/build/shots
  timeout -k 30 900 ios/ci/sim-shots.sh
  took $t
  D=.cache/shots/local; rm -rf "$D" && mkdir -p "$D" && cp ios/build/shots/*.png "$D"/
  python3 - "$D"/ipad-side-*.png <<'PY'
import sys
from PIL import Image
for f in sys.argv[1:]:  # the simulator stays upright and shows the landscape app as a band: keep the band
    im = Image.open(f).convert("RGB")
    if im.height > im.width:
        box = im.point(lambda v: 255 if v > 20 else 0).getbbox()
        if box: im.crop((0, box[1], im.width, box[3])).save(f)
PY
  ls "$D"/*.png
  ;;

copy|install)
  OUT=.cache/adhoc/local; rm -rf "$OUT" && mkdir -p "$OUT"
  # Build numbers from the date: always above the cloud's run numbers, and later builds are higher.
  BUILD=$(date +%y%m%d.%H%M)
  t=$SECONDS; step "build for the iPad, unsigned (build $BUILD)"
  timeout -k 30 1200 xcodebuild -project ios/Scarabocchio.xcodeproj -scheme Scarabocchio -configuration Release \
    -destination 'generic/platform=iOS' -derivedDataPath ios/build/dd-device \
    CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CURRENT_PROJECT_VERSION="$BUILD" \
    build > ios/build/device.log 2>&1 || { grep -E "error:" ios/build/device.log | head -40; exit 1; }
  took $t

  t=$SECONDS; step "profile for the registered devices"
  TEAM=$(timeout -k 10 120 python3 tools/ipad_profile.py "$OUT/embedded.mobileprovision")
  took $t

  t=$SECONDS; step "sign, from the certificate file"
  APP=ios/build/dd-device/Build/Products/Release-iphoneos/Scarabocchio.app
  rm -rf "$OUT/Payload" && mkdir -p "$OUT/Payload" && cp -R "$APP" "$OUT/Payload/"
  A=$OUT/Payload/Scarabocchio.app
  cp "$OUT/embedded.mobileprovision" "$A/embedded.mobileprovision"
  cat > "$OUT/entitlements.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>application-identifier</key><string>$TEAM.$BUNDLE</string>
  <key>com.apple.developer.team-identifier</key><string>$TEAM</string>
  <key>get-task-allow</key><true/>
</dict></plist>
PLIST
  timeout -k 10 300 rcodesign sign --p12-file "$APPLE/cloud-dev.p12" --p12-password-file "$APPLE/cloud-dev.p12pass" \
    --entitlements-xml-file "$OUT/entitlements.plist" "$A" > "$OUT/sign.log" 2>&1 || { tail -20 "$OUT/sign.log"; exit 1; }
  # Apple's own check of the signature (reads only; no keychain).
  codesign --verify --deep --strict "$A" || { echo "Apple's codesign doesn't accept the signature"; exit 1; }
  took $t

  # A copy signed for no device installs nowhere; one without Kid Pix's pictures and sounds draws nothing.
  for f in KidPix/img/kp-m_27.png KidPix/img/kidpix-spritesheet-1.png KidPix/sndmp3/oops0.wav.mp3 KidPix/static/splash.png; do
    [ -s "$A/$f" ] || { echo "the app has no $f"; exit 1; }
  done
  openssl smime -inform der -verify -noverify -in "$A/embedded.mobileprovision" 2>/dev/null > "$OUT/profile.plist"
  N=$(plutil -extract ProvisionedDevices raw -o - "$OUT/profile.plist" 2>/dev/null || echo 0)
  ENDS=$(plutil -extract ExpirationDate raw -o - "$OUT/profile.plist")
  [ "${N:-0}" -gt 0 ] || { echo "the copy is signed for no device"; exit 1; }
  (cd "$OUT" && rm -f Scarabocchio.ipa && zip -qry Scarabocchio.ipa Payload)
  echo "copy, build $BUILD: $OUT/Scarabocchio.ipa, $(du -h "$OUT/Scarabocchio.ipa" | cut -f1), for $N devices, works until $ENDS"
  [ "$MODE" = install ] || { echo "for a link: python3 $SKILL/adhoc-install.py $OUT/Scarabocchio.ipa"; exit 0; }

  t=$SECONDS; step "onto the paired devices"
  WAIT=${WAIT:-600} said=
  # An iPad that's been asleep a while drops off the network, and is "unavailable" until someone wakes it (20 Dec 2026).
  while :; do
    timeout -k 10 60 xcrun devicectl list devices --json-output "$OUT/devices.json" >/dev/null 2>&1 || true
    mapfile -t DEVS < <(python3 - "$OUT/devices.json" <<'PY'
import json, sys
for x in json.load(open(sys.argv[1]))["result"]["devices"]:
    c = x["connectionProperties"]
    if c.get("pairingState") == "paired" and c.get("tunnelState") in ("connected", "disconnected"):
        print(x["identifier"] + "\t" + x["deviceProperties"].get("name", "?") + "\t" + c.get("tunnelState", ""))
PY
)
    [ ${#DEVS[@]} -eq 0 ] || break
    grep -q '"pairingState" *: *"paired"' "$OUT/devices.json" || { echo "no paired iPad or iPhone: plug one in once and tap Trust on it"; exit 1; }
    [ $((SECONDS - t)) -lt "$WAIT" ] || { echo "no paired iPad or iPhone in reach after $((WAIT / 60)) minutes: wake it, on the home network"; exit 1; }
    [ -n "$said" ] || echo "  none in reach: wake the iPad and unlock it (trying for $((WAIT / 60)) minutes)"; said=1
    sleep 15
  done
  ok=0
  for line in "${DEVS[@]}"; do
    IFS=$'\t' read -r id name _ <<< "$line"
    # An iPad that's asleep turns the copy away ("developer disk image could not be mounted") until someone wakes it:
    # keep trying (20 Dec 2026).
    until timeout -k 10 300 xcrun devicectl device install app --device "$id" "$A" > "$OUT/install.log" 2>&1; do
      grep -q "disk image could not be mounted" "$OUT/install.log" && [ $((SECONDS - t)) -lt "$WAIT" ] || break
      [ -n "$said" ] || echo "  $name: asleep or locked; wake it and unlock it (trying for $((WAIT / 60)) minutes)"; said=1
      sleep 20
    done
    if ! grep -q "App installed" "$OUT/install.log"; then
      echo "  $name: not installed ($(grep -m1 -iE "error|reason" "$OUT/install.log" | sed 's/^ *//'))"; continue
    fi
    # Just woken, it can say the developer isn't trusted until it has checked again by itself, a few minutes later;
    # dozing off again, it drops the connection.
    for try in 1 2 3 4 5 6; do
      timeout -k 10 120 xcrun devicectl device process launch --device "$id" "$BUNDLE" > "$OUT/launch.log" 2>&1 && break
      grep -qE "explicitly trusted|connection to this device could not be" "$OUT/launch.log" && [ "$try" -lt 6 ] || break
      sleep 45
    done
    if grep -q "Launched application" "$OUT/launch.log"; then
      echo "  $name: installed, and it opens"; ok=$((ok + 1))
    elif grep -q "explicitly trusted" "$OUT/launch.log"; then
      echo "  $name: installed, but won't open until the developer is trusted on it, once: Settings, General,"
      echo "    VPN & Device Management, the Apple Development line, Trust. Then it opens from the Home Screen."
    elif grep -qiE "locked" "$OUT/launch.log"; then
      echo "  $name: installed; it's locked, so it couldn't be opened to check"; ok=$((ok + 1))
    else
      echo "  $name: installed, but it didn't open: $(grep -m1 -iE "error|reason" "$OUT/launch.log" | sed 's/^ *//')"
    fi
  done
  took $t
  [ "$ok" -gt 0 ] || exit 1
  ;;
*) echo "usage: tools/ipad.sh shots|install|copy"; exit 1 ;;
esac
