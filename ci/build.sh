#!/bin/bash
set -euo pipefail
brew install xcodegen
# Noor only (fast iteration)
python3 -c "import base64,pathlib; pathlib.Path('noor-ios/Noor/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png').write_bytes(base64.b64decode(pathlib.Path('noor-ios/ci/AppIcon-1024.png.b64').read_text())); pathlib.Path('noor-ios/Noor/quran.json').write_bytes(base64.b64decode(pathlib.Path('noor-ios/ci/quran.json.b64').read_text()))"
set +e
(cd noor-ios && xcodegen generate && xcodebuild -project Noor.xcodeproj -scheme Noor -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/Noor.xcarchive archive \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO) > noor-build.log 2>&1
STATUS=$?
set -e
tail -n 60 noor-build.log
if [ "$STATUS" -ne 0 ]; then
  gh release create "log-$(date +%Y%m%d%H%M%S)" noor-build.log --title "Noor build log" --notes "Build log" || true
  exit "$STATUS"
fi
mkdir -p Payload
cp -R noor-ios/build/Noor.xcarchive/Products/Applications/Noor.app Payload/
zip -r Noor-unsigned.ipa Payload
rm -rf Payload
ls -lh Noor-unsigned.ipa
gh release create "ipa-$(date +%Y%m%d%H%M%S)" Noor-unsigned.ipa \
  --title "Noor IPA" --notes "Unsigned IPA. Sign with AltStore, SideStore, or Xcode before installing."
