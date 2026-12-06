<p align="center">
  <img src="store_assets/play_store_feature_graphic_1024x500.png" alt="Wink Wheelie — Blink to Jump AR Game" width="100%" />
</p>

<h1 align="center">Wink Wheelie</h1>

<p align="center">
  <strong>Hands-free 2D AR Endless Runner where every eye blink pulls a bicycle wheelie jump.</strong><br/>
  Built with Flutter, Flame Engine, and a zero-copy Native Android CameraX + MediaPipe Face Landmarker bridge.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.50%2B-02569B?logo=flutter&logoColor=white" alt="Flutter 3.50+" />
  <img src="https://img.shields.io/badge/Flame_Engine-1.38-F97316" alt="Flame Engine" />
  <img src="https://img.shields.io/badge/MediaPipe-Tasks_Vision_1.3.0-0EA5E9" alt="MediaPipe 1.3.0" />
  <img src="https://img.shields.io/badge/Android-16_KB_Page_Size_Ready-22C55E?logo=android&logoColor=white" alt="Android 16 KB Ready" />
  <img src="https://img.shields.io/badge/Privacy-100%25_On--Device-10B981" alt="100% On-Device Privacy" />
</p>

---

## Overview

**Wink Wheelie** (`com.zantech.winkwheelie`) is a modern mobile AR arcade cycling game evolved from a legacy Meta Spark AR prototype (archived under `legacy/spark_ar/` following the Meta Spark shutdown on January 14, 2025).

Instead of relying on proprietary social-filter runtimes, Wink Wheelie runs natively on Android & iOS with ultra-low latency on-device blink detection powered by **Google MediaPipe Face Landmarker** (52 facial blendshapes) and smooth 60–120 FPS 2D rendering via **Flame Engine**.

---

## Key Features

- **Zero-Copy Native AR Blink Pipeline:**
  - CameraX renders a crisp `720×1280` front-camera preview directly to Flutter's GPU `TextureRegistry` (zero byte copies to Dart).
  - A dedicated `320×240` RGBA analysis pipeline with reusable `Bitmap` buffers runs MediaPipe Face Landmarker (`LIVE_STREAM`) off the UI thread—eliminating GC spikes and keeping detection latency minimal.
  - Only lightweight blendshape floats (`eyeBlinkLeft`, `eyeBlinkRight`, ~40 bytes) stream to Dart via `EventChannel`, processed by a deterministic hysteresis + debounce `BlinkDetector`.
- **Dual Mode (Full-Screen AR Sky vs. Animated Scenic Sky):**
  - **AR Mode ON:** Your live mirrored front camera fills the transparent sky behind the trees and road, accompanied by an unobtrusive real-time blink meter and sensitivity slider.
  - **AR Mode OFF:** The camera completely shuts down to save battery and preserve privacy, seamlessly revealing a dynamic animated sky—playable anywhere via screen tap or `Space`.
- **Dynamic 5-Phase Day Cycle & 5 Weather Systems:**
  - Smooth color-interpolated transitions across **Morning → Noon → Afternoon → Dusk → Night** featuring a moving sun arc, twinkling stars, crescent moon, and an automatic **bicycle headlight beam** at night.
  - Crossfading weather effects: **Clear** (flying birds), **Windy** (wind streaks & swirling leaves), **Rain** (layered droplets, asphalt splashes & distant lightning), **Snow** (drifting flakes), and **Sandstorm** (golden dust haze & gusts).
- **Lively 6-Frame Cycling Animations & Parallax Scenery:**
  - Smooth 4-frame 360° pedaling (speed-synced), expressive wheelie jumps, squash-and-stretch landings with tire dust particles, symmetrical red-white road curbs, and 1.15× parallax roadside greenery.
- **Arcade Audio Engine (BGM + 6 SFX):**
  - Upbeat looping arcade soundtrack plus dedicated low-interference sound effects (`jump`, `land`, `score`, `gameover`, `new_record`, `button`) configured with `AndroidAudioFocus.none` for SFX so sound effects never interrupt background music.
