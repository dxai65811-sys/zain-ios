#!/bin/bash
# Retry Fajr 2.5 build 9 (2026-12-29; prior runs never acquired a runner).
# Build-target dispatch: ci/BUILD_TARGET selects the app; default Sakina.
if [ -f ci/BUILD_TARGET ] && grep -qx zain ci/BUILD_TARGET; then
  exec bash zain-expressive-ios/ci/build-zain.sh
fi
if [ -f ci/BUILD_TARGET ] && grep -qx idara ci/BUILD_TARGET; then
  exec bash idara-ios/ci/build-idara.sh
fi
if [ -f ci/BUILD_TARGET ] && grep -qx fajr ci/BUILD_TARGET; then
  exec bash fajr-ios/ci/build-fajr.sh
fi
# Sakina unsigned-IPA build (build 107).
# Source layout: sakina-ios/project.yml references L10n.swift,
# quran.json, Shared/Prayer*.swift and the .lproj folders in place,
# so CI no longer copies them into Sakina4. The only generated
# source is the widget's L10n subset (below), derived from the
# single Sakina/L10n.swift. Icon PNGs still arrive as .b64 in
# sakina-ios/ci/ (the repo carries no loose 1024px PNGs).
# NOTE: this produces an UNSIGNED IPA (CODE_SIGNING_ALLOWED=NO).
# The App Group (group.com.dx.sakina) only actually shares data if
# the signing tool preserves both entitlements files AND the
# signer's provisioning includes that group; free/personal signing
# usually rewrites or drops it, in which case widgets honestly
# fall back to Cairo/Egyptian defaults (see WidgetStore) and the
# app says so in Settings > Widgets. CI cannot fix that.
# set -e (build 102, SMALL6): an icon-decode or strings failure
# used to sail on and surface as a broken archive (or not at
# all). Commands allowed to fail carry explicit || true, and
# the xcodebuild/archive-verify steps keep their handlers that
# publish sakina-build.log before exiting.
set -euo pipefail
# Build 99 retry: the first 99 run failed with exit 1 and no
# log release, so the failing step was invisible. Tee all
# output to sakina-build.log from the first line and publish
# it on ANY non-zero exit, not only compile/verify failures.
: > sakina-build.log
exec > >(tee -a sakina-build.log) 2>&1
publish_build_log() {
  local rc=$?
  if [ "$rc" -ne 0 ]; then
    sleep 2
    echo "BUILD FAILED rc=$rc - publishing log"
    gh release create "log-$(date +%Y%m%d%H%M%S)-$RANDOM" sakina-build.log --title "Sakina build log" --notes "Build log (rc=$rc)" || echo "log publish failed"
  fi
  exit "$rc"
}
trap publish_build_log EXIT
if ! command -v xcodegen >/dev/null 2>&1; then
  curl -sL -o /tmp/xcodegen.zip https://github.com/yonaskolb/XcodeGen/releases/download/2.42.0/xcodegen.zip && unzip -q -o /tmp/xcodegen.zip -d /tmp/xcodegen-bin && export PATH="/tmp/xcodegen-bin/xcodegen/bin:$PATH" || brew install xcodegen || true
fi
xcodegen --version || true

# --- Consistency gates (fail before compiling, not after) ---
python3 - <<'PY' || { echo "CONSISTENCY CHECK FAILED - ABORT"; exit 1; }
import pathlib, re, collections, sys
proj = pathlib.Path('sakina-ios/project.yml').read_text()
assert 'CURRENT_PROJECT_VERSION: "107"' in proj, 'build number is not 107'
for f in ['sakina-ios/Sakina/Sakina.entitlements',
          'sakina-ios/SakinaWidgets/SakinaWidgets.entitlements']:
    assert 'group.com.dx.sakina' in pathlib.Path(f).read_text(), f
assert proj.count('group.com.dx.sakina') == 2, 'project.yml App Group entries'
assert proj.count('TARGETED_DEVICE_FAMILY: "1"') == 2, 'iPhone-only family in both targets'
l10n = pathlib.Path('sakina-ios/Sakina/L10n.swift').read_text()
ks = re.findall(r'^\s*"([A-Za-z0-9_]+)":\[', l10n, re.M)
dups = [k for k, c in collections.Counter(ks).items() if c > 1]
assert not dups, f'L10n duplicate keys: {dups}'
print(f'consistency ok: build 107, App Group in both entitlements, {len(ks)} L10n keys, no duplicates')
PY

