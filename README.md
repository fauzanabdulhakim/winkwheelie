<p align="center">
  <img src="store_assets/play_store_feature_graphic_1024x500.png" alt="Wink Wheelie — Hands-Free 2D AR Endless Runner" width="100%" />
</p>

<h1 align="center">Wink Wheelie</h1>

<p align="center">
  <strong>Hands-free 2D AR endless runner bike game — every eye blink triggers a real-time <em>wheelie</em> jump.</strong><br/>
  Built with Flutter, Flame Engine, and a zero-copy native Android CameraX + Google MediaPipe Face Landmarker pipeline.
</p>

<p align="center">
  <a href="https://github.com/fauzanabdulhakim/winkwheelie/actions/workflows/flutter-ci.yml"><img src="https://github.com/fauzanabdulhakim/winkwheelie/actions/workflows/flutter-ci.yml/badge.svg" alt="Flutter CI" /></a>
  <img src="https://img.shields.io/badge/Package-com.zantech.winkwheelie-6366F1" alt="Package com.zantech.winkwheelie" />
  <img src="https://img.shields.io/badge/Flutter-3.50%2B-02569B?logo=flutter&logoColor=white" alt="Flutter 3.50+" />
  <img src="https://img.shields.io/badge/Flame_Engine-1.38-F97316" alt="Flame Engine 1.38" />
  <img src="https://img.shields.io/badge/MediaPipe-Tasks_Vision_1.3.0-0EA5E9" alt="MediaPipe Tasks Vision 1.3.0" />
  <img src="https://img.shields.io/badge/Android-API_36_%7C_16_KB_Ready-22C55E?logo=android&logoColor=white" alt="Android API 36 and 16 KB Page Size Ready" />
  <img src="https://img.shields.io/badge/Privacy-100%25_On--Device-10B981" alt="100% On-Device Privacy" />
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-F59E0B" alt="MIT License" /></a>
</p>

---

## Overview

**Wink Wheelie** (`com.zantech.winkwheelie`) is a standalone 2D Augmented Reality (AR) arcade mobile game rewritten from an archived 2020 Meta Spark AR prototype after the platform's shutdown on January 14, 2025.

Instead of relying on discontinued social-filter runtimes, Wink Wheelie runs natively with ultra-low-latency **on-device eye-blink detection on Android** powered by **Google MediaPipe Face Landmarker** (52 facial blendshapes) and smooth 60–120 FPS 2D rendering via **Flame Engine**. On **iOS** (or whenever AR camera control is turned off), the game seamlessly falls back to responsive **Tap Mode**.

---

## Key Features

- **Zero-Copy Native Android Blink Vision Pipeline (Kotlin):**
  - **HD CameraX GPU Preview (`720×1280`)** renders directly to Flutter's `TextureRegistry` (`SurfaceTexture`) without copying camera frames across the platform bridge.
  - **Lightweight Off-Thread Analysis (`320×240` RGBA)** with a reusable, stride-safe `Bitmap` buffer drives **MediaPipe Face Landmarker (`LIVE_STREAM`)** off the UI thread.
  - Only transient numeric blendshape scores (`eyeBlinkLeft`, `eyeBlinkRight`) stream to Dart over `EventChannel`, filtered by a hysteresis + debounce `BlinkDetector`.
- **Dual Play Modes (AR Camera Mode & Tap Mode):**
  - **AR Mode (Android):** Uses the live front camera as the interactive sky backdrop, paired with a real-time blink meter, sensitivity slider, and a horizontal mirror flip toggle.
  - **Tap Mode (Android & iOS):** Completely releases the camera hardware to conserve battery and protect privacy, switching to a full animated sky scene controlled by screen taps or the `Space` key.
- **Dynamic 5-Phase Day Cycle & 5 Weather Systems:**
  - Smooth visual transitions across **Morning → Noon → Afternoon → Dusk → Night** featuring a moving sun arc, twinkling stars, crescent moon, and an **automatic cyclist headlight** at night.
  - Crossfading weather effects: **Clear** (flying birds), **Windy** (gust streaks & drifting leaves), **Rain** (layered droplets, road splashes & lightning), **Snow** (floating flakes), and **Sandstorm** (golden dust haze).
