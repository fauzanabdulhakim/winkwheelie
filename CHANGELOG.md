# Changelog

All notable changes to **Wink Wheelie** are documented in this file.

## [1.0.0] - 2026-12-06

### Added
- **Full Flutter + Flame Engine Architecture (`com.zantech.winkwheelie`):** Clean Architecture + MVVM + TDD rewrite replacing the deprecated Meta Spark AR project (`legacy/spark_ar/`).
- **Zero-Copy Native Android Vision Bridge:** CameraX HD GPU texture preview (`720×1280`) paired with a low-latency `320×240` reusable-buffer MediaPipe Face Landmarker `1.3.0` (`LIVE_STREAM`, 52 blendshapes) pipeline.
- **Full-Screen AR Mode & Tap Fallback:** Live front-camera sky backdrop when blink controls are enabled; camera automatically powers off with a sunny animated sky fallback when disabled.
- **Dynamic 5-Phase Day Cycle:** Smooth color-interpolated transitions across Morning, Noon, Afternoon, Dusk, and Night with moving sun arc, twinkling stars, crescent moon, and automatic bicycle headlight beam.
- **5 Dynamic Weather Systems:** Smooth crossfading Clear, Windy (with swirling leaves), Rain (with splashes & lightning), Snow, and Sandstorm effects.
- **6-Frame Cyclist Animations & Symmetrical Roadside Scenery:** 4-frame 360° pedaling, expressive wheelie jumps, squash-and-stretch landings with tire dust particles, matching top/bottom red-white curbs, and 1.15× parallax foreground greenery.
- **Arcade Audio Engine:** Upbeat looping arcade BGM + 6 normalized SFX (`jump`, `land`, `score`, `gameover`, `new_record`, `button`) with `AndroidAudioFocus.none` on SFX players and persistent mute toggle.
- **Play Store Branding & ASO Kit:** Custom 1024×1024 master icon, Android Adaptive & mipmap icons, 15 iOS AppIcon sizes, 512×512 Play Store icon, 1024×500 feature graphic, and bilingual ASO/SEO guide (`docs/store/play-store-aso-seo.md`).

### Fixed
- Resolved all 7 critical bugs from the legacy Spark AR prototype (inverted collision/phantom score, `maxCount: 5` score wrap-around, broken obstacle randomizer, non-stopping game-over loop & 2-tap restart, mid-air double-blink race condition, untextured Game Over screen, and uncompressed PNG bloat).
- Upgraded `com.google.mediapipe:tasks-vision` to `1.3.0` with `useLegacyPackaging = false`, achieving **100% Android 16 KB page size compliance** across all 64-bit `.so` libraries.
- Hardened `.gitignore` against accidental commits of keystores, signing configs, and credentials.
