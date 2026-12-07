# Leafmood: plant watering with moods

Every plant gets a face that changes with its watering schedule: happy,
content, thirsty soon, thirsty, wilting. Offline, private, no account.

| Garden | Personalities | Growth | Vacation | Dark mode |
|:---:|:---:|:---:|:---:|:---:|
| <img src="design/raw_screens/01_home.png" width="160"> | <img src="design/raw_screens/02_personality.png" width="160"> | <img src="design/raw_screens/03_growth.png" width="160"> | <img src="design/raw_screens/06_vacation.png" width="160"> | <img src="design/raw_screens/08_dark.png" width="160"> |

## Features
- **Personalities:** 6 voices (cheerful, dramatic, grumpy, poet, shy, chill) used in speech bubbles and reminders
- **Growth & wardrobe:** care points grow plants from sprout to blooming and unlock 5 cosmetic accessories
- **Smart schedule:** suggests better intervals from real watering patterns; optional seasonal adjustment
- **Vacation mode:** who needs a sitter, shareable care sheet, reminders paused while away
- Garden home with an overall "garden mood", room filters and one-tap watering
- "Water all" for every thirsty plant, with Undo
- Plant page: animated character, falling-drops animation, snooze ("soil still damp"), history
- 6 plant types × 8 pot colours, all drawn in code (`lib/widgets/plant_art.dart`)
- Daily summary reminder at a chosen time (inexact scheduling, no exact-alarm permission)
- Insights: garden happiness, care streak, on-time rate, weekly chart
- Light/dark theme, privacy policy, licences, delete all data

## Open in Android Studio
Open this folder, run `flutter pub get`, choose a device and press Run.

## Structure
```
lib/core/       dates, mood rules, reminders, theme
lib/models/     Plant, Watering, AppSettings
lib/state/      AppState (SharedPreferences, local only)
lib/screens/    onboarding, home, plant, form, insights, settings, info
lib/widgets/    plant_art (character painter), common
design/         artwork, make_icons.py, make_screenshots.py, store_screens_test.dart
docs/           privacy-policy.html
```

## Release
- Upload key: `android/app/upload-keystore.jks`, settings in `android/key.properties`
  (alias and passwords: `leafmood`). Both are git-ignored. Back up the `.jks`.
- Application ID: `com.leafmood.app` (permanent once published).
- Build: `flutter build appbundle --release`
- Bump `version:` in `pubspec.yaml` (e.g. `1.0.1+2`) for every update.

## Store graphics
- Icons + feature graphic: `python design/make_icons.py . "<store folder>"` (needs Pillow)
- Screenshots: `flutter test --update-goldens design/store_screens_test.dart`, then
  `python design/make_screenshots.py design/raw_screens "<store folder>/screenshots"`

Store listing, graphics and the Play Console guide are in
`~/Documents/Leafmood Play Store`.

## Tests

```bash
flutter test
```
25 tests cover mood calculation, smart scheduling, vacation mode and the main app flows.

## Author

**Sufyan Hashmi**, Senior Flutter & Android Developer · [LinkedIn](https://www.linkedin.com/in/sufyan-hashmi08/)
