#!/bin/bash
set -uo pipefail
brew install xcodegen || true
# حارس: مفاتيح مكررة في قاموس L10n تسبب كراش فوري عند الإقلاع في Swift
python3 -c "import re,collections,sys; ks=re.findall(r'^\\s*\"([A-Za-z0-9_]+)\":\\[', open('sakina-ios/Sakina/L10n.swift').read(), re.M); d=[k for k,c in collections.Counter(ks).items() if c>1]; print('L10n duplicate keys:',d); sys.exit(1 if d else 0)" || { echo "DUPLICATE L10N KEYS - ABORT"; gh release create "log-$(date +%Y%m%d%H%M%S)-$RANDOM" sakina-ios/Sakina/L10n.swift --title "Sakina duplicate L10n keys" --notes "Duplicate dictionary keys would crash at launch" || true; exit 1; }
python3 -c "import base64,pathlib; pathlib.Path('sakina-ios/Sakina/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png').write_bytes(base64.b64decode(pathlib.Path('sakina-ios/ci/AppIcon-1024.png.b64').read_text()))"
python3 -c "import base64,pathlib; pathlib.Path('sakina-ios/Sakina/Assets.xcassets/AppIcon.appiconset/AppIcon-dark-1024.png').write_bytes(base64.b64decode(pathlib.Path('sakina-ios/ci/AppIcon-dark-1024.png.b64').read_text()))"
python3 -c "import base64,pathlib; pathlib.Path('sakina-ios/Sakina/Assets.xcassets/SakinaIcon.imageset/icon-light.png').write_bytes(base64.b64decode(pathlib.Path('sakina-ios/ci/AppIcon-1024.png.b64').read_text()))"
python3 -c "import base64,pathlib; pathlib.Path('sakina-ios/Sakina/Assets.xcassets/SakinaIcon.imageset/icon-dark.png').write_bytes(base64.b64decode(pathlib.Path('sakina-ios/ci/AppIcon-dark-1024.png.b64').read_text()))"
cp noor-ios/Noor/quran.json sakina-ios/Sakina/quran.json
# أيقونة الانترو لا تحتاج 1024؛ تصغيرها يخفف حجم التطبيق
sips -z 564 564 sakina-ios/Sakina/Assets.xcassets/SakinaIcon.imageset/icon-light.png >/dev/null 2>&1 || true
sips -z 564 564 sakina-ios/Sakina/Assets.xcassets/SakinaIcon.imageset/icon-dark.png >/dev/null 2>&1 || true
cp Shared/PrayerModels.swift Shared/PrayerCalculator.swift sakina-ios/Sakina/
# كود زين المشترك لا يدخل سكينة: حذف CityPreset/SharedStore من نسختها فقط
python3 -c "import pathlib; p=pathlib.Path('sakina-ios/Sakina/PrayerModels.swift'); t=p.read_text(); p.write_text(t[:t.index('struct CityPreset')])"
rm -rf sakina-ios/Sakina/Assets.xcassets/IntroLight.imageset sakina-ios/Sakina/Assets.xcassets/IntroDark.imageset
ls -lh sakina-ios/Sakina/
(cd sakina-ios && xcodegen generate && xcodebuild -project Sakina.xcodeproj -scheme Sakina -configuration Release -destination 'generic/platform=iOS' -archivePath build/Sakina.xcarchive archive CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO) > sakina-build.log 2>&1
STATUS=$?
tail -n 80 sakina-build.log
if [ "$STATUS" -ne 0 ]; then
  gh release create "log-$(date +%Y%m%d%H%M%S)-$RANDOM" sakina-build.log --title "Sakina build log" --notes "Build log" || true
  exit "$STATUS"
fi
mkdir -p Payload
cp -R sakina-ios/build/Sakina.xcarchive/Products/Applications/Sakina.app Payload/
zip -r Sakina-unsigned.ipa Payload
rm -rf Payload
ls -lh Sakina-unsigned.ipa
gh release create "ipa-$(date +%Y%m%d%H%M%S)" Sakina-unsigned.ipa --title "Sakina IPA" --notes "Unsigned IPA. Sign with AltStore, SideStore, or Xcode before installing."
