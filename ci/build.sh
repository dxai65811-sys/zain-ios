#!/bin/bash
# Sakina unsigned-IPA build (build 94).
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
set -uo pipefail
if ! command -v xcodegen >/dev/null 2>&1; then
  curl -sL -o /tmp/xcodegen.zip https://github.com/yonaskolb/XcodeGen/releases/download/2.42.0/xcodegen.zip && unzip -q -o /tmp/xcodegen.zip -d /tmp/xcodegen-bin && export PATH="/tmp/xcodegen-bin/xcodegen/bin:$PATH" || brew install xcodegen || true
fi
xcodegen --version || true

# --- Consistency gates (fail before compiling, not after) ---
python3 - <<'PY' || { echo "CONSISTENCY CHECK FAILED - ABORT"; exit 1; }
import pathlib, re, collections, sys
proj = pathlib.Path('sakina-ios/project.yml').read_text()
assert 'CURRENT_PROJECT_VERSION: "94"' in proj, 'build number is not 94'
for f in ['sakina-ios/Sakina/Sakina.entitlements',
          'sakina-ios/SakinaWidgets/SakinaWidgets.entitlements']:
    assert 'group.com.dx.sakina' in pathlib.Path(f).read_text(), f
assert proj.count('group.com.dx.sakina') == 2, 'project.yml App Group entries'
l10n = pathlib.Path('sakina-ios/Sakina/L10n.swift').read_text()
ks = re.findall(r'^\s*"([A-Za-z0-9_]+)":\[', l10n, re.M)
dups = [k for k, c in collections.Counter(ks).items() if c > 1]
assert not dups, f'L10n duplicate keys: {dups}'
print(f'consistency ok: build 94, App Group in both entitlements, {len(ks)} L10n keys, no duplicates')
PY

# --- Icons ---
python3 - <<'PY'
import base64, json, pathlib
assets = pathlib.Path('sakina-ios/Sakina/Assets.xcassets')
def decode(src, dst):
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_bytes(base64.b64decode(pathlib.Path(src).read_text()))
decode('sakina-ios/ci/AppIcon-1024.png.b64',
       assets / 'AppIcon.appiconset/AppIcon-1024.png')
decode('sakina-ios/ci/AppIcon-dark-1024.png.b64',
       assets / 'AppIcon.appiconset/AppIcon-dark-1024.png')
for i in range(1, 13):
    data = base64.b64decode(
        pathlib.Path(f'sakina-ios/ci/AltIcon{i}.png.b64').read_text())
    d = assets / f'AltIcon{i}.appiconset'
    d.mkdir(parents=True, exist_ok=True)
    (d / f'AltIcon{i}-1024.png').write_bytes(data)
    # Loose preview copy (distinct name: no clash with actool's
    # AltIconN@2x/@3x output, no AltIcon1 vs AltIcon10 prefix mix-up)
    pathlib.Path(f'sakina-ios/Sakina4/AltIconPreview{i}.png').write_bytes(data)
# iPhone-only app (TARGETED_DEVICE_FAMILY=1): "universal" icon sets
# made actool emit dead iPad renditions for all 14 icons into
# Assets.car. Pin every appiconset to iphone; alternate icons are
# retained (ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES).
for contents in assets.glob('*.appiconset/Contents.json'):
    spec = json.loads(contents.read_text())
    for image in spec.get('images', []):
        image['idiom'] = 'iphone'
    contents.write_text(json.dumps(spec))