# --- Icons ---
python3 - <<'PY' || { echo "ICON DECODE FAILED - ABORT"; exit 1; }
import base64, json, pathlib
assets = pathlib.Path('sakina-ios/Sakina/Assets.xcassets')
def decode(src, dst):
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_bytes(base64.b64decode(pathlib.Path(src).read_text()))
decode('sakina-ios/ci/AppIcon-1024.png.b64',
       assets / 'AppIcon.appiconset/AppIcon-1024.png')
decode('sakina-ios/ci/AppIcon-dark-1024.png.b64',
       assets / 'AppIcon.appiconset/AppIcon-dark-1024.png')
# Tinted variant (build 105): dark artwork declared for
# luminosity tinted so iOS 18 tinted mode has a real entry.
decode('sakina-ios/ci/AppIcon-dark-1024.png.b64',
       assets / 'AppIcon.appiconset/AppIcon-tinted-1024.png')
for i in range(1, 13):
    data = base64.b64decode(
        pathlib.Path(f'sakina-ios/ci/AltIcon{i}.png.b64').read_text())
    d = assets / f'AltIcon{i}.appiconset'
    d.mkdir(parents=True, exist_ok=True)
    (d / f'AltIcon{i}-1024.png').write_bytes(data)
    # Dark variant (build 105): genuinely darkened artwork
    # (was the same bytes as light).
    dark = base64.b64decode(
        pathlib.Path(f'sakina-ios/ci/AltIcon{i}-dark.png.b64').read_text())
    assert dark != data, f'AltIcon{i} dark == light'
    (d / f'AltIcon{i}-dark-1024.png').write_bytes(dark)
    # Loose preview copy (distinct name: no clash with actool's
    # AltIconN@2x/@3x output, no AltIcon1 vs AltIcon10 prefix mix-up)
    pathlib.Path(f'sakina-ios/Sakina4/AltIconPreview{i}.png').write_bytes(data)
# NOTE: do NOT pin appiconsets to iphone idiom: with the
# single-size 1024 Contents.json that makes every alternate
# icon an 'unassigned child' and actool drops them from
# Assets.car (build 94 verification). Universal ships.
print('icons decoded')
PY
# Previews are ~110pt grid thumbnails: 128px stored 12 times (build 105).
for i in $(seq 1 12); do sips -z 128 128 "sakina-ios/Sakina4/AltIconPreview$i.png" >/dev/null 2>&1 || true; done
# Dead imagesets: IntroLight/IntroDark shipped empty, and SakinaIcon
# is only referenced by the old Sakina/ContentView.swift, which is
# not in the target — its two 564px copies bloated Assets.car.
rm -rf sakina-ios/Sakina/Assets.xcassets/IntroLight.imageset \
       sakina-ios/Sakina/Assets.xcassets/IntroDark.imageset \
       sakina-ios/Sakina/Assets.xcassets/SakinaIcon.imageset

# --- Widget L10n subset (single source: Sakina/L10n.swift) ---
python3 - <<'PY' || { echo "WIDGET L10N SUBSET FAILED - ABORT"; exit 1; }
import pathlib, re
widget = pathlib.Path('sakina-ios/SakinaWidgets/SakinaWidgets.swift').read_text()
used = set(re.findall(r'L10n\.t\("([A-Za-z0-9_]+)"\)', widget))
used |= {'fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'}  # Prayer rawValues
src = pathlib.Path('sakina-ios/Sakina/L10n.swift').read_text().splitlines()
out, kept, in_table = [], set(), False
for line in src:
    if 'static let table' in line:
        in_table = True
        out.append(line)
        continue
    if in_table:
        m = re.match(r'\s*"([A-Za-z0-9_]+)":\[', line)
        if m:
            if m.group(1) in used:
                out.append(line)
                kept.add(m.group(1))
            continue
        in_table = False  # closing bracket line falls through
    out.append(line)
missing = used - kept
assert not missing, f'widget L10n keys missing from table: {sorted(missing)}'
header = ('// GENERATED by ci/build.sh from sakina-ios/Sakina/L10n.swift\n'
          f'// (widget subset: {len(kept)} of the full table keys).\n'
          '// Do not edit; edit the single source instead.\n')
pathlib.Path('sakina-ios/SakinaWidgets/L10n.swift').write_text(
    header + '\n'.join(out) + '\n')
print(f'widget L10n subset: {len(kept)} keys')
PY

