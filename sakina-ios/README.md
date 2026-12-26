# Sakina (سكينة) — build notes

Native SwiftUI app (`Sakina4/`) + WidgetKit extension (`SakinaWidgets/`),
generated with XcodeGen from `project.yml`. iOS 17+, bundle `com.dx.sakina`,
App Group `group.com.dx.sakina` (app + widget entitlements in
`Sakina/Sakina.entitlements` and `SakinaWidgets/SakinaWidgets.entitlements`,
kept identical to the `entitlements.properties` in `project.yml`).

## Building

The canonical build is `ci/build.sh` at the repository root (GitHub Actions,
unsigned archive, IPA published as a release asset). It performs the code
generation steps the source tree does not carry as committed files:

1. Decodes base64 icon art from `sakina-ios/ci/*.png.b64` into the asset
   catalog (app icon light/dark, `AltIcon1...12.appiconset`, 256px loose
   `AltIconPreviewN.png` thumbnails in `Sakina4/`).
2. Copies shared sources into both targets: `Sakina/L10n.swift`,
   `Sakina/quran.json` (from `noor-ios/Noor/quran.json`), the `*.lproj`
   folders, `Shared/PrayerCalculator.swift`, and the shared part of
   `Shared/PrayerModels.swift` (everything above the shared-settings-keys
   marker) into `Sakina4/` and `SakinaWidgets/`.
3. Runs `xcodegen generate` in `sakina-ios/`, then archives unsigned
   (`CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO`), packages
   `Payload/Sakina.app` as `Sakina-unsigned.ipa`.

To build locally, run `bash ci/build.sh` from the repository root on a Mac
with Xcode; the `gh release create` steps at the end can be ignored locally.
The IPA is unsigned: sign with AltStore, SideStore, or Xcode before
installing, and make sure the signer preserves the App Group entitlement or
widget data sharing will silently stop.