print('icons decoded; appiconsets pinned to iphone idiom')
PY
# Previews are ~110pt grid thumbnails: 192px is enough at @2x and
# close at @3x; was 256px stored 12 times.
for i in $(seq 1 12); do sips -z 192 192 "sakina-ios/Sakina4/AltIconPreview$i.png" >/dev/null 2>&1 || true; done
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
python3 - <<'PY'
import pathlib, re
for strings in pathlib.Path('sakina-ios/Sakina').glob('*.lproj/*.strings'):
    lines = []
    for line in strings.read_text().splitlines():
        m = re.match(r'\s*"?([A-Za-z][A-Za-z0-9_]*)"?\s*=\s*"(.*)";\s*$', line)
        if m:
            if strings.name == 'Localizable.strings' and \
                    m.group(1) == 'CFBundleDisplayName':
                continue  # belongs in InfoPlist.strings only
            lines.append(f'"{m.group(1)}" = "{m.group(2)}";')
        elif line.strip():
            lines.append(line)
    strings.write_text('\n'.join(lines) + '\n')
print('strings formalised')
PY

# .lproj folders must live inside the Sakina4 source folder:
# explicit Sakina/*.lproj source paths in project.yml were
# silently dropped by XcodeGen (build 94 verification).
cp -R sakina-ios/Sakina/*.lproj sakina-ios/Sakina4/
ls -lh sakina-ios/Sakina4/ sakina-ios/SakinaWidgets/
(cd sakina-ios && xcodegen generate && xcodebuild -project Sakina.xcodeproj -scheme Sakina -configuration Release SWIFT_OPTIMIZATION_LEVEL=-Osize SWIFT_COMPILATION_MODE=incremental -destination 'generic/platform=iOS' -archivePath build/Sakina.xcarchive archive CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO) > sakina-build.log 2>&1
STATUS=$?
tail -n 80 sakina-build.log
if [ "$STATUS" -ne 0 ]; then
  gh release create "log-$(date +%Y%m%d%H%M%S)-$RANDOM" sakina-build.log --title "Sakina build log" --notes "Build log" || true
  exit "$STATUS"
fi

# --- Verify the archive before packaging ---
APP=sakina-ios/build/Sakina.xcarchive/Products/Applications/Sakina.app
ls -R "$APP/PlugIns" || true
python3 - "$APP" <<'PY' || { echo "ARCHIVE VERIFICATION FAILED - ABORT"; ls -R "$APP" >> sakina-build.log 2>&1 || true; gh release create "log-$(date +%Y%m%d%H%M%S)-$RANDOM" sakina-build.log --title "Sakina build log" --notes "Archive verification failed" || true; exit 1; }
import pathlib, plistlib, sys
app = pathlib.Path(sys.argv[1])
appex = app / 'PlugIns/SakinaWidgets.appex'
assert appex.is_dir(), 'widget extension missing from archive'
info = plistlib.load(open(app / 'Info.plist', 'rb'))
assert str(info.get('CFBundleVersion')) == '94', info.get('CFBundleVersion')
assert 'processing' not in info.get('UIBackgroundModes', []), info.get('UIBackgroundModes')
for rel in ['quran.json', 'PrivacyInfo.xcprivacy',
            'PlugIns/SakinaWidgets.appex/PrivacyInfo.xcprivacy',
            'ar.lproj/InfoPlist.strings', 'en.lproj/InfoPlist.strings']:
    assert (app / rel).exists(), f'missing {rel}'
car = (app / 'Assets.car').read_bytes()
for i in range(1, 13):
    assert f'AltIcon{i}'.encode() in car, f'AltIcon{i} missing from Assets.car'
    assert (app / f'AltIconPreview{i}.png').exists(), f'preview {i} missing'
print(f'verified: build 94, appex + privacy manifests, quran.json, '
      f'12 alternate icons + previews, Assets.car {len(car) / 1048576:.2f} MB')
PY

mkdir -p Payload
cp -R "$APP" Payload/
zip -r Sakina-unsigned.ipa Payload
rm -rf Payload
ls -lh Sakina-unsigned.ipa
gh release create "ipa-$(date +%Y%m%d%H%M%S)" Sakina-unsigned.ipa --title "Sakina 4.0 IPA" --notes "Unsigned IPA (build 94). Sign with AltStore, SideStore, or Xcode before installing. Widget data sharing needs the signer to preserve the group.com.dx.sakina App Group entitlement in both the app and the widget extension; without it widgets use Cairo/Egyptian defaults."
