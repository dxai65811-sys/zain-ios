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
assert str(info['CFBundleShortVersionString'])=='3.1'
assert str(info['CFBundleVersion'])=='16'
assert (app/'AppIcon60x60@2x.png').exists(), 'icon missing'
assert (app/'Assets.car').exists(), 'Assets.car missing'
binary=(app/info.get('CFBundleExecutable','Idara')).read_bytes()
assert 'الحقوق محفوظة للمبرمج علاء عبد السلام'.encode() in binary, 'credit missing'
site=(app/'index.html').read_bytes()
assert len(site)>1500000, f'site missing/small: {len(site)}'
for needle in ['إدارة المحتوى','الاكسبلور والترندات','المسلسلات والتصويت','التوليد والنشر','خطة الأسبوع','__idaraReplayIntro','Niche Profit Map','bonusOut','lucide 0.469.0 embedded','gsap 3.12.5 embedded','chart.js 4.4.1 embedded','فيديوهاتي المنشأة','view-settings','القصة كاملة','منصات النشر','view-platforms','idara-state-v2','idara-editor-drafts','realPerfCard','__idaraNotifyResult','__idaraSaveBlob','خطوات النظام الست','البونصات العشرة','AI Page Launch Kit','الإعدادات التلقائية','انت تعمل حساب بس','السحابة','cloudBackup']:
    assert needle.encode() in site, f'site section missing: {needle}'
print('verified Idara 3.1 build 16: icon, Assets.car, credit, full website embedded', len(site))
PY
mkdir -p Payload && cp -R "$APP" Payload/ && zip -qr Idara-unsigned.ipa Payload && rm -rf Payload
ls -lh Idara-unsigned.ipa
gh release create "idara-$(date +%Y%m%d%H%M%S)" Idara-unsigned.ipa --title "Idara 3.1 IPA" --notes "Unsigned إدارة المحتوى 3.1 build 16: the approved website copied whole into the app (same sections, order, colours, motion, intro, Google Nav Bar and every addition), libraries and fonts embedded for offline use, persistent data, native download/share and haptics. Publishing/account linking/performance/live trends remain labelled simulation inside the site until a TikTok account and tested publish path. Sign with AltStore, SideStore, or Xcode."
