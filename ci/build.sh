#!/bin/bash
set -euo pipefail

# Restore the app icon (pushed as base64 text)
python3 -c "import base64,pathlib; pathlib.Path('Zain/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png').write_bytes(base64.b64decode(pathlib.Path('ci/AppIcon-1024.png.b64').read_text()))"

# Generate the Xcode project and archive unsigned
brew install xcodegen
xcodegen generate
xcodebuild -project Zain.xcodeproj -scheme Zain -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/Zain.xcarchive archive \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO

# Package as IPA
mkdir -p Payload
cp -R build/Zain.xcarchive/Products/Applications/Zain.app Payload/
zip -r Zain-unsigned.ipa Payload
ls -lh Zain-unsigned.ipa

# Publish as a GitHub Release so it can be downloaded
gh release create "ipa-$(date +%Y%m%d%H%M%S)" Zain-unsigned.ipa \
  --title "Zain IPA" \
  --notes "Unsigned IPA for Zain. Sign with AltStore, SideStore, or Xcode before installing."
