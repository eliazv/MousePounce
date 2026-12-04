# SlapCards — Straccia Camicia / Egyptian Rat Screw

A local reflex card game, against a cat CPU or a second player on the same device.
Built with Flutter; this branch includes an arcade redesign with programmatic card faces and vector cats.
Features: three difficulty levels, classic and quick decks, configurable rules, guided practice, pause/resume and local stats.

## Development

- Use Flutter 3.50+ (the standalone Material UI package and UIScene are used); Java 17+ for Android.
- Run `flutter pub get`, `dart format lib test`, `flutter analyze` and `flutter test`.
- Android debug: `flutter run --flavor std`. Release: provide a local, untracked `android/key.properties` with production signing; `flutter build appbundle --flavor std`.
- iOS: `flutter build ios --no-codesign` for a compile check; configure signing in Xcode for distribution.
- Web: `flutter build web`. Desktop support should be verified before distribution.

## Documentation

- [Design and code audit](docs/2026-12-04_audit_game_design_ux_codice.md)
- [Redesign implementation and verification](docs/2026-12-05_arcade_redesign.md)
- [Release quality, native configuration, reviews and optional ads](docs/2026-12-05_release_quality_reviews_ads.md)

## License and credits

Based on [Egyptian Mouse Pounce](https://github.com/dozingcat/MousePounce), GPLv3.
The source and license of this fork are available in this repository. Historical assets remain attributed in [assets/doc/about.md](assets/doc/about.md).
- Cats and paws by [AnnaliseArt on Pixabay](https://pixabay.com/illustrations/cats-hanging-cats-kitty-cat-paw-3611310/)
- Cat emojis from [Noto Emoji](https://github.com/googlefonts/noto-emoji/)
- Thought bubble and no symbol by OpenClipart-Vectors on Pixabay
- [Playing cards](https://totalnonsense.com/open-source-vector-playing-cards/), Chris Aguilar, LGPLv3.
- Original cat sounds by Boojie, Ginger, and Sauerkraut.

New card faces and mascots in `lib/arcade_theme.dart` are programmatic; no external asset purchase is required.
