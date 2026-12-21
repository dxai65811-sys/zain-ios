#!/bin/bash
set -euo pipefail

brew install xcodegen

# ---------- Zain | زيـن ----------
python3 -c "import base64,pathlib; pathlib.Path('Zain/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png').write_bytes(base64.b64decode(pathlib.Path('ci/AppIcon-1024.png.b64').read_text()))"
xcodegen generate
if ! xcodebuild -project Zain.xcodeproj -scheme Zain -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/Zain.xcarchive archive \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO > zain-build.log 2>&1; then
  tail -100 zain-build.log
  gh release create "log-$(date +%Y%m%d%H%M%S)" zain-build.log --title "Zain build log" --notes "Build log for debugging" || true
  exit 1
fi
mkdir -p Payload
cp -R build/Zain.xcarchive/Products/Applications/Zain.app Payload/
zip -r Zain-unsigned.ipa Payload
rm -rf Payload
ls -lh Zain-unsigned.ipa

# ---------- Hasm | حسم ----------
python3 -c "import base64,pathlib; pathlib.Path('hasm-ios/Hasm/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png').write_bytes(base64.b64decode(pathlib.Path('hasm-ios/ci/AppIcon-1024.png.b64').read_text()))"
set +e
(cd hasm-ios && xcodegen generate && xcodebuild -project Hasm.xcodeproj -scheme Hasm -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/Hasm.xcarchive archive \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO) > hasm-build.log 2>&1
HASM_STATUS=$?
set -e
tail -n 60 hasm-build.log
if [ "$HASM_STATUS" -ne 0 ]; then
  gh release create "log-$(date +%Y%m%d%H%M%S)" hasm-build.log --title "Hasm build log" --notes "Build log for debugging" || true
  exit "$HASM_STATUS"
fi
mkdir -p Payload
cp -R hasm-ios/build/Hasm.xcarchive/Products/Applications/Hasm.app Payload/
zip -r Hasm-unsigned.ipa Payload
rm -rf Payload
ls -lh Hasm-unsigned.ipa

# ---------- Laabti | لعبتي ----------
python3 -c "import base64,pathlib; pathlib.Path('laabti-ios/Laabti/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png').write_bytes(base64.b64decode(pathlib.Path('laabti-ios/ci/AppIcon-1024.png.b64').read_text()))"
set +e
(cd laabti-ios && xcodegen generate && xcodebuild -project Laabti.xcodeproj -scheme Laabti -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/Laabti.xcarchive archive \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO) > laabti-build.log 2>&1
LAABTI_STATUS=$?
set -e
tail -n 60 laabti-build.log
if [ "$LAABTI_STATUS" -ne 0 ]; then
  gh release create "log-$(date +%Y%m%d%H%M%S)" laabti-build.log --title "Laabti build log" --notes "Build log for debugging" || true
  exit "$LAABTI_STATUS"
fi
mkdir -p Payload
cp -R laabti-ios/build/Laabti.xcarchive/Products/Applications/Laabti.app Payload/
zip -r Laabti-unsigned.ipa Payload
rm -rf Payload
ls -lh Laabti-unsigned.ipa

# ---------- 9Rime ----------
python3 -c "import base64,pathlib; pathlib.Path('9rime-ios/NineRime/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png').write_bytes(base64.b64decode(pathlib.Path('9rime-ios/ci/AppIcon-1024.png.b64').read_text())); pathlib.Path('9rime-ios/NineRime/Assets.xcassets/AppIcon.appiconset/AppIcon-Dark.png').write_bytes(base64.b64decode(pathlib.Path('9rime-ios/ci/AppIcon-Dark.png.b64').read_text()))"
set +e
(cd 9rime-ios && xcodegen generate && xcodebuild -project NineRime.xcodeproj -scheme NineRime -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/NineRime.xcarchive archive \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO) > 9rime-build.log 2>&1
RIME_STATUS=$?
set -e
tail -n 60 9rime-build.log
if [ "$RIME_STATUS" -ne 0 ]; then
  gh release create "log-$(date +%Y%m%d%H%M%S)" 9rime-build.log --title "9Rime build log" --notes "Build log for debugging" || true
  exit "$RIME_STATUS"
fi
mkdir -p Payload
cp -R 9rime-ios/build/NineRime.xcarchive/Products/Applications/NineRime.app Payload/
zip -r 9Rime-unsigned.ipa Payload
rm -rf Payload
ls -lh 9Rime-unsigned.ipa

# ---------- Noor | نور ----------
python3 -c "import base64,pathlib; pathlib.Path('noor-ios/Noor/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png').write_bytes(base64.b64decode(pathlib.Path('noor-ios/ci/AppIcon-1024.png.b64').read_text())); pathlib.Path('noor-ios/Noor/quran.json').write_bytes(base64.b64decode(pathlib.Path('noor-ios/ci/quran.json.b64').read_text()))"
set +e
(cd noor-ios && xcodegen generate && xcodebuild -project Noor.xcodeproj -scheme Noor -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/Noor.xcarchive archive \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO) > noor-build.log 2>&1
NOOR_STATUS=$?
set -e
tail -n 60 noor-build.log
if [ "$NOOR_STATUS" -ne 0 ]; then
  gh release create "log-$(date +%Y%m%d%H%M%S)" noor-build.log --title "Noor build log" --notes "Build log for debugging" || true
  exit "$NOOR_STATUS"
fi
mkdir -p Payload
cp -R noor-ios/build/Noor.xcarchive/Products/Applications/Noor.app Payload/
zip -r Noor-unsigned.ipa Payload
rm -rf Payload
ls -lh Noor-unsigned.ipa

# ---------- Noor Android ----------
set +e
(cd noor-android && (command -v gradle || brew install gradle) && gradle :app:assembleDebug --no-daemon) > noor-android-build.log 2>&1
ANDROID_STATUS=$?
set -e
tail -n 60 noor-android-build.log
if [ "$ANDROID_STATUS" -ne 0 ]; then
  gh release create "log-$(date +%Y%m%d%H%M%S)" noor-android-build.log --title "Noor Android build log" --notes "Build log for debugging" || true
  exit "$ANDROID_STATUS"
fi
cp noor-android/app/build/outputs/apk/debug/app-debug.apk Noor.apk
ls -lh Noor.apk

# Publish all as a GitHub Release so they can be downloaded
gh release create "ipa-$(date +%Y%m%d%H%M%S)" Zain-unsigned.ipa Hasm-unsigned.ipa Laabti-unsigned.ipa 9Rime-unsigned.ipa Noor-unsigned.ipa Noor.apk \
  --title "Zain + Hasm + Laabti + 9Rime IPA" \
  --notes "Unsigned IPAs. Sign with AltStore, SideStore, or Xcode before installing."
