# Changelog

All notable changes to **Wink Wheelie** (`com.zantech.winkwheelie`) are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- **Full-Screen Exit Confirmation & Smart Back Handling:** Added a clean, full-screen solid-background exit confirmation page (`showExitConfirmationDialog`) without cards, brand headers, or icons, triggered on Back/`Escape` only outside active gameplay (lobby & Game Over), while pressing Back during active gameplay cleanly pauses the session. Added `GameViewModel.prepareAppExit()` to release camera and BGM resources before exiting.
- **Full-Screen Responsive Game Lobby:** Redesigned `StartMenuOverlay` into a flat, solid-color edge-to-edge lobby supporting portrait and landscape/tablet layouts with unframed hero cyclist artwork, streamlined controls (`Kedipan Mata` switch), and updated icon-free action buttons across Pause and Game Over menus.

### Fixed
- **Release Mode R8 Crash (`IllegalStateException: no caller found on the stack`):** Preserved `com.google.common.flogger.**`, `com.google.mediapipe.**` (including `calculator.proto.*`), and `GeneratedMessageLite` subclasses in `android/app/proguard-rules.pro` so R8 full mode no longer inlines `StackBasedCallerFinder.findLoggingClass` into `FluentLogger.forEnclosingClass()`. Expanded `FaceBlinkVisionManager` initialization error handling to catch `Throwable`.
- **Strict Blink-Only Input in Blink Mode:** Disabled manual screen-tap and `Space` jump triggers in `GameViewModel.triggerManualJump()` whenever Blink Mode (`blinkControlEnabled`) is enabled.

### Changed
- Standardized all public repository documentation (`README.md`, `CHANGELOG.md`, `CONTRIBUTING.md`, `SECURITY.md`, `PRIVACY_POLICY.md`), GitHub Issue/PR templates, and CI workflow step labels to professional English.
- Migrated GitHub Pages deployment from legacy branch-based Jekyll (`master:/docs`) to a dedicated GitHub Actions workflow (`.github/workflows/pages.yml`) publishing only `docs/site/` (`index.html` and `privacy-policy.html`), resolving the site root 404 and preventing internal research notes from being exposed as web pages.
- Corrected technical documentation accuracy in `README.md` (explicit Android native AR vs. iOS Tap Mode fallback, Dart `^3.14.0` / Flutter `3.50+` requirement, horizontal mirror flip behavior, and live GitHub Actions CI status badge).
- Hardened `.gitignore` with explicit exclusions for `*.aab`, `*.apk`, `*.ipa`, `*.pfx`, `*.cer`, `*.crt`, `*.mobileprovision`, `*.lic`, `*.license`, `*.secret`, and `secrets.*`.
- Sanitized local workstation paths from archived research reports and updated `android/key.properties.example` to English placeholders.

### Removed
- Removed archived `legacy/spark_ar/` prototype directory containing obsolete Meta Spark AR files and third-party clipart textures to keep the MIT-licensed tree clean (historical commits remain preserved in Git history).
- Removed redundant internal copy-paste helper `docs/github/about-and-release.md`.

---

## [1.0.0] - 2026-12-06

### Added
- **Standalone Flutter + Flame Engine Architecture (`com.zantech.winkwheelie`):** Full Clean Architecture + MVVM + TDD rewrite replacing the discontinued Meta Spark AR prototype.
- **Zero-Copy Native Android Vision Pipeline:** CameraX `1.4.1` HD GPU preview (`720×1280`) paired with a `320×240` reusable RGBA analysis pipeline running Google MediaPipe Face Landmarker `1.3.0` (`LIVE_STREAM`, 52 blendshapes) off the UI thread.
- **Dual Play Modes:** Full AR front-camera backdrop with blink meter, sensitivity slider, and horizontal mirror toggle on Android, plus camera-free Tap Mode with animated sky scenery (automatic default on iOS).
- **Dynamic 5-Phase Day Cycle & 5 Weather Systems:** Smooth transitions across Morning, Noon, Afternoon, Dusk, and Night (stars, crescent moon, automatic cyclist headlight) alongside Clear, Windy, Rain, Snow, and Sandstorm weather effects.
- **6-Frame Cyclist Animation & Parallax World:** 4-frame 360° pedaling cycle, wheelie jump, squash-and-stretch landing with tire dust particles, symmetric sidewalk kerbs, and 1.15× parallax foliage.
- **Arcade Audio Engine:** Looping BGM + 6 dedicated SFX with isolated `AndroidAudioFocus` and a persistent mute toggle.
- **Google Play Store 2026 Compliance:**
  - Android 16 (API 36) target with edge-to-edge `SafeArea` support across portrait, landscape, and tablet layouts.
  - Verified 100% Android 16 KB Memory Page Size compliance (`tasks-vision:1.3.0`, `minSdk = 28`, `useLegacyPackaging = false`).
  - Dynamic `android/key.properties` release signing support, `ndk { debugSymbolLevel = "SYMBOL_TABLE" }`, and MediaPipe R8/ProGuard rules (`android/app/proguard-rules.pro`).
  - In-app Camera Prominent Disclosure overlay, Privacy Policy dialog, permanent camera denial recovery via App Settings, and hosted HTTPS Privacy Policy page.
  - Automated GitHub Actions CI (`flutter-ci.yml`) and 24 passing unit & widget tests across 5 test suites.
- **Branding & Store Assets:** `1024×1024` master icon, Android Adaptive Icon, iOS AppIcon set, `512×512` Play Store icon, and `1024×500` Feature Graphic.

### Fixed
- Resolved all 7 legacy gameplay defects from the original Spark AR prototype (inverted collision/phantom score, `maxCount: 5` counter cap, broken obstacle randomizer, non-stopping Game Over loop & 2-tap restart, mid-air double-blink, untextured white Game Over card, and uncompressed PNG bloat).
- Eliminated first-launch camera permission `ALREADY_STARTING` lifecycle race condition and synchronized `FaceBlinkVisionManager` native MediaPipe teardown with `landmarkerLock`.
- Added `android:required="false"` camera hardware feature declarations, `android:allowBackup="false"`, and release-manifest stripping of transitive `INTERNET` and `datatransport` declarations.
