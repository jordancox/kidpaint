#!/bin/bash
# On the cloud Mac: builds the app and exports an ad hoc copy, signed for the iPad and iPhone registered on Jordan's
# Apple account (asc.py GET /v1/devices), installed from a link (the ios-testflight skill's adhoc-install.py) and good
# for about a year. Automatic signing: Xcode makes the profile itself, with the one development certificate the
# workflow puts in a keychain for the build, and Apple's cloud-kept distribution certificate for the copy. As
# flashcards/ios/ci/testflight.sh (ADHOC=1); copied from canta/ios/ci/adhoc.sh. The build number is the run's.
# Needs KEY_ID, ISSUER and TEAM, and the key at ~/.appstoreconnect/private_keys/AuthKey_$KEY_ID.p8.
set -euo pipefail
cd "$(dirname "$0")/../.."
KEY=~/.appstoreconnect/private_keys/AuthKey_$KEY_ID.p8
AUTH=(-allowProvisioningUpdates -authenticationKeyPath "$KEY" -authenticationKeyID "$KEY_ID" -authenticationKeyIssuerID "$ISSUER")
BUILD=${GITHUB_RUN_NUMBER:-1}
mkdir -p ios/build
xcodebuild archive -project ios/Scarabocchio.xcodeproj -scheme Scarabocchio -configuration Release \
  -destination 'generic/platform=iOS' -archivePath ios/build/Scarabocchio.xcarchive \
  DEVELOPMENT_TEAM="$TEAM" CODE_SIGN_STYLE=Automatic CURRENT_PROJECT_VERSION="$BUILD" "${AUTH[@]}" \
  > ios/build/archive.log 2>&1 || { grep -E "error|Error" ios/build/archive.log | head -40; exit 1; }
echo "archived, build $BUILD"
cat > ios/build/adhoc.plist <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>method</key><string>release-testing</string>
  <key>destination</key><string>export</string>
  <key>teamID</key><string>$TEAM</string>
  <key>signingStyle</key><string>automatic</string>
  <key>manageAppVersionAndBuildNumber</key><false/>
  <key>thinning</key><string>&lt;none&gt;</string>
</dict></plist>
PLIST
xcodebuild -exportArchive -archivePath ios/build/Scarabocchio.xcarchive -exportOptionsPlist ios/build/adhoc.plist \
  -exportPath ios/build/adhoc "${AUTH[@]}" > ios/build/adhoc.log 2>&1 || { grep -iE "error|fail" ios/build/adhoc.log | head -40; exit 1; }
IPA=ios/build/adhoc/Scarabocchio.ipa
[ -f "$IPA" ] || { ls -la ios/build/adhoc; echo "no ad hoc app came out of the export"; exit 1; }
# A copy signed for no device installs nowhere; one without Kid Pix's pictures and sounds draws nothing.
rm -rf ios/build/check && mkdir -p ios/build/check
unzip -q -o "$IPA" -d ios/build/check
A=ios/build/check/Payload/Scarabocchio.app
for f in KidPix/img/kp-m_27.png KidPix/img/kidpix-spritesheet-1.png KidPix/sndmp3/oops0.wav.mp3 KidPix/static/splash.png; do
  [ -s "$A/$f" ] || { echo "the app has no $f"; exit 1; }
done
security cms -D -i "$A/embedded.mobileprovision" > ios/build/check/profile.plist
N=$(/usr/libexec/PlistBuddy -c 'Print :ProvisionedDevices' ios/build/check/profile.plist 2>/dev/null | grep -cE '^ +[0-9A-Fa-f-]{20,}$' || true)
ENDS=$(/usr/libexec/PlistBuddy -c 'Print :ExpirationDate' ios/build/check/profile.plist)
[ "${N:-0}" -gt 0 ] || { echo "the ad hoc copy is signed for no device"; exit 1; }
echo "ad hoc copy, build $BUILD: $(du -h "$IPA" | cut -f1), signed for $N devices, works until $ENDS"
