<h1 align="center">💧 Water Plant</h1>

<p align="center">
  <b>A Flutter water tracker where every glass you drink grows a leaf.</b><br>
  Eight glasses make the plant bloom. Skip a day and it wilts.
</p>

<p align="center">
  <img alt="Flutter 3.47" src="https://img.shields.io/badge/Flutter-3.47-02569B?logo=flutter&logoColor=white">
  <img alt="Dart 3.13" src="https://img.shields.io/badge/Dart-3.13-0175C2?logo=dart&logoColor=white">
  <img alt="Platforms: iOS and Android" src="https://img.shields.io/badge/Platforms-iOS%20%7C%20Android-378ADD">
  <img alt="No animation packages" src="https://img.shields.io/badge/Animation%20packages-none-639922">
</p>

<p align="center">
  <img src="docs/hero.png" alt="Water Plant screens: onboarding, a growing plant, the bloom, the Neon theme and the night sky" width="100%">
</p>

Water Plant is a small habit app and a showcase of what Flutter can draw and
animate on its own. The plant, the watering can, the sky and the water are
all painted in code with `CustomPainter` and two GLSL fragment shaders.
There are no image assets for the plants, no Lottie or Rive files, and no
animation packages.

## Demo

<p align="center">
  <img src="docs/demo.gif" alt="Demo: the watering can pours eight glasses, the plant grows a leaf each time, then blooms with flower confetti" width="270">
</p>

<p align="center">
  <a href="docs/demo.mp4">Watch the demo as a video (MP4, 2 MB)</a>
</p>

## Screenshots

| Splash | Onboarding | Empty pot | Pouring |
|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/01-splash.png" width="200" alt="Animated splash screen"> | <img src="docs/screenshots/02-onboarding.png" width="200" alt="Scroll-driven onboarding"> | <img src="docs/screenshots/03-empty.png" width="200" alt="Home screen with an empty pot"> | <img src="docs/screenshots/04-pouring.png" width="200" alt="Watering can pouring a glass"> |

| Growing | Bloom | Congratulations | Wilted |
|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/05-growing.png" width="200" alt="Plant with five leaves"> | <img src="docs/screenshots/06-bloom.png" width="200" alt="Bloom with flower confetti"> | <img src="docs/screenshots/07-congratulations.png" width="200" alt="Congratulations popup with share button"> | <img src="docs/screenshots/08-wilted.png" width="200" alt="Wilted plant after a skipped day"> |

| Neon theme | Paper theme | Night sky | Sunrise |
|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/09-theme-neon.png" width="200" alt="Neon theme"> | <img src="docs/screenshots/10-theme-paper.png" width="200" alt="Paper theme"> | <img src="docs/screenshots/11-night.png" width="200" alt="Night sky with moon and stars"> | <img src="docs/screenshots/12-sunrise.png" width="200" alt="Sunrise sky"> |

## Features

**Tracking**

- Tap the watering can to log a glass. It swings over, pours a stream of
  water, and a new leaf pops out.
- Eight glasses a day make the flower open, petal by petal, followed by a
  burst, flower confetti and a congratulations popup.
- Skip a day and the plant wilts: the leaves droop, lose their colour and
  one falls. A single glass revives it.
- Eight plants (Fern, Sunny, Rosie, Violet, Tula, Lily, Dahlia, Daisy),
  each with its own leaves, flower and pot, and its own glasses and streak.
- Streak badge, 7-day history drawn as glasses of water, best streak and
  total glasses.
- Undo for the day's glasses, and a replay of the day's growth.

**Motion and visuals**

- **Shader water.** A fragment shader draws the pool: rolling surface,
  depth, moving light, and ripples that spread from wherever you touch.
  The water rises with each glass and leans when you tilt the phone.
- **Liquid glass.** The stats panel is a backdrop shader that bends and
  softens what is behind it, with a light travelling around its rim.
- **Living sky.** The background follows the real time of day, from
  sunrise through daylight and sunset to a night sky with stars and a
  moon. Bubbles rise, showers pass, dew sits on the leaves in the morning
  and fireflies come out after dark.