# --- Formalise .strings in the shipped bundle ---
# Repo files are out of this change's scope: InfoPlist.strings keys
# are unquoted and Localizable.strings wrongly carries
# CFBundleDisplayName (an Info.plist key). Normalise the runner
# checkout so the bundle is formal; source files should follow.
python3 - <<'PY' || { echo "STRINGS FORMALISE FAILED - ABORT"; exit 1; }
import pathlib, re
# Both trees (build 102, SMALL9): Sakina4/*.lproj are the ones
# XcodeGen actually bundles; Sakina/*.lproj are copied over
# them below, so both must be formal and non-empty.
for root in ['sakina-ios/Sakina', 'sakina-ios/Sakina4']:
    for strings in pathlib.Path(root).glob('*.lproj/*.strings'):
        lines = []
        for line in strings.read_text().splitlines():
            m = re.match(r'\s*"?([A-Za-z][A-Za-z0-9_]*)"?\s*=\s*"(.*)";\s*$', line)
            if m:
                if strings.name == 'Localizable.strings' and \
                        m.group(1) == 'CFBundleDisplayName':
                    # CFBundleDisplayName belongs in
                    # InfoPlist.strings only; keep a real
                    # localised entry instead of shipping an
                    # effectively empty Localizable.strings.
                    lines.append(f'"appDisplayName" = "{m.group(2)}";')
                    continue
                lines.append(f'"{m.group(1)}" = "{m.group(2)}";')
            elif line.strip():
                lines.append(line)
        assert any('=' in line for line in lines), f'empty {strings}'
        strings.write_text('\n'.join(lines) + '\n')
print('strings formalised')
PY

