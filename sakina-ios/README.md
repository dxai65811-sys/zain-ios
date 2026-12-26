# Sakina (سكينة) — build notes

Native SwiftUI app (`Sakina4/`) + WidgetKit extension (`SakinaWidgets/`),
generated with XcodeGen from `project.yml`. iOS 17+, bundle `com.dx.sakina`,
App Group `group.com.dx.sakina` (app + widget entitlements in
`Sakina/Sakina.entitlements` and `SakinaWidgets/SakinaWidgets.entitlements`,
kept identical to the `entitlements.properties` in `project.yml`).

## Building

The canonical build is `ci/build.sh` at the repository root (GitHub Actions,
unsigned archive, IPA published as a release asset).

Since build 95 the source tree is self-contained for a plain XcodeGen
build: app/widget `Info.plist` files are committed (mirroring the
`info.properties` in `project.yml`, incl. the widget extension's
`NSExtensionPointIdentifier: com.apple.widgetkit-extension` and
`CFBundlePackageType: XPC!`), the widget L10n subset is committed at
`SakinaWidgets/L10n.swift` (generated from `Sakina/L10n.swift`, only the
38 keys the widgets use), the `*.lproj` folders live in both `Sakina4/`
and `SakinaWidgets/`, and the decoded icon art (app icon light/dark,
`AltIcon1...12.appiconset` — all `idiom: universal` — plus 256px
`Sakina4/AltIconPreviewN.png` thumbnails) is in the tree. Shared sources
are referenced in place from `project.yml` (`Sakina/L10n.swift`,
`Sakina/quran.json`, `../Shared/PrayerCalculator.swift`,
`../Shared/PrayerModels.swift`).

What CI still owns / must keep in sync:

1. If `ci/build.sh` regenerates the widget L10n subset or re-decodes
   icon art, it must write the SAME paths above (overwrite in place);
   generating a second L10n file would duplicate the `L10n` type.
2. `IntroLight`/`IntroDark` imagesets are empty in the tree and unused
   by the code; `ci/adhan-tone.wav.b64` is likewise unreferenced. CI
   may keep or drop those steps.
3. Runs `xcodegen generate` in `sakina-ios/`, then archives unsigned
   (`CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO`), packages
   `Payload/Sakina.app` as `Sakina-unsigned.ipa`.

To build locally, run `bash ci/build.sh` from the repository root on a Mac
with Xcode; the `gh release create` steps at the end can be ignored locally.
The IPA is unsigned: sign with AltStore, SideStore, or Xcode before
installing, and make sure the signer preserves the App Group entitlement or
widget data sharing will silently stop.