- **Android 16 KB Page Size Compliant:**
  - Built with `com.google.mediapipe:tasks-vision:1.3.0`, `minSdk = 28`, and uncompressed 16 KB-aligned `.so` packaging (`useLegacyPackaging = false`), verified across all 64-bit ABIs (`arm64-v8a`, `x86_64`).
- **100% On-Device Privacy:**
  - Requests only `CAMERA` permission (no microphone access). Facial frames are never recorded, persisted, or transmitted to any server.

---

## Architecture (Clean Architecture + MVVM + TDD)

```text
lib/
├── main.dart                                  # Application entry point
├── app/wink_wheelie_app.dart                  # Dependency composition & MaterialApp
├── core/
│   ├── constants/                             # AssetPaths & GameConfig (physics, hitboxes, thresholds)
│   └── theme/app_theme.dart                   # Unified color palette & consistent card borders
├── domain/                                    # Pure Dart (100% unit-testable, zero Flutter deps)
│   ├── entities/                              # BlinkSample, GameStatus, RunnerEntity, ObstacleEntity, EnvironmentState
│   ├── repositories/                          # VisionTracking, HighScore, & GameAudio contracts
│   └── services/                              # BlinkDetector, GameEngine, EnvironmentDirector
├── data/
│   ├── datasources/native_vision_channel.dart # MethodChannel & EventChannel (`com.zantech.winkwheelie`)
│   └── repositories/                          # NativeVision, SharedPreferences, & AssetAudio implementations
└── presentation/
    ├── game/wink_wheelie_flame_game.dart      # Flame 2D renderer (day cycle, weather, parallax, particles)
    ├── viewmodels/game_viewmodel.dart         # MVVM ChangeNotifier orchestrator
    ├── screens/game_screen.dart               # Main screen + app lifecycle management
    └── widgets/                               # ArCameraBackground, ArBlinkStatusBar, HUD, Start/Pause/GameOver

android/app/src/main/
├── assets/face_landmarker.task                # Official Google MediaPipe Face Landmarker model
└── kotlin/com/zantech/winkwheelie/
    ├── MainActivity.kt                        # FlutterFragmentActivity + Channels + Runtime Camera Permission
    └── FaceBlinkVisionManager.kt              # CameraX + MediaPipe 1.3.0 LIVE_STREAM + GPU SurfaceTexture

assets/
├── images/                                    # Optimized 2D sprites & seamless parallax road tiles
├── audio/                                     # Normalized arcade BGM & 6 SFX WAV assets
└── branding/                                  # 1024x1024 master icon & clean promotional artwork

store_assets/                                  # Play Store 512x512 icon & 1024x500 feature graphic
docs/
├── research/audit-dan-migrasi-project-ar.md   # Deep technical audit & migration study
└── store/play-store-aso-seo.md                # Google Play Store ASO/SEO kit (ID & EN)
```

---

## Getting Started

### Prerequisites

- **Flutter SDK** `>= 3.24` (verified on Flutter `3.50.1` / Dart `3.14.0`)
- **Android SDK** with `minSdk 28` (Android 9+) and a physical Android device for live AR camera testing

### Setup & Commands

```bash
# 1. Install dependencies
flutter pub get

# 2. Run static analysis
flutter analyze

# 3. Run the full TDD unit & widget test suite (21 tests)
flutter test

# 4. Run on a connected Android device
flutter run

# 5. Build a 16 KB-compliant release App Bundle for Google Play
flutter build appbundle --release
```

---

## Privacy & Security

- **Camera-only permission:** No microphone, location, or network data collection.
- **On-device ML inference:** MediaPipe Face Landmarker executes strictly in volatile memory on the user's device.
- **Signing hygiene:** Keystores, `key.properties`, `local.properties`, and credential files are excluded via `.gitignore` and never committed to version control.
