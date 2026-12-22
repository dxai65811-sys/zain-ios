#!/bin/bash
set -euo pipefail
brew install xcodegen
# Shasha only (fast iteration)
python3 -c "import base64,pathlib; pathlib.Path('shasha-ios/Shasha/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png').write_bytes(base64.b64decode(pathlib.Path('shasha-ios/ci/AppIcon-1024.png.b64').read_text()))"
set +e
(cd shasha-ios && xcodegen generate && xcodebuild -project Shasha.xcodeproj -scheme Shasha -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/Shasha.xcarchive archive \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO) > shasha-build.log 2>&1
STATUS=$?
set -e
tail -n 60 shasha-build.log
if [ "$STATUS" -ne 0 ]; then
  gh release create "log-$(date +%Y%m%d%H%M%S)" shasha-build.log --title "Shasha build log" --notes "Build log" || true
  exit "$STATUS"
fi
mkdir -p Payload
cp -R shasha-ios/build/Shasha.xcarchive/Products/Applications/Shasha.app Payload/
zip -r Shasha-unsigned.ipa Payload
rm -rf Payload
ls -lh Shasha-unsigned.ipa
gh release create "ipa-$(date +%Y%m%d%H%M%S)" Shasha-unsigned.ipa \
  --title "Shasha IPA" --notes "Unsigned IPA. Sign with AltStore, SideStore, or Xcode before installing."
