<div align="center">

<img src="docs/branding/repouset/png/simbolo-1024.png" width="96" alt="Repouset symbol: an orange ring split into four sets, one still to do, around a weight plate">

# Repouset

**A rest timer and set counter for Wear OS and Android phones that you drive with one tap per set, without looking at your wrist.**

<sub>The name mixes <i>repouso</i> (Portuguese for rest) and <i>set</i>. Formerly Gym Helper.</sub>

[![CI](https://img.shields.io/github/actions/workflow/status/LeonardoSola/gym-helper/ci.yml?branch=main&style=for-the-badge&labelColor=000000&label=CI&logo=githubactions&logoColor=white)](https://github.com/LeonardoSola/gym-helper/actions/workflows/ci.yml)
[![Flutter](https://img.shields.io/badge/Flutter-3.50%2B-FF6B1A?style=for-the-badge&labelColor=000000&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.13%2B-FF6B1A?style=for-the-badge&labelColor=000000&logo=dart&logoColor=white)](https://dart.dev)
[![Wear OS](https://img.shields.io/badge/Wear%20OS-standalone-FF6B1A?style=for-the-badge&labelColor=000000&logo=wearos&logoColor=white)](https://wearos.google.com)
[![Android](https://img.shields.io/badge/Android-phones-FF6B1A?style=for-the-badge&labelColor=000000&logo=android&logoColor=white)](https://www.android.com)
[![License: MIT](https://img.shields.io/badge/license-MIT-A99C94?style=for-the-badge&labelColor=000000)](LICENSE)

<br>

<table>
  <tr>
    <td align="center" width="20%">
      <img src="docs/screenshots/watch-home.png" width="150" alt="Watch home: 45 s, 1:00 and 1:30 presets with the last used one highlighted, and a custom option"><br>
      <sub><b>Pick a rest</b><br>last one highlighted</sub>
    </td>
    <td align="center" width="20%">
      <img src="docs/screenshots/watch-set.png" width="150" alt="Watch during a set: SÉRIE 3 in orange, set timer at 42 and two set marks done"><br>
      <sub><b>SÉRIE 3</b><br>set timer counts up</sub>
    </td>
    <td align="center" width="20%">
      <img src="docs/screenshots/watch-rest.png" width="150" alt="Watch during rest: DESCANSO with a 1:12 countdown and a ring along the edge"><br>
      <sub><b>DESCANSO</b><br>countdown and edge ring</sub>
    </td>
    <td align="center" width="20%">
      <img src="docs/screenshots/watch-ready.png" width="150" alt="Watch when rest is over: full orange screen saying MAIS UMA, +4"><br>
      <sub><b>MAIS UMA</b><br>full orange screen</sub>
    </td>
    <td align="center" width="20%">
      <img src="docs/screenshots/watch-picker.png" width="150" alt="Custom rest picker: one wheel showing 1:00"><br>
      <sub><b>Custom rest</b><br>10 s to 5:00, crown too</sub>
    </td>
  </tr>
  <tr>
    <td align="center">
      <img src="docs/screenshots/phone-home.png" width="130" alt="Phone home: title Quanto de descanso?, four preset cards and an Outro tempo button"><br>
      <sub><b>Phone home</b><br>four presets</sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/phone-set.png" width="130" alt="Phone during a set: big 42 timer, set marks and a bottom bar with Desfazer, Automático and Próximo exercício"><br>
      <sub><b>Set</b><br>labelled bottom bar</sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/phone-rest.png" width="130" alt="Phone during rest: 1:12 countdown inside a large ring"><br>
      <sub><b>Rest</b><br>countdown in a ring</sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/phone-ready.png" width="130" alt="Phone when rest is over: full orange screen saying MAIS UMA"><br>
      <sub><b>Ready</b><br>full orange screen</sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/phone-end.png" width="130" alt="End of session dialog: Encerrar o treino? with 3 séries, 1 exercício, 22 min"><br>
      <sub><b>End</b><br>summary before leaving</sub>
    </td>
  </tr>
</table>

</div>

## Contents

- [Features](#features)
- [How a session works](#how-a-session-works)
- [Design decisions](#design-decisions)
- [Getting started](#getting-started)
- [Publishing on Google Play](#publishing-on-google-play)
- [Architecture](#architecture)
- [Testing](#testing)
- [Continuous integration](#continuous-integration)
- [Known limitations](#known-limitations)
- [Privacy](#privacy)
- [License](#license)

## Features

- **One-tap flow.** The whole screen is the button: tap when you finish a set to start resting, and tap again to start the next one.
- **Watch and phone.** A round-watch layout for Wear OS and a separate phone layout with a big timer and a labelled bottom bar.
- **Rest presets.** 45 s, 1:00 and 1:30 on the watch, plus 2:00 on the phone. The preset used last is highlighted.
- **Any rest from 10 s to 5:00** in 5 second steps on a single wheel, which opens at the last rest used. On a watch the **crown or rotating bezel** turns the wheel.
- **Remembers you.** The last rest time and the auto-restart setting survive closing the app.
- **Alert in the background.** If the app leaves the screen during a rest, the phone or watch still vibrates and shows a notification when the rest ends.
- **Readable mid-set.** "SÉRIE 3" says which set you are on, set marks show how many are done, and big Outfit digits with tabular figures do not jitter.
- **Next exercise.** Resets the sets and moves to the next exercise, shown as "exerc. 2".
- **Auto-restart.** Optionally start the next set the moment rest ends, which suits circuits.
- **Undo.** Reverts the last tap completely, including the phase and the original timer, with up to 100 steps of history.
- **Safe exit.** Leaving a started session asks first and shows a summary: sets, exercises and minutes.
- **Screen stays on** for the whole session, and goes back to normal when you leave it.
- **Portuguese interface**, with every control labelled for TalkBack.
- **Private.** Works fully offline, with no accounts, ads, analytics or network access.

## How a session works

Pick a rest time on the home screen and the session screen opens in an idle state that shows the chosen rest and a play icon. From then on, the centre of the screen is one big button whose meaning depends on the phase.

| Phase | Label | Colours | Timer shows | Tap the screen to |
| --- | --- | --- | --- | --- |
| **Idle** | `DESCANSO 1:30` | Black, orange accent | A play icon | Start the first set |
| **Working** | `SÉRIE n` | Black, orange accent | Time on the current set, counting up | Finish the set (counts it) and start resting |
| **Resting** | `DESCANSO` | Black, grey label, light ring | Time left, rounded up so it never shows `0` early | Skip the rest and start the next set (no extra set counted) |
| **Ready** | `MAIS UMA` | Full orange screen, dark text | `+12`: time since the rest ended | Start the next set |

Times under a minute show as plain seconds (`42`); from one minute on they show as `1:05`.

| Control | Watch | Phone | Action |
| --- | --- | --- | --- |
| **Próximo exercício** | Left side (⏭) | Bottom bar | Exercise +1, sets reset to 0, phase goes to ready |
| **Desfazer** | Right side (↶) | Bottom bar | Revert the last tap or exercise change (dimmed when there is nothing to undo) |
| **Automático** | Chip before the first set | Bottom bar | Toggle auto-restart, remembered for next time |

On the watch the side controls appear once the first set starts; until then they are hidden and ignore taps, but keep their space so the layout does not jump. Auto-restart is a mode rather than something to change mid-set, so on the watch it is offered only before starting.

```mermaid
stateDiagram-v2
    direction LR
    [*] --> Idle
    Idle --> Working: tap
    Working --> Resting: tap (set +1)
    Resting --> Working: tap (skip rest)
    Resting --> Ready: rest ends, auto-restart off (buzz)
    Resting --> Working: rest ends, auto-restart on (buzz)
    Ready --> Working: tap
    Working --> Ready: next exercise (sets reset)
    Resting --> Ready: next exercise (sets reset)
    Ready --> Ready: next exercise (sets reset)
    note right of Ready
        Undo restores the previous phase,
        counters and phase start time
    end note
```

A few details that matter in practice:

- **Undo is exact.** Each tap saves a snapshot of the phase, the counters and the moment the phase started. Undoing an accidental "finish set" tap puts you back in the set with its timer still counting from when the set really began.
- **The rest end is precise.** When rest runs out, the next phase is timestamped at the exact moment rest ended, not at whichever refresh noticed it.
- **The buzz fires once.** The rest-finished alert is triggered exactly once per rest, by the app when it is on screen or by the system alert when it is not.
- **Leaving is confirmed.** Back gestures are caught once the first set starts. The summary counts all sets of the session, across exercises, and the minutes since the first set.

## Design decisions

- **Watch first, phone too.** Layouts are sized from the shortest side of the screen. Below 300 dp the app uses the watch layout (round-safe grid, side controls, clock on top); above it, the phone layout. Widget tests run on both a 227 x 227 dp watch and a 360 x 780 dp phone.
- **True black for OLED.** Backgrounds are pure `#000000`. On OLED screens black pixels are off, which saves battery and blends the UI into the bezel. The only full-colour screen is "MAIS UMA", on purpose: it is the one moment you need to notice at a glance.
- **One brand colour.** Orange (`#FF6B1A`) means "your turn": the set, the highlighted preset, the ready screen. Rest is deliberately neutral (warm grey `#A99C94` and a light ring), so the eye goes to orange only when there is something to do. Text on orange is the dark brand ink (`#140C08`, contrast 6.8:1).
- **48 dp minimum targets.** Every control is at least 48 x 48 dp, and side controls scale up to 64 dp on larger watches. The main action is the entire screen, because hands are sweaty and attention is elsewhere.
- **Haptics instead of looking.** A tick confirms each tap and a distinct buzz ends the rest, so the app can be used with the wrist down.
- **Ask for permission in context.** The notification permission is requested once, when the first set starts, the moment its purpose is clear. Saying no only turns the background alert into vibration alone.
- **Timestamps, not tick counting.** Elapsed time is computed from the clock, never by counting timer callbacks, so the display cannot drift even if a refresh is late.

## Getting started

### Prerequisites

- [Flutter](https://docs.flutter.dev/get-started/install) 3.50 or newer (Dart 3.13+)
- Android SDK with the platform tools (`adb`) and JDK 17
- A Wear OS emulator or watch, and/or an Android phone or emulator

```bash
git clone https://github.com/LeonardoSola/gym-helper.git
cd gym-helper
flutter pub get
```

### Flavors

The Android app comes in two flavors with the same application ID, one per Google Play form factor:

| Flavor | For | Differences |
| --- | --- | --- |
| `wear` (default) | Wear OS watches | Requires `android.hardware.type.watch`, marked standalone |
| `phone` | Android phones | No watch requirement; `versionCode` + 1,000,000 |

`flutter run` uses `wear` (set by `default-flavor` in `pubspec.yaml`). Pass `--flavor phone` for the phone build. Installing with `adb` ignores the watch requirement, so either flavor runs anywhere for testing.

### Run

```bash
flutter devices                         # the emulator, watch or phone should be listed
flutter run -d <device-id>              # watch build
flutter run -d <device-id> --flavor phone
```

### Run on a watch (adb over Wi-Fi)

1. On the watch, open **Settings > System > About** and tap **Build number** seven times to enable developer options.
2. In **Developer options**, turn on **ADB debugging** and **Wireless debugging**. Keep the watch and the computer on the same network.
3. Connect from the computer, using the IP address and port shown on the watch:

   ```bash
   adb pair <watch-ip>:<pairing-port>   # with the code shown under "Pair new device"
   adb connect <watch-ip>:<port>
   flutter run -d <watch-ip>:<port>
   ```

### Build

```bash
flutter build apk --release --flavor wear     # build/app/outputs/flutter-apk/app-wear-release.apk
flutter build apk --release --flavor phone    # build/app/outputs/flutter-apk/app-phone-release.apk
adb install build/app/outputs/flutter-apk/app-wear-release.apk
```

Release builds have code and resource shrinking enabled.

### Release signing

`android/app/build.gradle` looks for `android/key.properties`. When the file exists, release builds are signed with that key. When it does not, they fall back to the debug key, so a fresh clone always builds. Create the file like this:

```properties
storePassword=<keystore password>
keyPassword=<key password>
keyAlias=upload
storeFile=/absolute/path/to/upload-keystore.jks
```

A relative `storeFile` is resolved from `android/app/`. `key.properties`, `*.jks` and `*.keystore` are git-ignored. See the [Flutter signing guide](https://docs.flutter.dev/deployment/android#sign-the-app) for creating a keystore.

## Publishing on Google Play

Both flavors are uploaded to the same Play listing (`br.com.slimes.gymhelper`, kept from the Gym Helper days so existing installs update):

```bash
flutter build appbundle --release --flavor wear    # Wear OS track
flutter build appbundle --release --flavor phone   # production, testing tracks
```

1. Upload the `wear` bundle to the **Wear OS** dedicated track (**Test and release > Advanced settings > Form factors**). It keeps the version codes of the original watch-only app.
2. Upload the `phone` bundle to the usual tracks. Its version code is the pubspec build number plus 1,000,000, so the two never collide.
3. Store text in Portuguese (name, short and full description, release notes) is in [`GOOGLE_PLAY_DESCRIPTION.txt`](GOOGLE_PLAY_DESCRIPTION.txt). Brand assets for the listing, including the 512 px icon, are in [`docs/branding/repouset`](docs/branding/repouset).
4. Bump `version` in `pubspec.yaml` for every release; both bundles follow it.

## Architecture

All timing and counting lives in `WorkoutSession`, a plain `ChangeNotifier` with no widgets in it. The UI only renders its state and forwards taps.

```mermaid
flowchart LR
    Home["HomePage<br>presets"] -->|preset| Session[SessionPage]
    Home -->|custom| Picker["RestPickerPage<br>10 s to 5:00"] -->|start| Session
    Session -->|owns| Model["WorkoutSession<br>phase, counters, undo"]
    Session -->|every 200 ms| Tick["tick()"] --> Model
    Prefs[("AppPreferences<br>last rest, auto-restart")] -.-> Home & Picker & Session
    Native["MainActivity.kt<br>crown, background alert"] <-->|repouset/native| Bridge[NativeBridge]
    Bridge --> Picker & Session
```

- **Injectable clock.** `WorkoutSession` reads time from a `DateTime Function()`, so tests control time directly instead of waiting on real timers.
- **Refresh loop.** `SessionPage` calls `tick()` every 200 ms. `tick()` returns `true` exactly once when a rest finishes, and the page uses that to buzz.
- **Background alert.** When the app is hidden during a rest, `SessionPage` asks `MainActivity` (through `NativeBridge`) to vibrate and post a notification when the rest ends, and cancels it when the app is back. The vibration uses alarm audio attributes so the system lets it through from the background.
- **Rotary input.** `MainActivity` turns crown and bezel events (`SOURCE_ROTARY_ENCODER`) into scroll deltas on the same channel; the picker moves one step per notch.
- **Strings.** All user-facing text is in `lib/l10n/strings.dart`.

### Project structure

```
lib/
├── main.dart                   # RepousetApp: loads preferences, opens HomePage
├── l10n/
│   └── strings.dart            # Portuguese UI text
├── models/
│   └── workout_session.dart    # Phases, timers, counters, totals, undo, formatting
├── pages/
│   ├── home_page.dart          # Presets (watch grid / phone cards) and custom
│   ├── rest_picker_page.dart   # One wheel, 10 s to 5:00, crown support
│   └── session_page.dart       # Training screen (watch and phone), end dialog
├── services/
│   ├── app_preferences.dart    # shared_preferences wrapper
│   └── native_bridge.dart      # Channel to MainActivity
├── theme/
│   ├── app_theme.dart          # Brand colours, Outfit timer style, phase colours
│   └── form_factor.dart        # Watch or phone, from the screen size
├── utils/
│   └── haptics.dart            # Tap tick and rest-finished buzz
└── widgets/                    # Circle and round icon buttons, rest ring, set marks,
                                # clock, watch scaffold
android/app/src/
├── main/                       # Shared manifest, MainActivity.kt, icons
└── wear/AndroidManifest.xml    # Watch-only additions for the wear flavor
test/
├── workout_session_test.dart   # Session logic with a fake clock
├── session_page_test.dart      # Training screen on watch and phone, background alert
├── app_test.dart               # Home, presets, picker, crown, preferences
└── test_utils.dart             # Watch and phone test screens
```

### Dependencies

| Package | Used for |
| --- | --- |
| [`material_ui`](https://pub.dev/packages/material_ui), [`cupertino_ui`](https://pub.dev/packages/cupertino_ui) | Material widgets and the picker wheel |
| [`shared_preferences`](https://pub.dev/packages/shared_preferences) | Remembering the last rest and auto-restart |
| [`vibration`](https://pub.dev/packages/vibration) | The rest-finished vibration pattern |
| [`wakelock_plus`](https://pub.dev/packages/wakelock_plus) | Keeping the screen on during a session |
| [`intl`](https://pub.dev/packages/intl) | Formatting the `HH:mm` clock |
| [`flutter_lints`](https://pub.dev/packages/flutter_lints) | Static analysis rules (dev) |
| [`flutter_launcher_icons`](https://pub.dev/packages/flutter_launcher_icons) | Generating the legacy launcher icon (dev) |

The display font is [Outfit](https://fonts.google.com/specimen/Outfit) Bold, bundled under the SIL Open Font License (`assets/fonts/Outfit-OFL.txt`).

## Testing

```bash
flutter analyze
flutter test
```

| Suite | What it covers |
| --- | --- |
| `workout_session_test.dart` | Phases and timers; rest ending exactly once; auto-restart; skipping rest; exercises; undo; session totals; formatting helpers |
| `session_page_test.dart` | On both watch and phone: a full set, rest and ready cycle; undo; next exercise; auto-restart remembered; exit confirmation with summary. Background alert scheduled and cancelled with the app lifecycle, permission asked once. Watch-only controls before the start |
| `app_test.dart` | Watch and phone presets; a preset is remembered and highlighted; the picker opens at the last rest, covers 10 s to 5:00 and follows the crown |

## Continuous integration

[`.github/workflows/ci.yml`](.github/workflows/ci.yml) runs on every push to `main` and on every pull request, with Flutter stable on Ubuntu. One job runs `flutter analyze` and `flutter test`; another builds debug APKs of both flavors with JDK 17, so native and Gradle problems are caught too.

## Known limitations

- **The background alert needs the app alive.** It is scheduled inside the app process, without an exact alarm or a foreground service. If the system kills the app during a rest (rare within a few minutes), the alert does not fire.
- **No ambient mode.** The app keeps the screen fully on during a session instead of switching to a low-power ambient display.
- **No workout history.** Counters are kept only for the current session.

## Privacy

Repouset collects no data. It has no accounts, no analytics, no ads and no network access. It stores three preferences on the device only (last rest, auto-restart, whether notifications were requested). Permissions: `WAKE_LOCK` (keep the screen on), `VIBRATE` (haptic alerts) and `POST_NOTIFICATIONS` (rest-over notification in the background). See the full [privacy policy](https://slimes.com.br/repouset/privacidade) and [terms](https://slimes.com.br/repouset/termos) on the Slimes site (in Portuguese), linked from the phone home screen.

## License

[MIT](LICENSE) © 2026 Leonardo Sola

<br>

<div align="center">

Built by **Leonardo Sola** · Portfolio: [sola.dev.br](https://sola.dev.br) · LinkedIn: [leonardo-sola](https://www.linkedin.com/in/leonardo-sola/)

[![Portfolio](https://img.shields.io/badge/portfolio-sola.dev.br-FF6B1A?style=for-the-badge&labelColor=000000)](https://sola.dev.br)
[![LinkedIn](https://img.shields.io/badge/LinkedIn-leonardo--sola-FF6B1A?style=for-the-badge&labelColor=000000)](https://www.linkedin.com/in/leonardo-sola/)

</div>
