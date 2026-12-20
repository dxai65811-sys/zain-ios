#!/bin/bash
set -euo pipefail

brew install xcodegen

# ---------- Zain | زيـن ----------
python3 -c "import base64,pathlib; pathlib.Path('Zain/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png').write_bytes(base64.b64decode(pathlib.Path('ci/AppIcon-1024.png.b64').read_text()))"
xcodegen generate
xcodebuild -project Zain.xcodeproj -scheme Zain -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/Zain.xcarchive archive \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO
mkdir -p Payload
cp -R build/Zain.xcarchive/Products/Applications/Zain.app Payload/
zip -r Zain-unsigned.ipa Payload
rm -rf Payload
ls -lh Zain-unsigned.ipa

# ---------- Hasm | حسم ----------
python3 -c "import base64,pathlib; pathlib.Path('hasm-ios/Hasm/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png').write_bytes(base64.b64decode(pathlib.Path('hasm-ios/ci/AppIcon-1024.png.b64').read_text()))"
(cd hasm-ios && xcodegen generate && xcodebuild -project Hasm.xcodeproj -scheme Hasm -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/Hasm.xcarchive archive \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO)
mkdir -p Payload
cp -R hasm-ios/build/Hasm.xcarchive/Products/Applications/Hasm.app Payload/
zip -r Hasm-unsigned.ipa Payload
rm -rf Payload
ls -lh Hasm-unsigned.ipa

# Publish both as a GitHub Release so they can be downloaded
gh release create "ipa-$(date +%Y%m%d%H%M%S)" Zain-unsigned.ipa Hasm-unsigned.ipa \
  --title "Zain + Hasm IPA" \
  --notes "Unsigned IPAs for Zain and Hasm. Sign with AltStore, SideStore, or Xcode before installing."
