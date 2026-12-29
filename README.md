# Zelraria

An action platformer with mining, crafting and boss fights. You play a young
Tinkerer-Hero who must re-forge the Aether Core. It runs on iPhone, iPad, Mac
(Mac Catalyst) and Android.

The game runs in landscape and saves your progress on the device.

## What it is

The sky shattered. Four Acts of islands fell apart, and the Void Rift opened
under them. You mine ore, forge better Pick-Blades, meet five villagers, learn
Resonance skills and fight a guardian at the end of each Act.

The game is written in Swift with SpriteKit for the world and SwiftUI for the
menus and HUD. It has no network code and no ads. All progress is saved on the
device.

## Features

- **21 expeditions.** 20 story levels over four Acts, plus the secret
  Blueprint Grid.
- **Four Acts**, each with its own colour, enemies and lore: The Overgrown
  Surface, The Scorched Depths, The Shattered Skies, The Void Rift.
- **Mining and crafting.** Mine ore veins, carry a satchel with a grid
  inventory, and forge Pick-Blades of higher tiers.
- **Guardian boss fights** with telegraph rings, so every hit can be read
  before it lands.
- **Resonance skill tree.** Spend points on attack speed, critical chance and
  more.
- **Five villagers with quests.** Orin, Lyra, Bram, Tink and Vesper give
  rewards, heart containers and relics.
- **Five relics** that change play: Grapple Vine (dash), Boomerang of Echoes,
  Goggles of Sight, Blast Bombs and Aether Hook.
- **20 trophies**, two of them secret.
- **Story overlays:** cutscenes, villager dialogue, level clear and ending.
- **Three control schemes:** on-screen touch buttons, a game controller, and
  the keyboard on Mac.
- **Re-bindable controls** for touch slots and controller buttons.
- **Avatar editor** for face, skin, hair and tunic colours.
- **Settings:** screen shake on or off, vibration on or off, audio and music
  volume.
- **Save data** with best score, best depth and level progress.

## Requirements

| To play | To build |
| --- | --- |
| iPhone, iPad, Mac or Android phone | macOS with Xcode 15 or later |
| iOS 16.0 or later | Xcode command line tools |
| macOS 13 or later (Catalyst) | Apple Silicon or Intel Mac |
| Android 8.0 (API 26) or later | Android Studio for the APK |

The Xcode project does not use Swift Package Manager, CocoaPods or any other
dependency. It builds with the system frameworks only.

## Download

Go to the [Releases](../../releases) page. Each release has notes that say
what changed and which version to use.

The repository does not store built apps. Build them from source with the
commands below.

## Build

Open the folder that holds `Zelraria.xcodeproj` first:

```sh
cd ZelrariaProject
```

### Mac (Mac Catalyst)

```sh
xcodebuild \
  -project Zelraria.xcodeproj \
  -scheme Zelraria \
  -destination 'platform=macOS,variant=Mac Catalyst' \
  -derivedDataPath build-mac \
  build
```

Then open the app:

```sh
open build-mac/Build/Products/Debug-maccatalyst/Zelraria.app
```

If macOS blocks the app, sign it for local use:

```sh
codesign --force --deep --sign - \
  build-mac/Build/Products/Debug-maccatalyst/Zelraria.app
```

### iPhone and iPad (device)

Build without signing first, to check that the code compiles:

```sh
xcodebuild \
  -project Zelraria.xcodeproj \
  -scheme Zelraria \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=NO \
  build
```

To install on your own device, set your Apple Developer team and let Xcode
sign it:

```sh
xcodebuild \
  -project Zelraria.xcodeproj \
  -scheme Zelraria \
  -destination 'generic/platform=iOS' \
  DEVELOPMENT_TEAM=<YOUR_TEAM_ID> \
  -allowProvisioningUpdates \
  build
```

You can also open the project in Xcode, pick your team under **Signing &
Capabilities**, and press Run:

