#!/bin/bash
set -euo pipefail
brew install xcodegen
# Quwet El Hob only (fast iteration)
python3 -c "import base64,pathlib; pathlib.Path('quwet-ios/Quwet/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png').write_bytes(base64.b64decode(pathlib.Path('quwet-ios/ci/AppIcon-1024.png.b64').read_text()))"
set +e
(cd quwet-ios && xcodegen generate && xcodebuild -project Quwet.xcodeproj -scheme Quwet -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/Quwet.xcarchive archive \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO) > quwet-build.log 2>&1
STATUS=$?
set -e
tail -n 60 quwet-build.log
if [ "$STATUS" -ne 0 ]; then
  gh release create "log-$(date +%Y%m%d%H%M%S)" quwet-build.log --title "Quwet build log" --notes "Build log" || true
  exit "$STATUS"
fi
mkdir -p Payload
cp -R quwet-ios/build/Quwet.xcarchive/Products/Applications/Quwet.app Payload/
zip -r QuwetElHob-unsigned.ipa Payload
rm -rf Payload
ls -lh QuwetElHob-unsigned.ipa
gh release create "ipa-$(date +%Y%m%d%H%M%S)" QuwetElHob-unsigned.ipa \
  --title "Quwet El Hob IPA" --notes "Unsigned IPA. Sign with AltStore, SideStore, or Xcode before installing."
