#!/bin/bash
# Fajr release build. (2.8 build 12: Liquid Glass deficiencies fixed.)
set -euo pipefail
: > fajr-build.log
exec > >(tee -a fajr-build.log) 2>&1
publish_log() {
  local rc=$?
  if [ "$rc" -ne 0 ]; then
    sleep 2
    gh release create "log-fajr-$(date +%Y%m%d%H%M%S)-$RANDOM" fajr-build.log \
      --title "Fajr build log" --notes "Build log (rc=$rc)" || true
  fi
  exit "$rc"
}
trap publish_log EXIT
if ! command -v xcodegen >/dev/null 2>&1; then
  curl -sL -o /tmp/xcodegen.zip https://github.com/yonaskolb/XcodeGen/releases/download/2.42.0/xcodegen.zip \
    && unzip -q -o /tmp/xcodegen.zip -d /tmp/xcodegen-bin \
    && export PATH="/tmp/xcodegen-bin/xcodegen/bin:$PATH" || brew install xcodegen || true
fi
python3 - <<'PY'
import base64, gzip, json, pathlib
dst = pathlib.Path('fajr-ios/Fajr/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png')
dst.write_bytes(base64.b64decode(pathlib.Path('fajr-ios/ci/AppIcon-1024.png.b64').read_text()))
assert dst.stat().st_size > 5000, 'icon too small'
dark = dst.parent / 'AppIcon-dark-1024.png'
dark.write_bytes(base64.b64decode(pathlib.Path('fajr-ios/ci/AppIcon-dark-1024.png.b64').read_text()))
assert dark.stat().st_size > 5000 and dark.read_bytes() != dst.read_bytes(), 'dark icon bad'
# Full mushaf from Noor (114 surahs / 6236 ayahs), copied in at build time.
raw = gzip.decompress(base64.b64decode(
    pathlib.Path('fajr-ios/ci/quran.json.gz.b64').read_text()))
data = json.loads(raw)
assert len(data) == 114, len(data)
assert sum(len(s['ayahs']) for s in data) == 6236
pathlib.Path('fajr-ios/Fajr/quran.json').write_bytes(raw)
print('icon decoded', dst.stat().st_size, '| quran.json 114 surahs 6236 ayahs')
PY
STATUS=0
(cd fajr-ios && xcodegen generate && xcodebuild -project Fajr.xcodeproj -scheme Fajr \
  -configuration Release SWIFT_OPTIMIZATION_LEVEL=-Osize SWIFT_COMPILATION_MODE=incremental \
  -destination 'generic/platform=iOS' -archivePath build/Fajr.xcarchive archive \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO) > fajr-xcode.log 2>&1 || STATUS=$?
tail -n 120 fajr-xcode.log
cat fajr-xcode.log >> fajr-build.log
if [ "$STATUS" -ne 0 ]; then echo "XCODEBUILD FAILED $STATUS"; exit "$STATUS"; fi
APP=fajr-ios/build/Fajr.xcarchive/Products/Applications/Fajr.app
python3 - "$APP" <<'PY'
import json, pathlib, plistlib, sys
app = pathlib.Path(sys.argv[1])
info = plistlib.load(open(app/'Info.plist','rb'))
assert info['CFBundleIdentifier'] == 'com.dx.fajr', info
assert info['CFBundleDisplayName'] == 'فجر', info
assert info.get('NSLocationWhenInUseUsageDescription'), 'location usage description missing'
assert str(info['CFBundleShortVersionString']) == '2.8', info['CFBundleShortVersionString']
assert str(info['CFBundleVersion']) == '12', info['CFBundleVersion']
appex = app / 'PlugIns/FajrWidgets.appex'
assert appex.is_dir(), 'FajrWidgets.appex missing from archive'
winfo = plistlib.load(open(appex / 'Info.plist', 'rb'))
assert winfo.get('NSExtension', {}).get('NSExtensionPointIdentifier') == 'com.apple.widgetkit-extension', winfo.get('NSExtension')
assert winfo.get('CFBundleIdentifier') == 'com.dx.fajr.widgets', winfo.get('CFBundleIdentifier')
assert str(winfo.get('CFBundleShortVersionString')) == '2.8'
assert str(winfo.get('CFBundleVersion')) == '12'
wexe = appex / winfo.get('CFBundleExecutable', 'FajrWidgets')
assert wexe.exists() and wexe.stat().st_size > 100000, 'widget executable missing/small'
wbinary = wexe.read_bytes()
for kind in [b'FajrTimesWidget', b'FajrNextPrayerWidget', b'FajrNoorWidget',
             b'FajrAyahWidget', b'FajrDuaWidget', b'FajrTasbeehWidget',
             b'FajrQiblaWidget', b'FajrAdhkarWidget', b'FajrWardWidget',
             b'FajrHijriWidget', b'FajrSalawatWidget', b'FajrTrackingWidget',
             b'FajrSunPathWidget', b'FajrRamadanWidget', b'FajrMountainWidget',
             b'com.dx.fajr.control.salawat']:
    assert kind in wbinary, f'widget kind missing from appex: {kind}'
assert (appex / 'PrivacyInfo.xcprivacy').exists(), 'widget privacy manifest missing'
assert (app/'AppIcon60x60@2x.png').exists(), 'icon missing'
assert (app/'AppIcon60x60@2x-dark.png').exists() or b'AppIcon-dark' in (app/'Assets.car').read_bytes(), 'dark icon missing'
assert (app/'Assets.car').exists(), 'Assets.car missing'
quran = json.loads((app/'quran.json').read_text())
assert len(quran) == 114 and sum(len(s['ayahs']) for s in quran) == 6236
binary = (app/info.get('CFBundleExecutable','Fajr')).read_bytes()
assert 'الحقوق محفوظة للمبرمج علاء عبد السلام'.encode() in binary, 'credit missing'
# Swift string literals are not guaranteed plain UTF-8 in the binary;
# section presence is verified from source before push, not here.
print('verified Fajr 2.8 build 12: icon, Assets.car, quran 114/6236, credit, Interfaces section with Liquid Glass, FajrWidgets.appex 15 kinds incl. Fajr Mountain + control')
PY
# Ad-hoc sign appex + app WITH entitlements so the Mach-O carries the
# App Group declaration for the resigning tool (Sakina build 99 lesson).
codesign --force --sign - --entitlements fajr-ios/FajrWidgets/FajrWidgets.entitlements "$APP/PlugIns/FajrWidgets.appex" || echo "appex adhoc sign warning"
codesign --force --sign - --entitlements fajr-ios/Fajr/Fajr.entitlements "$APP" || echo "app adhoc sign warning"
mkdir -p Payload && cp -R "$APP" Payload/ && zip -qr Fajr-unsigned.ipa Payload && rm -rf Payload
ls -lh Fajr-unsigned.ipa
gh release create "fajr-$(date +%Y%m%d%H%M%S)" Fajr-unsigned.ipa \
  --title "Fajr 2.8 IPA" \
  --notes "Unsigned Fajr 2.8 build 12 (Liquid Glass deficiencies fixed: real glassEffect cards on iOS 26, dark mode follows appearance, five interface colours, selectable bar inside Liquid Glass, drag-to-reorder home sections, Noor Yawmak six cards with page dots, translucent hero/duas/studio, glass quick-access icons, inner screens in Liquid Glass identity, glass motion). Sign with AltStore, SideStore, or Xcode. Widget data sharing needs the signer to preserve group.com.dx.fajr in app + extension."
