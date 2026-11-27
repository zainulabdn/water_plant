# Water Plant

A small Flutter app that turns drinking water into growing a plant. Each
glass you log grows a leaf, eight glasses make the plant bloom, and
skipping a day makes it wilt.

## Features

- Tap the watering can to log a glass: it swings over, pours, and a new
  leaf pops out.
- Eight plants to choose from, each with its own leaves, flower and pot.
  Every plant keeps its own glasses and streak.
- Bloom celebration with flower rain and a congratulations popup.
- Wilting after a skipped day, revived by one glass.
- 7-day history, best streak and total glasses.
- Undo for the day's glasses.
- Animated splash and onboarding.

Everything is drawn with `CustomPainter` and Flutter's built-in animation
classes. There are no image assets for the plants and no animation
packages. Data is stored on the device with `shared_preferences`.

## Run

```
flutter pub get
flutter run
```

## Test

```
flutter analyze
flutter test
```

## Structure

- `lib/water_state.dart`: the rules (plain Dart, unit tested)
- `lib/storage.dart`: load and save
- `lib/plant_painter.dart`: the plant, its styles and the watering can
- `lib/home_screen.dart`: main screen and animation controllers
- `lib/splash_screen.dart`, `lib/onboarding_screen.dart`: launch flow
- `lib/stats_sheet.dart`, `lib/plant_picker.dart`, `lib/congrats_dialog.dart`: sheets and popup
- `lib/common.dart`: shared widgets and motion helpers
