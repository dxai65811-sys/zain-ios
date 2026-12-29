#!/bin/bash
set -euo pipefail
: > idara-build.log
exec > >(tee -a idara-build.log) 2>&1
publish_log(){ local rc=$?; if [ "$rc" -ne 0 ]; then sleep 2; gh release create "log-idara-$(date +%Y%m%d%H%M%S)-$RANDOM" idara-build.log --title "Idara build log" --notes "Build log (rc=$rc)" || true; fi; exit "$rc"; }
trap publish_log EXIT
if ! command -v xcodegen >/dev/null 2>&1; then
  curl -sL -o /tmp/xcodegen.zip https://github.com/yonaskolb/XcodeGen/releases/download/2.42.0/xcodegen.zip && unzip -q -o /tmp/xcodegen.zip -d /tmp/xcodegen-bin && export PATH="/tmp/xcodegen-bin/xcodegen/bin:$PATH" || brew install xcodegen || true
fi
python3 - <<'PY'
import base64, pathlib
d=pathlib.Path('idara-ios/Idara/Assets.xcassets/AppIcon.appiconset')
for n in ['AppIcon-1024.png','AppIcon-dark-1024.png']:
    data=base64.b64decode(pathlib.Path(f'idara-ios/ci/{n}.b64').read_text())
    assert len(data)>5000
    (d/n).write_bytes(data)
print('icons decoded')
PY
STATUS=0
(cd idara-ios && xcodegen generate && xcodebuild -project Idara.xcodeproj -scheme Idara -configuration Release SWIFT_OPTIMIZATION_LEVEL=-Osize -destination 'generic/platform=iOS' -archivePath build/Idara.xcarchive archive CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO) > idara-xcode.log 2>&1 || STATUS=$?
tail -n 120 idara-xcode.log; cat idara-xcode.log >> idara-build.log
if [ "$STATUS" -ne 0 ]; then echo "XCODEBUILD FAILED $STATUS"; exit "$STATUS"; fi
APP=idara-ios/build/Idara.xcarchive/Products/Applications/Idara.app
python3 - "$APP" <<'PY'
import pathlib, plistlib, sys
app=pathlib.Path(sys.argv[1]); info=plistlib.load(open(app/'Info.plist','rb'))
assert info['CFBundleIdentifier']=='com.dx.idara', info
assert info['CFBundleDisplayName']=='إدارة المحتوى', info
assert str(info['CFBundleShortVersionString'])=='1.2'
assert str(info['CFBundleVersion'])=='3'
assert (app/'AppIcon60x60@2x.png').exists(), 'icon missing'
assert (app/'Assets.car').exists(), 'Assets.car missing'
binary=(app/info.get('CFBundleExecutable','Idara')).read_bytes()
assert 'الحقوق محفوظة للمبرمج علاء عبد السلام'.encode() in binary, 'credit missing'
assert 'نظام الحركة الكامل'.encode() in binary, 'motion system missing'
print('verified Idara 1.2 build 3: icon, Assets.car, credit, motion system')
PY
mkdir -p Payload && cp -R "$APP" Payload/ && zip -qr Idara-unsigned.ipa Payload && rm -rf Payload
ls -lh Idara-unsigned.ipa
gh release create "idara-$(date +%Y%m%d%H%M%S)" Idara-unsigned.ipa --title "Idara 1.2 IPA" --notes "Unsigned إدارة المحتوى 1.2 build 3, full motion system (card/template stagger, section transitions, moving GNav pill, press+haptics, animated counts, intro). Google Nav Bar GNav. Publishing/account linking/performance/live trends are labelled simulation until a TikTok account and tested publish path. Sign with AltStore, SideStore, or Xcode."