- **6-Frame Cyclist Animation & Parallax World:**
  - Velocity-driven 4-frame 360° pedaling cycle, wheelie jump pose, squash-and-stretch landing with tire dust particles, symmetric sidewalk kerbs, and 1.15× parallax roadside foliage.
- **Arcade Audio Engine (BGM + 6 SFX):**
  - Looping arcade soundtrack plus 6 dedicated sound effects (`jump`, `land`, `score`, `gameover`, `new_record`, `button`) configured with `AndroidAudioFocus.none` on SFX so sound effects never duck or interrupt BGM, alongside a persistent mute toggle.
- **Google Play Store 2026 Ready:**
  - Targets **Android 16 (API 36)** with full edge-to-edge layout support (`SafeArea` across portrait, landscape, and tablet screens).
  - **100% Android 16 KB Memory Page Size Compliant** (`tasks-vision:1.3.0`, `minSdk = 28`, `useLegacyPackaging = false`, verified 16 KB ELF alignment for `arm64-v8a` & `x86_64`).
  - Configured with MediaPipe R8/ProGuard keep rules (`proguard-rules.pro`), native crash symbols (`debugSymbolLevel = "SYMBOL_TABLE"`), in-app Prominent Disclosure before requesting camera permission, App Settings recovery for permanently denied permissions, and a hosted [Privacy Policy](https://fauzanabdulhakim.github.io/winkwheelie/privacy-policy.html).

---

## Platform Support

| Platform | Minimum Version | Gameplay Controls | Vision Pipeline |
| :--- | :--- | :--- | :--- |
| **Android** | Android 9 (`minSdk 28`) — Targets API 36 | Eye-Blink AR Mode & Tap Mode | Native Kotlin CameraX `1.4.1` + MediaPipe Face Landmarker `1.3.0` |
| **iOS** | iOS 15.0+ | Tap Mode (automatic fallback) | Native AR bridge not yet implemented |

---

## Architecture (Clean Architecture + MVVM + TDD)

```text
winkwheelie/
├── lib/
│   ├── main.dart                                   # App entrypoint & edge-to-edge system UI setup
│   ├── app/wink_wheelie_app.dart                   # Dependency composition & MaterialApp
│   ├── core/
│   │   ├── constants/                              # AssetPaths & GameConfig (physics, hitboxes, thresholds)
│   │   └── theme/app_theme.dart                    # Color palette & reusable UI styling
│   ├── domain/                                     # Pure Dart layer (100% unit-testable, zero Flutter imports)
│   │   ├── entities/                               # BlinkSample, GameStatus, RunnerEntity, ObstacleEntity, EnvironmentState
│   │   ├── repositories/                           # VisionTracking, HighScore, and GameAudio contracts
│   │   └── services/                               # BlinkDetector, GameEngine, EnvironmentDirector
│   ├── data/
│   │   ├── datasources/native_vision_channel.dart  # MethodChannel & EventChannel (com.zantech.winkwheelie)
│   │   └── repositories/                           # NativeVision, SharedPreferences, and AssetAudio implementations
│   └── presentation/
│       ├── game/wink_wheelie_flame_game.dart       # Flame 2D renderer (day cycle, weather, parallax, particles)
│       ├── viewmodels/game_viewmodel.dart          # MVVM state orchestrator (ChangeNotifier)
│       ├── screens/game_screen.dart                # Main screen, lifecycle orchestration & SafeArea
│       └── widgets/                                # ArCameraBackground, HUD, menus & Privacy Disclosure dialogs
├── android/
│   ├── key.properties.example                      # Sanitized template for local Google Play release signing
│   └── app/
│       ├── build.gradle.kts                        # Signing config, R8 minification, NDK symbols & 16 KB packaging
│       ├── proguard-rules.pro                      # R8/ProGuard keep rules for MediaPipe JNI & Protobuf Lite
│       └── src/
│           ├── main/AndroidManifest.xml            # Least-privilege CAMERA + optional camera hardware features
│           ├── release/AndroidManifest.xml         # Strips transitive INTERNET & datatransport components
│           ├── main/assets/face_landmarker.task    # Bundled Google MediaPipe Face Landmarker model (3.58 MiB)
│           └── main/kotlin/com/zantech/winkwheelie/
│               ├── MainActivity.kt                 # FlutterFragmentActivity, channels, permissions & orientation
│               └── FaceBlinkVisionManager.kt       # CameraX + MediaPipe LIVE_STREAM + GPU SurfaceTexture
├── assets/                                         # Optimized 2D sprites, WAV audio & master branding assets
├── store_assets/                                   # Google Play icon (512×512) & Feature Graphic (1024×500)
├── test/                                           # TDD unit & widget test suite (24 passing tests across 5 files)
├── docs/
│   ├── site/                                       # Static GitHub Pages site (index.html & privacy-policy.html)
│   ├── research/                                   # Primary-source technical, Play Store & hygiene audit reports
│   └── store/                                      # Google Play ASO & metadata reference
├── PRIVACY_POLICY.md                               # Official Privacy Policy
├── CHANGELOG.md                                    # Release history (Keep a Changelog)
├── CONTRIBUTING.md                                 # Contribution guidelines
├── SECURITY.md                                     # Security policy & vulnerability disclosure
└── LICENSE                                         # MIT License
```

---

## Getting Started

### Prerequisites

- **Flutter SDK** `3.50+` with **Dart SDK** `^3.14.0` *(verified on Flutter `3.50.1` / Dart `3.14.0`)*
- **Android Toolchain:** Android Gradle Plugin `9.3.1`, Gradle `9.5.0`, NDK `28.2.13676358`, JDK `17`
- **Physical Android Device** (`Android 9 / API 28+`) for live front-camera AR blink testing

### Local Development & Testing

```bash
# 1. Install dependencies
flutter pub get

# 2. Run static analysis (target: 0 issues)
flutter analyze

# 3. Run the unit & widget test suite (24 tests)
flutter test

# 4. Run on a connected device
flutter run
```

### Building a Google Play Release Bundle (AAB)

> **Security Note:** Never store or commit upload keystores (`*.jks`, `*.keystore`), `android/key.properties`, certificates, or credentials inside this repository. All signing files are explicitly blocked by `.gitignore`.

1. **Generate an upload keystore outside the repository:**
   ```bash
   keytool -genkey -v -keystore /path/to/secure/winkwheelie-upload-keystore.jks \
     -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. **Create your local signing configuration:**
   Copy [`android/key.properties.example`](android/key.properties.example) to `android/key.properties` and populate your local keystore credentials *(automatically ignored by Git)*.
3. **Build an obfuscated, 16 KB compliant Android App Bundle (`.aab`):**
   ```bash
   flutter build appbundle --release \
     --obfuscate \
     --split-debug-info=build/app/outputs/symbols
   ```
4. **Verify on a physical Android device** before uploading to Google Play Console.

---

## Privacy & Security

- **Camera-Only Permission (`CAMERA`):** Production release builds explicitly strip `INTERNET`, `ACCESS_NETWORK_STATE`, and `datatransport` services; the app never requests `RECORD_AUDIO`, location, contacts, or `AD_ID`.
- **100% On-Device Inference:** MediaPipe Face Landmarker executes strictly in volatile device RAM; no photos, videos, facial landmarks, or biometric templates are ever saved or transmitted.
- **Transparent Consent:** Presents an in-app Prominent Disclosure before the first camera permission prompt and provides quick access to the Privacy Policy from the main menu.
- See [`PRIVACY_POLICY.md`](PRIVACY_POLICY.md) (or the [live Privacy Policy page](https://fauzanabdulhakim.github.io/winkwheelie/privacy-policy.html)) and [`SECURITY.md`](SECURITY.md) for full details.

---

## Documentation

- **Live Website & Privacy Policy:** [fauzanabdulhakim.github.io/winkwheelie](https://fauzanabdulhakim.github.io/winkwheelie/)
- **Release History:** [`CHANGELOG.md`](CHANGELOG.md)
- **Repository & Security Hygiene Audit:** [`docs/research/github-repository-hygiene-audit.md`](docs/research/github-repository-hygiene-audit.md)
- **Google Play Store Readiness Audit:** [`docs/research/audit-kesiapan-play-store.md`](docs/research/audit-kesiapan-play-store.md)
- **Contributing Guide:** [`CONTRIBUTING.md`](CONTRIBUTING.md)

---

## Contributing & License

Contributions are welcome! Please review [`CONTRIBUTING.md`](CONTRIBUTING.md) before opening a pull request.

This project is licensed under the **MIT License** — see [`LICENSE`](LICENSE) for details.
