# SlapCards — arcade redesign (implementation branch)

Branch: `feat/slapcards-arcade-redesign`, based on master commit `a89c52bcd2a96a4c829cb2f94e98392387965f96`. Original [audit](2026-12-04_audit_game_design_ux_codice.md).

## Implemented in source

- [x] New home, setup, 3 AI difficulties, configurable rules, local play and optional 26-card quick mode.
- [x] Dedicated match controller with cancellable timer, reveal/reaction phases, pause/resume and disposal; input validation for CPU/human, per-player penalties, exhausted hand resolution.
- [x] New neutral background, gradient green table, cohesive navy/cream/coral/gold palette, press/depth buttons, two independent local input zones.
- [x] Four original programmatic vector cats, variant markings, alert/happy/upset expressions, motion reacting to events; matching paw impact.
- [x] Synchronous programmatic card faces and back; last four non-penalty cards displayed with readable ranks, full pile count maintained; no raster decoding in live table.
- [x] Card arrival, slap impact and collection, count changes, feedback and penalty shake; no infinite background animations. Reduced-motion mode preserves logical reveal boundary; some secondary controls still need device accessibility QA.
- [x] Responsive portrait/landscape layout, keyboard bindings (space/S for player 1, K/L for player 2, Escape pause/resume), touch on pointer-down for slap and separate local controls.
- [x] Six interactive deterministic tutorial exercises, accessible from home and first game, visual rules examples; classic/doubles/custom presets and legacy preferences migration.
- [x] End screen with correct/incorrect slaps, best reaction and duration, rematch; local stats and CPU record, no network/analytics/ads added.
- [x] Optional reflex practice: 12 offline random double/sandwich/non-match exercises using classic domain validation, with correct decisions, median correct slap time and a local clean-drill record.
- [x] Audio initialization, playback intent, music toggle, background pause/dispose and haptic setting, uses existing place/tap/deck_redraw/win/lofi assets.
- [x] Italian/English app UI (inline translations with Flutter localizations), brand updated, source/credits and license links, release signing changed to production config for std flavor; old unused widgets and redundant dependencies removed, historical asset files preserved in repo.
- [x] New regression tests for card conservation, empty-hand cases, timers/disposal, simultaneous slaps, CPU penalties and UI flow; corrected an inconsistent existing sum-ten test fixture.

## Product decisions

- A classic match uses 52 cards; quick match randomizes a 26-card subset (duration improvement requires measurement). All difficulties available immediately. Classic defaults to pairs + sandwiches and one-card penalty. Prior custom rules migrate; sum-ten and sequence variants preserve existing engine semantics (ace does not count for sum-ten; sequence wraps).
- All card ranks are readable, two opposite corners and central rank/suit. No hint highlights valid slap during ordinary play. Tutorial does explain the combination. Cards remain face-down through a fixed logical reveal boundary.
- A match with both hands empty resolves to existing challenge owner if applicable, otherwise last actor, after allowing a slap opportunity. This explicitly handles an undefined edge case in the old engine. A player with zero cards can still slap if otherwise eligible.
- No new third-party graphics, engine or animation packages. Mascots and cards are Flutter drawing/layout code, not generated external assets. Old source assets and attribution retained. New UI does not use photos/old bubble art.
- Separate UI strings with inline IT/EN translations for this release; moving to ARB and gen_l10n is a later maintainability refinement. Settings apply to next game, audio/haptics apply immediately.
- No auto-playing cat spectator mode in home. No online multiplayer or monetization features. No changes to published App Store/Play Store listings.

## Verification status — not release-ready until tested

The source has been reviewed statically and committed, but Flutter/Dart SDK is not available in the execution environment and network access to clone the repository is unavailable. No `flutter pub get`, formatter, analyzer, Flutter test, release build, screenshot or device profile was run here. The lockfile still needs regeneration for the dependency changes. Static review is not evidence that the app compiles or that the tests pass.

Run locally:
```sh
flutter pub get
dart format lib test
flutter analyze
flutter test
flutter run --flavor std
flutter build web
# macOS with Xcode:
flutter build ios --no-codesign
# Android production signing configured:
flutter build appbundle --flavor std
```

Check on real devices: 320px portrait, typical phone, landscape, iPad, local multitouch; text scale, screen-reader focus, keyboard, reduced motion; audio interruption and repeat mute, pause during every phase; full-deck and quick match on all difficulties; long match memory and timing, reaction fairness and animation feel at 60/120Hz. Validate colors, card readability and layout visually. If Android std release keys are absent, supply local key.properties; never commit signing keys. Validate App Store privacy statements, licenses and distribution compliance for GPLv3 and legacy audio assets. Rebuild store screenshots after testing. Re-evaluate balance and quick match duration after playtest.

## Deferred / partial from original audit

- No device-based profiling or golden screenshots yet; no measured latency or frame-time claims.
- The tutorial is a guided exercise; separate scored reflex practice is implemented. Cosmetics/progression beyond cat choice, persistent mid-match save/resume, detailed analytics, ARB extraction and store updates remain follow-up work.
- No signed release or publication, no merge into master. Store screenshots/icon assets unchanged; the in-app home and mascots were redesigned. The iOS/Android native toolchain changes are limited to Android release signing; validate SDK migrations separately.
