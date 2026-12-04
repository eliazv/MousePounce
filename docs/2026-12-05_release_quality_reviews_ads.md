# Second pass: rendering, native metadata, reviews and advertising
Branch: feat/slapcards-arcade-redesign.

## Changes committed
- Fixed the failing Flutter widget test: GamePanel is now Material, so ListTile switches and ink effects paint on the proper ancestor. Previous run 47445094282: analyze passed, 24 tests passed and 1 widget test failed. Run 47446822299 for the fix/native metadata commit passed analyze, tests and web build.
- Reduced allocations in pile rendering (direct last-four slice), added repaint isolation for cat/card, refined card arrival/collection and button curves, filtered reaction records under 80ms (does not affect valid gameplay). iOS high refresh option enabled; Android uses default renderer again (prior Impeller disable was a device-specific workaround, recheck Lenovo Chromebook).
- Audio commands and in-flight effects protected against rapid toggles/background; no awaited infinite music playback; local preferences serialized, validated and last deck selection saved.
- Store metadata is centralized in AppIdentity. Settings shows actual package version/build. No arbitrary version bump: the existing App Store release is newer than pubspec 1.0.0+2; use the next available version/build from App Store Connect and Play Console.
- iOS: SlapCards display name, IT/EN localizations, UIScene migration, FlutterImplicitEngineDelegate plugin registration, 15.0 deployment target and framework plist, bundled privacy manifest (local UserDefaults, no app-level tracking/collection), neutral launch screen. Flutter 3.50 documents iOS 15+; raising minimum excludes iOS 13/14. Android: correct app label, responsive orientation, removed obsolete splash metadata and global renderer override, dark launch background. Web: current flutter_bootstrap.js loader and PWA branding, no forced portrait. Existing bundle identifiers preserved. Native build and real device verification are still required.
- Review: native in_app_review, 3 completed matches (CPU or local), >=48 hours since first recorded use, >=90 days since last attempt. Trigger only after returning from result to home, regardless of outcome, not mid-match; store-controlled quota; manual Rate SlapCards opens store, not quota-limited prompt. No review gating by satisfaction, no incentives. Date attempt persisted (not proof of displayed dialog). Policy unit tests.
- Ads: only home footer and CPU result footer after tutorial and 3 completed matches, no banner on table/paused/settings/tutorial/practice/rules/local match result. Minimum actual slot width 320dp and screen height 600dp, hidden when reviewing/background or unfilled. No blank container, no interstitial or app-open ads. Ads provider injection allows the default app to be entirely ad-free and independent from proprietary SDKs.

## Optional AdMob adapter (not activated)
The repository is GPLv3 and retains an fdroid flavor; Google native ads SDK is proprietary. Verify license/distribution compatibility before building an advertising edition. No production app IDs or ad unit IDs were available; they are not fabricated. Base pubspec intentionally contains no google_mobile_ads dependency. The optional source and setup tool are provided under integrations/admob and tools; they have not been compiled or run with AdMob credentials. They should be tested on a separate store-only branch, never in the fdroid build.

