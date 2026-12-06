# GitHub Repository Metadata — Wink Wheelie

## Repository Name
`winkwheelie`

## Repository URL
`https://github.com/fauzanabdulhakim/winkwheelie`

## GitHub About (Description — max 350 chars)
`Hands-free 2D AR endless runner bike game controlled by real-time eye blinks! Built with Flutter, Flame Engine, and a zero-copy Native CameraX + MediaPipe Face Landmarker (16 KB page-size ready) bridge.`

## GitHub Topics (Tags)
`flutter`, `flame-engine`, `mediapipe`, `augmented-reality`, `face-tracking`, `blink-detection`, `endless-runner`, `mobile-game`, `android`, `camerax`, `kotlin`, `dart`, `clean-architecture`, `mvvm`

---

## GitHub Release `v1.0.0`

**Tag:** `v1.0.0`  
**Title:** `Wink Wheelie v1.0.0 — Initial Flutter + MediaPipe AR Release`

### Release Notes (English)

```markdown
## 🚲👁️ Wink Wheelie v1.0.0

We are excited to launch **Wink Wheelie v1.0.0** (`com.zantech.winkwheelie`), a complete ground-up rewrite from the discontinued Meta Spark AR prototype into a standalone, privacy-first **Flutter + Flame Engine + Native MediaPipe AR** mobile game!

### ✨ Highlights
- **Real-Time Eye-Blink Controls (AR Mode):** Zero-copy CameraX GPU preview (`720×1280`) + reusable-buffer `320×240` MediaPipe Face Landmarker `1.3.0` pipeline delivering ultra-low latency blink detection.
- **Full-Screen AR Sky & Tap Fallback:** See yourself in the live game sky while AR controls are active, or toggle AR off anytime to shut down the camera and race under an animated scenic sky using screen taps.
- **5-Phase Day Cycle & 5 Dynamic Weathers:** Smooth transitions from **Morning → Noon → Afternoon → Dusk → Night** (with twinkling stars, crescent moon, and automatic bike headlight) paired with **Clear, Windy, Rain, Snow, and Sandstorm** weather systems.
- **6-Frame Animated Cyclist & Parallax World:** True 4-frame pedaling, wheelie jumps, squash-and-stretch landings with tire dust particles, and symmetrical red-white road curbs with parallax roadside scenery.
- **Arcade BGM & 6 Crisp SFX:** Upbeat looping soundtrack + jump, land, score, game over, new record, and button SFX with proper Android AudioFocus separation and persistent mute.
- **Android 16 KB Page Size Compliant:** Verified 100% 16 KB ELF & ZIP alignment across all 64-bit native `.so` libraries (`arm64-v8a` & `x86_64`), targeting Android 9+ (`minSdk 28`).
- **100% On-Device Privacy:** Camera-only permission (no microphone), zero face data stored or transmitted.

### ✅ Verification
- `flutter analyze`: **0 issues**
- `flutter test`: **21 / 21 unit & widget tests passing**
- 16 KB ELF & ZIP audit: **100% compliant**
```
