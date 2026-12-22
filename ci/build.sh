#!/bin/bash
set -euo pipefail
brew install xcodegen
# Harf only (fast iteration)
python3 -c "import base64,pathlib; pathlib.Path('harf-ios/Harf/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png').write_bytes(base64.b64decode(pathlib.Path('harf-ios/ci/AppIcon-1024.png.b64').read_text()))"
set +e
(cd harf-ios && xcodegen generate && xcodebuild -project Harf.xcodeproj -scheme Harf -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/Harf.xcarchive archive \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO) > harf-build.log 2>&1
STATUS=$?
set -e
tail -n 60 harf-build.log
if [ "$STATUS" -ne 0 ]; then
  gh release create "log-$(date +%Y%m%d%H%M%S)" harf-build.log --title "Harf build log" --notes "Build log" || true
  exit "$STATUS"
fi
mkdir -p Payload
cp -R harf-ios/build/Harf.xcarchive/Products/Applications/Harf.app Payload/
zip -r Harf-unsigned.ipa Payload
rm -rf Payload
ls -lh Harf-unsigned.ipa
gh release create "ipa-$(date +%Y%m%d%H%M%S)" Harf-unsigned.ipa \
  --title "Harf IPA" --notes "Unsigned IPA. Sign with AltStore, SideStore, or Xcode before installing."
