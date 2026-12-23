#!/bin/bash
set -euo pipefail
brew install xcodegen
# Lamsa only (fast iteration) — app + widgets
python3 -c "import base64,pathlib; pathlib.Path('lamsa-ios/Lamsa/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png').write_bytes(base64.b64decode(pathlib.Path('lamsa-ios/ci/AppIcon-1024.png.b64').read_text()))"
set +e
(cd lamsa-ios && xcodegen generate && xcodebuild -project Lamsa.xcodeproj -scheme Lamsa -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/Lamsa.xcarchive archive \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO) > lamsa-build.log 2>&1
STATUS=$?
set -e
tail -n 60 lamsa-build.log
if [ "$STATUS" -ne 0 ]; then
  gh release create "log-$(date +%Y%m%d%H%M%S)" lamsa-build.log --title "Lamsa build log" --notes "Build log" || true
  exit "$STATUS"
fi
mkdir -p Payload
cp -R lamsa-ios/build/Lamsa.xcarchive/Products/Applications/Lamsa.app Payload/
zip -r Lamsa-unsigned.ipa Payload
rm -rf Payload
ls -lh Lamsa-unsigned.ipa
gh release create "ipa-$(date +%Y%m%d%H%M%S)" Lamsa-unsigned.ipa \
  --title "Lamsa IPA" --notes "Unsigned IPA. Sign with AltStore, SideStore, or Xcode before installing."

# retry
# retry 2
# retry 3
# retry 4
# retry 5
# retry lamsa 1.2 calligraphy
# retry lamsa 1.3 wallpapers bar

# retry lamsa 2.0 glassify studied

# retry lamsa 2.1 real liquid glass bar
# retry lamsa 2.2 native tabview liquid glass

# retry lamsa 2.2 queue cancel
# retry lamsa 2.2 queue cancel 2

# retry lamsa 2.2 build again 1798033705

# retry lamsa 2.2 build again2 1798034524

# retry lamsa 2.2 build again3 1798035509

# retry lamsa 2.2 build evening 1798047501
