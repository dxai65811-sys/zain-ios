#!/bin/bash
set -euo pipefail
brew install xcodegen
python3 -c "import base64,pathlib; pathlib.Path('sahb-ios/Sahb/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png').write_bytes(base64.b64decode(pathlib.Path('sahb-ios/ci/AppIcon-1024.png.b64').read_text()))"
set +e
(cd sahb-ios && xcodegen generate && xcodebuild -project Sahb.xcodeproj -scheme Sahb -configuration Release -destination 'generic/platform=iOS' -archivePath build/Sahb.xcarchive archive CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO) > sahb-build.log 2>&1
STATUS=$?
set -e
tail -n 60 sahb-build.log
if [ "$STATUS" -ne 0 ]; then
  gh release create "log-$(date +%Y%m%d%H%M%S)" sahb-build.log --title "Sahb build log" --notes "Build log" || true
  exit "$STATUS"
fi
mkdir -p Payload
cp -R sahb-ios/build/Sahb.xcarchive/Products/Applications/Sahb.app Payload/
zip -r Sahb-unsigned.ipa Payload
rm -rf Payload
ls -lh Sahb-unsigned.ipa
gh release create "ipa-$(date +%Y%m%d%H%M%S)" Sahb-unsigned.ipa --title "Sahb IPA" --notes "Unsigned IPA. Sign with AltStore, SideStore, or Xcode before installing."

# retry sahb queue

# retry sahb queue 2

# retry sahb 1.1 build

# retry sahb urgent 1798058985