After reviewing license and privacy obligations, create a local store-only branch, then:
```bash
python3 tools/configure_admob.py --ios-app-id 'YOUR_IOS_APP_ID' --android-app-id 'YOUR_ANDROID_APP_ID' --confirmed-license-and-privacy-review
flutter pub get
flutter run --flavor std -t lib/admob_main.dart
# iOS: flutter run -t lib/admob_main.dart
```
The script adds google_mobile_ads ^9.2.0, actual native IDs, delayed measurement and opt-in entry point. Debug uses Google's test banner units. Release remains disabled unless SLAPCARDS_ADS=true and a valid non-demo unit is supplied for the platform/placement:
```bash
flutter build appbundle --flavor std -t lib/admob_main.dart \
  --dart-define=SLAPCARDS_ADS=true \
  --dart-define=ADMOB_ANDROID_HOME=YOUR_HOME_UNIT \
  --dart-define=ADMOB_ANDROID_RESULT=YOUR_RESULT_UNIT
```
For iOS use flutter build ipa and ADMOB_IOS_HOME / ADMOB_IOS_RESULT. Configure UMP privacy messages, test devices, age/audience and country-specific choices in AdMob. Adapter requests consent info at launch (no ads if info/form fails), checks canRequestAds, initializes once per refresh, uses non-personalized banner requests, exposes privacy options when required. No ATT prompt is added; do not enable IDFA collection or IDFA message until appropriate disclosure/permission and legal verification. Review SDK privacy manifests, App Store privacy labels, SKAdNetwork IDs, Google Play Data safety, ad declaration, privacy policy and app-ads.txt before publication. Nonpersonalized does not remove consent obligations. If the audience includes children, evaluate Families/child-directed requirements before enabling ads. No test impressions should be generated in production. Keep ordinary main.dart entry point and SDK-free pubspec for F-Droid.

Placement rationale: avoid accidental taps during fast-paced card play; banner below content/actions with separator and spacing, never overlap or push controls during gameplay. Begin with two placements; track impressions and revenue per session plus retention and rematch rate; do not add interstitial until data justify it, and only at natural breaks with caps. Test rotation, no-fill, consent denial, airplane mode, ad open/close, review timing, small devices. Optional adapter does not provide production telemetry; use AdMob reporting.

## Verification to run
Latest code CI is independent of the optional AdMob template. Check Actions on this branch for exact commit/run. Native iOS build with modern Xcode, plist validation and physical high-refresh device; Android std debug/release signing and landscape/Chromebook renderer; package dependency lockfile regeneration and native plugin integration. Test Review prompt on supported device (TestFlight does not display native prompt), manual link. Do not claim measured frame-time without profile traces. No signed release or publication.

Sources checked: https://docs.flutter.dev/release/breaking-changes/uiscenedelegate ; https://docs.flutter.dev/reference/supported-platforms ; https://pub.dev/packages/in_app_review ; https://developers.google.com/admob/flutter/privacy ; https://developers.google.com/admob/flutter/banner ; https://developers.google.com/admob/flutter/quick-start ; https://support.google.com/admob/answer/6128877 ; https://support.google.com/admob/answer/6201362

## Flutter 3.50 compatibility pass
- Updated imports to standalone material_ui ^1.12.0, removed ambiguous legacy localization import, added MaterialUiCompatibilityBridge, migrated withOpacity and removed unused test import. Updated just_audio, package_info_plus and launcher icon tool. Minimum Flutter 3.50.0; dependencies still require a fresh resolution and CI confirmation.
- Android Gradle Plugin 9.3.1 / Gradle 9.5.0 / Kotlin 2.4.20 align with Flutter 3.50 template. Keep temporary legacy Kotlin and AGP DSL flags for third-party plugins; migrated compilerOptions, version from Flutter extension, removed obsolete R8/Jetifier flags and suppressed release lint, relocated MainActivity to matching namespace. fdroid legacy APK custom naming removed; use standard Flutter output. macOS minimum 12 and Linux title aligned. Native builds have not been verified. Review Play Core native library as well as Google Ads SDK before claiming F-Droid compliance.
- Added native CI checks for Android debug APK and iOS simulator, triggered by platform/dependency changes on the redesign branch and manually when workflow dispatch is available. Do not equate web build with native success. Sources: https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui ; https://docs.flutter.dev/release/breaking-changes/android-build-tool-minimum-versions ; https://flutter.dev/blog/whats-new-in-flutter-3-50

## CI evidence
Run [47447341729](https://github.com/eliazv/MousePounce/actions/runs/47447341729) passed package resolution, analyzer, Flutter tests, web build and all three plist parses for commit 1b493250. The subsequent Flutter 3.50/Gradle migration requires its own CI result; no native success is asserted.