# .lproj folders must live inside the Sakina4 source folder:
# explicit Sakina/*.lproj source paths in project.yml were
# silently dropped by XcodeGen (build 94 verification).
cp -R sakina-ios/Sakina/*.lproj sakina-ios/Sakina4/
ls -lh sakina-ios/Sakina4/ sakina-ios/SakinaWidgets/
STATUS=0
(cd sakina-ios && xcodegen generate && xcodebuild -project Sakina.xcodeproj -scheme Sakina -configuration Release SWIFT_OPTIMIZATION_LEVEL=-Osize SWIFT_COMPILATION_MODE=incremental -destination 'generic/platform=iOS' -archivePath build/Sakina.xcarchive archive CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO) > sakina-build.log 2>&1 || STATUS=$?
tail -n 80 sakina-build.log
if [ "$STATUS" -ne 0 ]; then
  echo "XCODEBUILD FAILED status=$STATUS"
  exit "$STATUS"
fi

# --- Verify the archive before packaging ---
APP=sakina-ios/build/Sakina.xcarchive/Products/Applications/Sakina.app
ls -R "$APP/PlugIns" || true
# LSRequiresIPhoneOS (build 102, SMALL): declared in both
# Info.plists + project.yml, but build 98's archive shipped
# without it, so guarantee it in the archived plists before
# verification/codesign instead of trusting plist processing.
for plist in "$APP/Info.plist" "$APP/PlugIns/SakinaWidgets.appex/Info.plist"; do
  /usr/libexec/PlistBuddy -c "Set :LSRequiresIPhoneOS true" "$plist" 2>/dev/null || \
    /usr/libexec/PlistBuddy -c "Add :LSRequiresIPhoneOS bool true" "$plist"
  /usr/libexec/PlistBuddy -c "Print :LSRequiresIPhoneOS" "$plist"
done
python3 - "$APP" >> sakina-build.log 2>&1 <<'PY' || { echo "ARCHIVE VERIFICATION FAILED - ABORT"; ls -R "$APP" || true; exit 1; }
import pathlib, plistlib, sys
app = pathlib.Path(sys.argv[1])
appex = app / 'PlugIns/SakinaWidgets.appex'
assert appex.is_dir(), 'widget extension missing from archive'
info = plistlib.load(open(app / 'Info.plist', 'rb'))
assert str(info.get('CFBundleVersion')) == "107", info.get('CFBundleVersion')
assert 'processing' not in info.get('UIBackgroundModes', []), info.get('UIBackgroundModes')
for rel in ['quran.json', 'PrivacyInfo.xcprivacy',
            'PlugIns/SakinaWidgets.appex/PrivacyInfo.xcprivacy']:
    assert (app / rel).exists(), f'missing {rel}'
for lang in ['ar', 'en', 'tr', 'fr', 'ur', 'id', 'ms']:
    for name in ['InfoPlist.strings', 'Localizable.strings']:
        f = app / f'{lang}.lproj' / name
        assert f.exists() and f.stat().st_size > 10, \
            f'missing/empty {lang}.lproj/{name}'
        # Xcode may compile .strings to a binary plist: accept
        # a non-empty plist dict or a text entry.
        try:
            assert plistlib.loads(f.read_bytes()), f'empty {f}'
        except Exception:
            assert b'=' in f.read_bytes(), f'no entries in {f}'
car = (app / 'Assets.car').read_bytes()
# Build 102 gates: real icon rendition + full mushaf counts
# (a compiling archive previously shipped without either).
assert (app / 'AppIcon60x60@2x.png').exists(), 'AppIcon60x60@2x missing'
import json as _json
_q = _json.loads((app / 'quran.json').read_bytes())
assert len(_q) == 114, len(_q)
assert sum(len(s.get('ayahs', s.get('verses', []))) for s in _q) == 6236
for i in range(1, 13):
    assert f'AltIcon{i}'.encode() in car, f'AltIcon{i} missing from Assets.car'
    assert (app / f'AltIconPreview{i}.png').exists(), f'preview {i} missing'
# Widget gallery hardening checks (build 102, BIG8):
winfo = plistlib.load(open(appex / 'Info.plist', 'rb'))
assert winfo.get('NSExtension', {}).get('NSExtensionPointIdentifier') == 'com.apple.widgetkit-extension', winfo.get('NSExtension')
assert winfo.get('CFBundleIdentifier') == 'com.dx.sakina.widgets', winfo.get('CFBundleIdentifier')
assert str(winfo.get('CFBundleVersion')) == "107", winfo.get('CFBundleVersion')
assert info.get('CFBundleIdentifier') == 'com.dx.sakina', info.get('CFBundleIdentifier')
assert info.get('LSRequiresIPhoneOS') is True, info.get('LSRequiresIPhoneOS')
assert winfo.get('LSRequiresIPhoneOS') is True, winfo.get('LSRequiresIPhoneOS')
exe = appex / winfo.get('CFBundleExecutable', 'SakinaWidgets')
assert exe.exists() and exe.stat().st_size > 100000, f'widget executable missing/small: {exe}'
binary = exe.read_bytes()
for kind in [b'SakinaPrayerWidget', b'SakinaVerseWidget', b'SakinaTasbeehWidget',
             b'SakinaWhiteDaysWidget', b'SakinaHijriWidget', b'SakinaAdhkarWidget',
             b'SakinaSalawatWidget', b'SakinaKhatmaWidget', b'SakinaDhikrWidget']:
    assert kind in binary, f'widget kind missing from appex binary: {kind}'
for lang in ['ar', 'en', 'tr', 'fr', 'ur', 'id', 'ms']:
    f = appex / f'{lang}.lproj' / 'InfoPlist.strings'
    assert f.exists() and f.stat().st_size > 10, f'missing widget {lang}.lproj'
print(f'widget verified: appex {exe.stat().st_size} bytes, 9 kinds, '
      f'point identifier, nested bundle id, build 102')
print(f'verified: build 107, appex + privacy manifests, quran.json, '
      f'12 alternate icons + previews, Assets.car {len(car) / 1048576:.2f} MB')
PY

# Build 99 (widget gallery): ad-hoc sign appex + app WITH
# their entitlements so the Mach-O carries the App Group
# declaration. AltStore/AltSign reads declared capabilities
# from that blob; with CODE_SIGNING_ALLOWED=NO alone it never
# provisions the group and extension registration can be
# dropped at resign time. The signer still re-signs with the
# user's team/profile on install.
codesign --force --sign - --entitlements sakina-ios/SakinaWidgets/SakinaWidgets.entitlements "$APP/PlugIns/SakinaWidgets.appex"
codesign --force --sign - --entitlements sakina-ios/Sakina/Sakina.entitlements "$APP"
codesign --verify --deep --strict "$APP" || echo "adhoc verify warning (non-fatal)"
mkdir -p Payload
cp -R "$APP" Payload/
zip -r Sakina-unsigned.ipa Payload
rm -rf Payload
ls -lh Sakina-unsigned.ipa
gh release create "ipa-$(date +%Y%m%d%H%M%S)" Sakina-unsigned.ipa --title "Sakina 4.0 IPA" --notes "Unsigned IPA (build 107). Sign with AltStore, SideStore, or Xcode before installing. Widget data sharing needs the signer to preserve the group.com.dx.sakina App Group entitlement in both the app and the widget extension; without it widgets use Cairo/Egyptian defaults."
