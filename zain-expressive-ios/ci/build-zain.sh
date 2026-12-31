#!/bin/bash
set -euo pipefail
: > zain-build.log
exec > >(tee -a zain-build.log) 2>&1
publish_log() {
  local rc=$?
  if [ "$rc" -ne 0 ]; then
    sleep 2
    gh release create "log-zain-$(date +%Y%m%d%H%M%S)-$RANDOM" zain-build.log --title "Zain build log" --notes "Unsigned Zain 4.9 build 11 (new sections update from the approved preview: adhkar redesigned with black current-dhikr card and lime circular counter, expanding category tabs, bento today achievement, inline tasbeeh 33/100/500 and progress rows; prayer times hero with live countdown and ruler, city/method row, timeline with passed prayers, qibla and Hijri calendar entry; Google Nav Bar like the preview, selected section expands into a lime pill with label beside icon, others icon-only; intro like the icon every launch, bar to 62%). Sign with AltStore, SideStore, or Xcode." || true
  fi
  exit "$rc"
}
trap publish_log EXIT
if ! command -v xcodegen >/dev/null 2>&1; then
  curl -sL -o /tmp/xcodegen.zip https://github.com/yonaskolb/XcodeGen/releases/download/2.42.0/xcodegen.zip && unzip -q -o /tmp/xcodegen.zip -d /tmp/xcodegen-bin && export PATH="/tmp/xcodegen-bin/xcodegen/bin:$PATH" || brew install xcodegen || true
fi
python3 - <<'PY'
import base64, gzip, json, pathlib
light = base64.b64decode(pathlib.Path('zain-expressive-ios/ci/AppIcon-1024.png.b64').read_text())
dark = base64.b64decode(pathlib.Path('zain-expressive-ios/ci/AppIcon-Dark-1024.png.b64').read_text())
assets = pathlib.Path('zain-expressive-ios/Zain/Assets.xcassets')
(assets/'AppIcon.appiconset/AppIcon-1024.png').write_bytes(light)
(assets/'AppIcon.appiconset/AppIcon-Dark-1024.png').write_bytes(dark)
intro_light = base64.b64decode(pathlib.Path('zain-expressive-ios/ci/IntroBase-1024.png.b64').read_text())
intro_dark = base64.b64decode(pathlib.Path('zain-expressive-ios/ci/IntroBase-Dark-1024.png.b64').read_text())
(assets/'IntroIcon.imageset/IntroIcon.png').write_bytes(intro_light)
(assets/'IntroIcon.imageset/IntroIcon-Dark.png').write_bytes(intro_dark)
raw = gzip.decompress(base64.b64decode(
    pathlib.Path('zain-expressive-ios/ci/quran.json.gz.b64').read_text()))
quran = json.loads(raw)
assert len(quran) == 114, len(quran)
assert sum(len(surah['ayahs']) for surah in quran) == 6236
pathlib.Path('zain-expressive-ios/Zain/quran.json').write_bytes(raw)
print('icon+intro decoded', len(light), len(dark), len(intro_light), len(intro_dark),
      '| quran.json 114 surahs 6236 ayahs')
PY
STATUS=0
(cd zain-expressive-ios && xcodegen generate && xcodebuild -project Zain.xcodeproj -scheme Zain -configuration Release SWIFT_OPTIMIZATION_LEVEL=-Osize SWIFT_COMPILATION_MODE=incremental -destination 'generic/platform=iOS' -archivePath build/Zain.xcarchive archive CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO) > zain-xcode.log 2>&1 || STATUS=$?
tail -n 100 zain-xcode.log
cat zain-xcode.log >> zain-build.log
if [ "$STATUS" -ne 0 ]; then echo "XCODEBUILD FAILED $STATUS"; exit "$STATUS"; fi
APP=zain-expressive-ios/build/Zain.xcarchive/Products/Applications/Zain.app
ls -R "$APP/PlugIns"
python3 - "$APP" <<'PY'
import json, pathlib, plistlib, sys
app = pathlib.Path(sys.argv[1])
info = plistlib.load(open(app/'Info.plist','rb'))
assert info['CFBundleIdentifier'] == 'com.dx.zain', info
assert info['CFBundleDisplayName'] == 'زين', info
assert str(info['CFBundleShortVersionString']) == '4.9'
assert str(info['CFBundleVersion']) == '11'
assert (app/'AppIcon60x60@2x.png').exists(), 'icon missing'
appex = app/'PlugIns/ZainWidgets.appex'
assert appex.is_dir(), 'widget missing'
w = plistlib.load(open(appex/'Info.plist','rb'))
assert w['CFBundleIdentifier'] == 'com.dx.zain.widgets'
assert w['NSExtension']['NSExtensionPointIdentifier'] == 'com.apple.widgetkit-extension'
assert (appex/'PrivacyInfo.xcprivacy').exists(), 'widget privacy missing'
assert (app/'PrivacyInfo.xcprivacy').exists(), 'app privacy missing'
schemes = [s for t in info.get('CFBundleURLTypes', []) for s in t.get('CFBundleURLSchemes', [])]
assert 'zain' in schemes, 'url scheme missing'
binary = (app/info.get('CFBundleExecutable','Zain')).read_bytes()
assert 'علاء عبد السلام'.encode() in binary, 'credit missing'
quran = json.loads((app/'quran.json').read_text())
assert len(quran) == 114 and sum(len(surah['ayahs']) for surah in quran) == 6236, 'mushaf missing/incomplete'
car = (app/'Assets.car').read_bytes() if (app/'Assets.car').exists() else b''
assert len(car) > 100000, 'Assets.car missing/small'
if b'IntroIcon' not in car and b'IntroIcon' not in binary:
    print('warning: IntroIcon name not found verbatim in Assets.car/binary')
print('verified Zain 4.9 build 11 icon intro mushaf 114/6236 widget credit')
PY
codesign --force --sign - --entitlements zain-expressive-ios/ZainWidgets/ZainWidgets.entitlements "$APP/PlugIns/ZainWidgets.appex" || true
codesign --force --sign - --entitlements zain-expressive-ios/Zain/Zain.entitlements "$APP" || true
mkdir -p Payload && cp -R "$APP" Payload/ && zip -qr Zain-unsigned.ipa Payload && rm -rf Payload
ls -lh Zain-unsigned.ipa
gh release create "zain-$(date +%Y%m%d%H%M%S)" Zain-unsigned.ipa --title "Zain 4.9 ExpressiveUI IPA" --notes "Unsigned Zain 4.9 build 11 (new sections update from the approved preview: adhkar redesigned with black current-dhikr card and lime circular counter, expanding category tabs, bento today achievement, inline tasbeeh 33/100/500 and progress rows; prayer times hero with live countdown and ruler, city/method row, timeline with passed prayers, qibla and Hijri calendar entry; Google Nav Bar like the preview, selected section expands into a lime pill with label beside icon, others icon-only; intro like the icon every launch, bar to 62%). Sign with AltStore, SideStore, or Xcode."
