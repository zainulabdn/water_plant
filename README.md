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
- Animated splash and scroll-driven onboarding: the plant grows, blooms
  and wilts as you swipe.
- A living background: a sky that follows the time of day, bubbles,
  passing showers, fireflies, and shader-drawn water that rises with each
  glass and ripples where you touch it.
- Liquid glass panel, glassy 3D buttons and droplets.
- Three themes (Sky, Neon, Paper), sound effects, haptics and a calm mode.
- Share a picture of the bloom.

Everything is drawn with `CustomPainter`, two fragment shaders and
Flutter's built-in animation classes. There are no image assets for the
plants and no animation packages. Data is stored on the device with
`shared_preferences`; `audioplayers`, `sensors_plus` and `share_plus`
provide sound, tilt and sharing. Fonts are Nunito and Fredoka (OFL).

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
- `lib/living_background.dart`: sky, water, weather and the glass panel
- `lib/motion_hub.dart`: tilt, touches, themes and shader loading
- `lib/look_sheet.dart`, `lib/sfx.dart`: look-and-feel sheet and sounds
- `shaders/`: the water and liquid glass shaders
