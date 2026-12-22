#!/bin/bash
set -euo pipefail
brew install xcodegen
# Zain only (fast iteration) — app + widgets
python3 -c "import base64,pathlib; pathlib.Path('Zain/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png').write_bytes(base64.b64decode(pathlib.Path('ci/AppIcon-1024.png.b64').read_text()))"
set +e
(xcodegen generate && xcodebuild -project Zain.xcodeproj -scheme Zain -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/Zain.xcarchive archive \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO) > zain-build.log 2>&1
STATUS=$?
set -e
tail -n 60 zain-build.log
if [ "$STATUS" -ne 0 ]; then
  gh release create "log-$(date +%Y%m%d%H%M%S)" zain-build.log --title "Zain build log" --notes "Build log" || true
  exit "$STATUS"
fi
mkdir -p Payload
cp -R build/Zain.xcarchive/Products/Applications/Zain.app Payload/
zip -r Zain-unsigned.ipa Payload
rm -rf Payload
ls -lh Zain-unsigned.ipa
gh release create "ipa-$(date +%Y%m%d%H%M%S)" Zain-unsigned.ipa \
  --title "Zain IPA" --notes "Unsigned IPA. Sign with AltStore, SideStore, or Xcode before installing."
