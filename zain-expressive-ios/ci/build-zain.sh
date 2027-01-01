#!/bin/bash
set -euo pipefail
: > zain-build.log
exec > >(tee -a zain-build.log) 2>&1
publish_log() {
  local rc=$?
  if [ "$rc" -ne 0 ]; then
    sleep 2
    gh release create "log-zain-$(date +%Y%m%d%H%M%S)-$RANDOM" zain-build.log --title "Zain build log" --notes "Zain 5.0 build 12 build failed; see zain-build.log. Sign with AltStore, SideStore, or Xcode." || true
  fi
  exit "$rc"
}
trap publish_log EXIT
if ! command -v xcodegen >/dev/null 2>&1; then
  curl -sL -o /tmp/xcodegen.zip https://github.com/yonaskolb/XcodeGen/releases/download/2.42.0/xcodegen.zip && unzip -q -o /tmp/xcodegen.zip -d /tmp/xcodegen-bin && export PATH="/tmp/xcodegen-bin/xcodegen/bin:$PATH" || brew install xcodegen || true
fi
python3 - <<'PY'
import base64, gzip, json, pathlib, struct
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
for label, blob in [('icon light', light), ('icon dark', dark),
                    ('intro light', intro_light), ('intro dark', intro_dark)]:
    assert blob[:8] == b'\x89PNG\r\n\x1a\n', label + ' not PNG'
    width, height = struct.unpack('>II', blob[16:24])
    assert (width, height) == (1024, 1024), (label, width, height)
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
assert str(info['CFBundleShortVersionString']) == '5.0'
assert str(info['CFBundleVersion']) == '12'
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
assert b'api.github.com/repos/dxai65811-sys/zain-ios/releases' in binary, 'update endpoint missing'
assert b'zain-update.json' in binary, 'update manifest name missing'
assert 'تحديثات زين'.encode() in binary, 'updates UI missing'
quran = json.loads((app/'quran.json').read_text())
assert len(quran) == 114 and sum(len(surah['ayahs']) for surah in quran) == 6236, 'mushaf missing/incomplete'
car = (app/'Assets.car').read_bytes() if (app/'Assets.car').exists() else b''
assert len(car) > 100000, 'Assets.car missing/small'
assert b'IntroIcon' in car or b'IntroIcon' in binary, 'IntroIcon missing from Assets.car/binary'
print('verified Zain 5.0 build 12 icon intro mushaf 114/6236 widget credit updates')
PY
codesign --force --sign - --entitlements zain-expressive-ios/ZainWidgets/ZainWidgets.entitlements "$APP/PlugIns/ZainWidgets.appex" || true
codesign --force --sign - --entitlements zain-expressive-ios/Zain/Zain.entitlements "$APP" || true
mkdir -p Payload && cp -R "$APP" Payload/ && zip -qr Zain-unsigned.ipa Payload && rm -rf Payload
ls -lh Zain-unsigned.ipa
TAG="zain-$(date +%Y%m%d%H%M%S)"
python3 - "$TAG" <<'PY'
import datetime, hashlib, json, pathlib, sys
ipa = pathlib.Path('Zain-unsigned.ipa')
manifest = {
    'version': '5.0',
    'build': 12,
    'tag': sys.argv[1],
    'title': 'Zain 5.0 build 12 IPA',
    'notes': 'Zain 5.0 build 12 — إصلاح الانترو وأخطاء عامة ونظام تحديثات\n• الانترو: إزالة صورة الإطلاق العملاقة بدون نقاط اللي كانت بتقفز للانترو المتحرك، توقيت الشعار والتلميح بقى بيكمل على الشاشة، مفيش اهتزاز عند النهاية التلقائية، والضغط في أي حتة بيخطي.\n• البار وتبويبات الأذكار بعرض ثابت محسوب يناسب الشاشات الصغيرة والخط الكبير من غير قص أو قفز.\n• الأذكار بتبدأ من أول ذكر غير مكتمل، والإعادة والتنقل ما بيبوظوش التقدم التلقائي، ونص الذكر كامل في القائمة.\n• المصحف: طلب العلامة والمفضلة من الإعدادات ما بيضيعش أول مرة، وبحث أخف.\n• الويدجت: ذكر اليوم بيفتح الأذكار، ومواقيت اليوم بتفتح المواقيت باتجاه عربي صحيح.\n• نظام تحديثات: فحص تلقائي أو يدوي من الإعدادات، تنبيه في الرئيسية، ملاحظات الإصدار وحجمه وتاريخه، تنزيل أو نسخ الرابط أو فتح صفحة الإصدار. الملف غير موقّع ويحتاج AltStore أو SideStore أو Xcode.\nUnsigned Zain 5.0 build 12. Sign with AltStore, SideStore, or Xcode.',
    'publishedAt': datetime.datetime.now(datetime.timezone.utc)
        .replace(microsecond=0).isoformat().replace('+00:00', 'Z'),
    'minimumIOS': '17.0',
    'asset': 'Zain-unsigned.ipa',
    'size': ipa.stat().st_size,
    'sha256': hashlib.sha256(ipa.read_bytes()).hexdigest(),
}
pathlib.Path('zain-update.json').write_text(
    json.dumps(manifest, ensure_ascii=False, indent=2), encoding='utf-8')
print('update manifest', manifest['tag'], manifest['size'], manifest['sha256'][:12])
PY
gh release create "$TAG" Zain-unsigned.ipa zain-update.json --title "Zain 5.0 build 12 IPA" --notes "Zain 5.0 build 12 — إصلاح الانترو وأخطاء عامة ونظام تحديثات
• الانترو: إزالة صورة الإطلاق العملاقة بدون نقاط اللي كانت بتقفز للانترو المتحرك، توقيت الشعار والتلميح بقى بيكمل على الشاشة، مفيش اهتزاز عند النهاية التلقائية، والضغط في أي حتة بيخطي.
• البار وتبويبات الأذكار بعرض ثابت محسوب يناسب الشاشات الصغيرة والخط الكبير من غير قص أو قفز.
• الأذكار بتبدأ من أول ذكر غير مكتمل، والإعادة والتنقل ما بيبوظوش التقدم التلقائي، ونص الذكر كامل في القائمة.
• المصحف: طلب العلامة والمفضلة من الإعدادات ما بيضيعش أول مرة، وبحث أخف.
• الويدجت: ذكر اليوم بيفتح الأذكار، ومواقيت اليوم بتفتح المواقيت باتجاه عربي صحيح.
• نظام تحديثات: فحص تلقائي أو يدوي من الإعدادات، تنبيه في الرئيسية، ملاحظات الإصدار وحجمه وتاريخه، تنزيل أو نسخ الرابط أو فتح صفحة الإصدار. الملف غير موقّع ويحتاج AltStore أو SideStore أو Xcode.
Unsigned Zain 5.0 build 12. Sign with AltStore, SideStore, or Xcode."
