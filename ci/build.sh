#!/bin/bash
set -uo pipefail
if ! command -v xcodegen >/dev/null 2>&1; then
  curl -sL -o /tmp/xcodegen.zip https://github.com/yonaskolb/XcodeGen/releases/download/2.42.0/xcodegen.zip && unzip -q -o /tmp/xcodegen.zip -d /tmp/xcodegen-bin && export PATH="/tmp/xcodegen-bin/xcodegen/bin:$PATH" || brew install xcodegen || true
fi
xcodegen --version || true
python3 -c "import re,collections,sys; ks=re.findall(r'^\s*\"([A-Za-z0-9_]+)\":\[', open('sakina-ios/Sakina/L10n.swift').read(), re.M); d=[k for k,c in collections.Counter(ks).items() if c>1]; print('L10n duplicate keys:',d); sys.exit(1 if d else 0)" || { echo "DUPLICATE L10N KEYS - ABORT"; exit 1; }
python3 -c "import base64,pathlib; pathlib.Path('sakina-ios/Sakina/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png').write_bytes(base64.b64decode(pathlib.Path('sakina-ios/ci/AppIcon-1024.png.b64').read_text()))"
python3 -c "import base64,pathlib; pathlib.Path('sakina-ios/Sakina/Assets.xcassets/AppIcon.appiconset/AppIcon-dark-1024.png').write_bytes(base64.b64decode(pathlib.Path('sakina-ios/ci/AppIcon-dark-1024.png.b64').read_text()))"
python3 -c "import base64,pathlib; pathlib.Path('sakina-ios/Sakina/Assets.xcassets/SakinaIcon.imageset/icon-light.png').write_bytes(base64.b64decode(pathlib.Path('sakina-ios/ci/AppIcon-1024.png.b64').read_text()))"
python3 -c "import base64,pathlib; pathlib.Path('sakina-ios/Sakina/Assets.xcassets/SakinaIcon.imageset/icon-dark.png').write_bytes(base64.b64decode(pathlib.Path('sakina-ios/ci/AppIcon-dark-1024.png.b64').read_text()))"
python3 - <<'PY'
import base64, pathlib
for i in range(1, 13):
    data = base64.b64decode(pathlib.Path(f'sakina-ios/ci/AltIcon{i}.png.b64').read_text())
    d = pathlib.Path(f'sakina-ios/Sakina/Assets.xcassets/AltIcon{i}.appiconset')
    d.mkdir(parents=True, exist_ok=True)
    (d / f'AltIcon{i}-1024.png').write_bytes(data)
    # Loose preview copy (distinct name: no clash with actool's
    # AltIconN@2x/@3x output, no AltIcon1 vs AltIcon10 prefix mix-up)
    pathlib.Path(f'sakina-ios/Sakina4/AltIconPreview{i}.png').write_bytes(data)
PY
# Build 92: previews are UI thumbnails only — downscale so the 12 artworks
# are not stored twice at 1024px (was +2.54MB in the IPA).
for i in $(seq 1 12); do sips -z 256 256 "sakina-ios/Sakina4/AltIconPreview$i.png" >/dev/null 2>&1 || true; done
# Build 92: intro is drawn in code from the app icon; the empty
# IntroLight/IntroDark imagesets shipped empty — drop them pre-build.
rm -rf sakina-ios/Sakina/Assets.xcassets/IntroLight.imageset sakina-ios/Sakina/Assets.xcassets/IntroDark.imageset
cp noor-ios/Noor/quran.json sakina-ios/Sakina/quran.json
sips -z 564 564 sakina-ios/Sakina/Assets.xcassets/SakinaIcon.imageset/icon-light.png >/dev/null 2>&1 || true
sips -z 564 564 sakina-ios/Sakina/Assets.xcassets/SakinaIcon.imageset/icon-dark.png >/dev/null 2>&1 || true
cp sakina-ios/Sakina/L10n.swift sakina-ios/Sakina4/L10n.swift
cp sakina-ios/Sakina/quran.json sakina-ios/Sakina4/quran.json
cp -R sakina-ios/Sakina/ar.lproj sakina-ios/Sakina/en.lproj sakina-ios/Sakina/tr.lproj sakina-ios/Sakina/fr.lproj sakina-ios/Sakina/ur.lproj sakina-ios/Sakina/id.lproj sakina-ios/Sakina/ms.lproj sakina-ios/Sakina4/
cp Shared/PrayerCalculator.swift sakina-ios/Sakina4/PrayerCalculator.swift
python3 -c "import pathlib; t=pathlib.Path('Shared/PrayerModels.swift').read_text(); pathlib.Path('sakina-ios/Sakina4/PrayerModels.swift').write_text(t[:t.index('/// مفاتيح الإعدادات المشتركة')])"
cp sakina-ios/Sakina/L10n.swift sakina-ios/SakinaWidgets/L10n.swift
cp Shared/PrayerCalculator.swift sakina-ios/SakinaWidgets/PrayerCalculator.swift
python3 -c "import pathlib; t=pathlib.Path('Shared/PrayerModels.swift').read_text(); pathlib.Path('sakina-ios/SakinaWidgets/PrayerModels.swift').write_text(t[:t.index('/// مفاتيح الإعدادات المشتركة')])"
ls -lh sakina-ios/Sakina4/ sakina-ios/SakinaWidgets/
(cd sakina-ios && xcodegen generate && xcodebuild -project Sakina.xcodeproj -scheme Sakina -configuration Release SWIFT_OPTIMIZATION_LEVEL=-Osize SWIFT_COMPILATION_MODE=wholemodule -destination 'generic/platform=iOS' -archivePath build/Sakina.xcarchive archive CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO) > sakina-build.log 2>&1
STATUS=$?
tail -n 80 sakina-build.log
if [ "$STATUS" -ne 0 ]; then
  gh release create "log-$(date +%Y%m%d%H%M%S)-$RANDOM" sakina-build.log --title "Sakina build log" --notes "Build log" || true
  exit "$STATUS"
fi
ls -R sakina-ios/build/Sakina.xcarchive/Products/Applications/Sakina.app/PlugIns || true
if [ ! -d sakina-ios/build/Sakina.xcarchive/Products/Applications/Sakina.app/PlugIns/SakinaWidgets.appex ]; then
  echo "WIDGET EXTENSION MISSING - ABORT"
  gh release create "log-$(date +%Y%m%d%H%M%S)-$RANDOM" sakina-build.log --title "Sakina build log" --notes "Widget extension missing from archive" || true
  exit 1
fi
mkdir -p Payload
cp -R sakina-ios/build/Sakina.xcarchive/Products/Applications/Sakina.app Payload/
zip -r Sakina-unsigned.ipa Payload
rm -rf Payload
ls -lh Sakina-unsigned.ipa
gh release create "ipa-$(date +%Y%m%d%H%M%S)" Sakina-unsigned.ipa --title "Sakina 4.0 IPA" --notes "Unsigned IPA. Sign with AltStore, SideStore, or Xcode before installing."