```sh
open Zelraria.xcodeproj
```

### iPhone Simulator

```sh
xcodebuild \
  -project Zelraria.xcodeproj \
  -scheme Zelraria \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -derivedDataPath build-ios \
  build
```

Install and start it in the simulator:

```sh
xcrun simctl boot "iPhone 16"
open -a Simulator
xcrun simctl install booted build-ios/Build/Products/Debug-iphonesimulator/Zelraria.app
xcrun simctl launch booted com.zelraria.game
```

### Android

```sh
cd android
./gradlew assembleDebug
```

The APK lands in `android/app/build/outputs/apk/debug/app-debug.apk`.

## Controls

| Action | Touch | Controller | Mac keyboard |
| --- | --- | --- | --- |
| Move | Left stick | Left stick | A / D or arrows |
| Jump | JUMP button | A / Cross | Space, W or Up |
| Strike | STRIKE button | X / Square | J or Z |
| Mine | MINE button | Y / Triangle | K or X |
| Dash | DASH button (after Grapple Vine) | B / Circle | Shift |
| Next relic | Relic button | LT / L2 | R |
| Hotbar | Tap a slot | LB / RB | Q / E or Tab |
| Satchel menu | Bag button | Menu button | Escape |
| How to play | Title button | Menu button | H |

You can change the touch buttons and the controller buttons in **Settings**.
The Mac keys are fixed.

## Troubleshooting

### `xcodebuild: error: Unable to find a destination matching the provided destination specifier`

List the names and OS versions that this Mac can use:

```sh
xcodebuild -project Zelraria.xcodeproj -scheme Zelraria -showdestinations
```

Then copy one line from the list into `-destination`. Write the OS version
too, for example `platform=iOS Simulator,name=iPhone 16,OS=18.5`.

### `error: Signing for "Zelraria" requires a development team`

Add `DEVELOPMENT_TEAM=<YOUR_TEAM_ID>` to the command. For a build test only,
add `CODE_SIGNING_ALLOWED=NO`.

### The Mac app opens and then closes, or shows no window

Sign the app for local use, then open it again:

```sh
codesign --force --deep --sign - build-mac/Build/Products/Debug-maccatalyst/Zelraria.app
open build-mac/Build/Products/Debug-maccatalyst/Zelraria.app
```

`open` can fail with error `-54` when the app has no signature. If the screen
is locked, the app cannot show a window.

### The Simulator does not start the app

`simctl launch` can fail with `FBSOpenApplicationServiceErrorDomain code=5`.
This means the Simulator system shell (SpringBoard) stopped. Restart the
Simulator app, or start a fresh device:

```sh
killall Simulator
xcrun simctl shutdown all
xcrun simctl erase "iPhone 16"
xcrun simctl boot "iPhone 16"
```

### No sound

Check the volume in **Settings** inside the game, then check that the phone
is not in silent mode. Sound starts when the game starts.

### The game is too hard or the screen shake is too much

Open **Settings**. You can turn screen shake and vibration off. Difficulty is
saved per profile.

### Builds take a long time

Use `-derivedDataPath build-<name>` as shown above. Then the build cache stays
inside the project folder and you can delete it with one command when you need
space.

## Credits

- Game design, code and art: Kyano.
- Built with Swift, SwiftUI and SpriteKit from Apple.
- The Android version uses Kotlin and Jetpack Compose.
- All art is drawn in code with `SKShapeNode` and generated textures. No
  third-party assets are used.

## Changelog

### 1.0.0 — first release

- Four Acts and 21 expeditions, with guardian boss fights.
- Mining, satchel inventory and Pick-Blade crafting.
- Resonance skill tree, five relics and 20 trophies.
- Five villagers, their quests and the story overlays.
- Touch, controller and keyboard controls, with settings to re-bind them.
- Avatar editor and save data.
- Mac Catalyst, iPhone, iPad and Android builds.