- **Spring physics.** Drag the plant sideways and it bends, then springs
  back. Tap a leaf and it flicks and sheds a bead of water.
- **Gooey droplets.** Each glass sends a blob of water from the pot to the
  droplet it fills.
- **Visitors.** A butterfly lands on the open flower, a ladybird walks the
  rim of the pot, and the flower turns to follow your finger.
- **Transitions.** A wave of water carries you from onboarding to the home
  screen. The chosen plant flies from the garden into the pot. Onboarding
  is scroll-driven: the plant grows, blooms and wilts under your finger.
- **Themes.** Sky, Neon and Paper, with the new colours spreading out in a
  circle when you switch.
- **Glassy 3D buttons and droplets**, sound effects, haptics, and a calm
  mode that respects the system Reduce Motion setting.
- **Share card.** Share a picture of the bloom from the popup.

## How it is built

| Area | Approach |
|---|---|
| Plant, pot, watering can, visitors | One `CustomPainter` on a 200 × 190 logical canvas, driven by a per-frame pose |
| Animation | Explicit `AnimationController`s, curves, staggering and `SpringSimulation`; no animation packages |
| Water | GLSL fragment shader (`shaders/water.frag`) with a plain-canvas fallback |
| Liquid glass | GLSL backdrop shader (`shaders/glass.frag`) through `ImageFilter.shader`, with a blur fallback |
| Rules | A plain Dart class with the date injected, covered by 20 unit tests |
| Storage | `shared_preferences`, per plant |
| Sound, tilt, sharing | `audioplayers`, `sensors_plus`, `share_plus` |
| Fonts | Nunito and Fredoka, bundled (SIL Open Font License) |

## Getting started

You need Flutter 3.47 or newer (Dart 3.13).

```sh
git clone https://github.com/zainulabdn/water_plant.git
cd water_plant
flutter pub get
flutter run
```

Run the tests:

```sh
flutter test
```

The shaders need the Impeller renderer for the liquid glass panel, which is
the default on iOS. Where it is not available the panel falls back to a
frosted blur and the water falls back to canvas drawing.

## Project structure

```
lib/
  main.dart               app entry, theme, launch flow
  water_state.dart        the rules: glasses, streak, wilt, undo
  storage.dart            load and save, per plant
  plant_painter.dart      the plant, its eight styles, can and visitors
  living_background.dart  sky, weather, shader water, liquid glass panel
  motion_hub.dart         tilt, touches, themes, shader loading
  home_screen.dart        main screen and its animation controllers
  splash_screen.dart      animated splash
  onboarding_screen.dart  scroll-driven onboarding
  plant_picker.dart       the garden
  stats_sheet.dart        7-day history
  look_sheet.dart         themes, sound and motion
  congrats_dialog.dart    bloom popup and share card
  common.dart             buttons, routes, confetti
  sfx.dart                sound effects
shaders/
  water.frag              the pool of water
  glass.frag              the liquid glass panel
test/
  water_state_test.dart   unit tests for the rules
```

## Recording the screenshots

Debug builds read optional switches from a `dev.json` file in the app's
temporary folder. This is how the screenshots and the demo above were
captured on the iOS simulator:

```sh
C=$(xcrun simctl get_app_container booted com.example.waterPlant data)
echo '{"start":"home","hour":"10","look":"neon","demo":"1"}' > "$C/tmp/dev.json"
xcrun simctl launch booted com.example.waterPlant
```

`start` skips the splash and onboarding, `hour` fixes the time of day,
`look` and `plant` pick a theme and a plant, and `demo` waters the plant by
itself. Delete the file to return to a normal launch. Release builds ignore
it.

## Keywords

Flutter animation · Flutter motion graphics · Flutter UI showcase ·
CustomPainter · custom paint animation · fragment shader · GLSL · Impeller ·
water shader · ripple effect · liquid glass · glassmorphism · frosted glass ·
spring physics · micro-interactions · haptics · scroll-driven animation ·
page transition · onboarding animation · splash animation · confetti ·
day and night sky · themes · dark neon UI · 3D button · water tracker ·
hydration reminder · habit tracker · streak · plant growing app · gamified
habit · iOS · Android · Dart
