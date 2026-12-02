# My Fridge

An iOS app where the whole interface is a fridge. Drag the door open by its handle, tap a food, and scrub through the next eight days to watch it ripen, peak and go off.

<p align="center">
  <img src="docs/closed.jpg" width="250" alt="The closed fridge, with magnets and an 'Eat this week' note on the door">
  <img src="docs/open.jpg" width="250" alt="The fridge open, with food on the shelves and in the door bins">
  <img src="docs/sheet.jpg" width="250" alt="An avocado's sheet, three days ahead on the ruler: 'Perfect, best day to eat it'">
</p>

## Credit

This is a Flutter recreation of [this design](https://fridge-mu-nine.vercel.app/) by [@Wuraoladesigns](https://x.com/Wuraoladesigns).

- The food and fridge artwork in `assets/img/` and `assets/stages/` belongs to its creator.
- The typeface is [Inter](https://rsms.me/inter/) by Rasmus Andersson, under the SIL Open Font License.

## Features

- **The door.**
  - Drag the handle and the door follows your finger, rubber-banding past its stops.
  - Throw it and it springs open or shut. A tap swings it too.
  - On first launch the handle wiggles to show that it moves.
- **Food.** Tap any food on a shelf and it flies off the shelf into a sheet.
- **The day ruler.** Drag it and the photo cross-fades through five ageing stages. The label and tip update as you go, and you feel a haptic tick on the food's best day.
- **Crisper drawers.** Tap one to pull it out and reach the food inside.
- **Remind me.** Confirms with a toast. There are no real notifications.

## Running it

You need Flutter 3.44 (Dart 3.12) and Xcode with an iOS simulator. The app is built for iPhone and is portrait only.

```bash
flutter pub get
flutter run
```

```bash
flutter test      # unit tests for the ageing maths and catalog, widget tests for the main flows
flutter analyze   # strict-casts, strict-inference, strict-raw-types
```

## Project layout

```
lib/
├── main.dart                   App entry: portrait lock, status bar style
└── fridge/
    ├── fridge_screen.dart      Owns what spans the scene: door, open drawer, sheet, flight
    ├── design.dart             The design grid, palette, easing curves and type
    ├── model/                  Plain Dart, no Flutter imports
    │   ├── food.dart           Food, tags, shadows and sprite geometry
    │   ├── catalog.dart        What's in the fridge and in the door bins
    │   └── ageing.dart         Which picture, which words, which day
    ├── scene/                  The fridge itself
    │   ├── door.dart           The 3D door, plane by plane
    │   ├── door_controller.dart  Drag, spring and tween physics for the door
    │   ├── fridge_body.dart    Cabinet, shelves, drawers and lighting
    │   └── food_item.dart      A tappable food and its tag
    ├── sheet/                  Everything after a food is tapped
    │   ├── food_sheet.dart
    │   ├── day_ruler.dart
    │   └── food_flyer.dart
    └── widgets/
        ├── primitives.dart     Glow, fading image, stage stack, drop shadow
        └── overlays.dart       Top bar, hint pill, toast
```

The app's only state is what's on screen, so it uses plain `StatefulWidget`s and one `ChangeNotifier` (the door) rather than a state-management package. The one dependency is `shared_preferences`, which remembers that the first-launch wiggle has played.

## How it works

### One design grid, scaled to fit

The scene is designed on a fixed 388 × 820 grid, and every position and size in the code is in those units. It's laid out once at that size, and a `FittedBox` scales it to the phone.

`DesignCanvas.fit` keeps the scale uniform and grows the canvas along the phone's longer axis, so a taller phone gets more background, not a stretched fridge. The one catch is pointer input: the door's drag works in global coordinates, so it divides by the scale to get back to design units.

### A 3D door from flat planes

Flutter's `Transform` flattens its child into its own plane, so nesting 3D transforms doesn't build a 3D scene. Instead, `door.dart` builds each plane's full `Matrix4` itself:

- The planes are the front, the edge, the inner liner, every bin wall and every item standing in a bin.
- Each matrix composes from the fridge's perspective down.
- Each plane is drawn straight onto the canvas.

To choose between the front and the inside, the code projects the front's four corners onto the screen and checks which way they wind (the shoelace formula). Clockwise means the front is facing you.

### Physics

- **The door** (`DoorController`):
  - It turns 0.44° per unit dragged, at 0.3× past its stops.
  - Let go and a `SpringSimulation` (mass 1, stiffness 70, damping 16) carries the throw toward the end it's heading for.
  - A tap uses an eased tween instead.
  - The controller is a `ChangeNotifier`, so each animation frame rebuilds only what depends on the door: the fridge and the hint pill.
- **The day ruler** follows a spring tuned per 60 Hz frame. Stepping it once per display frame would make it twice as fast on a 120 Hz ProMotion iPhone. So the ruler drives its spring from a `Ticker` at a fixed 60 Hz step, with an accumulator, and feels the same on any display.

### Ageing

Each food has five photos, from fresh to too far gone. `ageing.dart` is a handful of pure, unit-tested functions.

- **The stage.** It is `(age + daysAhead) / 2`, clamped to 0–4.
- **The fade.** Between two stages, the next image fades in over the first half, then the current one fades out beneath it. A plain 50/50 cross-fade lets the background show through both images mid-way, and the food looks ghostly.
- **The words.** The label and tip round to the nearest whole day, so the text changes half a day before the picture finishes fading.

### The food's flight

The sheet doesn't open in place: the food flies from its shelf into it and back. Its start point comes from measuring the food's art through every transform up to the canvas (`RenderBox.getTransformTo`), because a pulled-out drawer is scaled up and the food's own layout no longer matches where it is on screen.

## Things that needed working around

- **Fading images that wouldn't repaint.** Giving `Image` a new `AlwaysStoppedAnimation` opacity each frame didn't repaint it, and the ruler's cross-fade froze. Images now fade by modulating with translucent white (`color` + `BlendMode.modulate`), which takes effect when the image is painted.
- **Effects built by hand.**
  - A drop shadow that follows the image's outline is a blurred, tinted copy of the image underneath it.
  - An elliptical glow is a circular gradient stretched by a `FittedBox`.
  - The grey door photo is a single `ColorFilter.matrix`.
- **Touching a door that has swung outside its box.** A widget only gets touches inside its parent's bounds, and the open door hangs well past the fridge. So the door layer covers the whole canvas and places its planes itself. Otherwise the open door could never be dragged shut.
- **A race between the door and a flying food.** A quick swipe right after tapping a food could close the door behind the sheet, because the scrim ignored touches until it had faded in. It now takes every touch from the moment a food leaves the shelf. A widget test covers this.
- **Accessibility.**
  - The door, foods, drawers, ruler and buttons all have semantics labels, which also lets the widget tests find things the way a user would: `find.bySemanticsLabel('Open fridge')`.
  - With Reduce Motion on, the door jumps instead of swinging.
- **Tests that lay out like the device.** Flutter's test font draws every glyph as a square. `test/flutter_test_config.dart` loads Inter instead, so the widget tests see the same text sizes as the phone.
