# Privacy Policy — Wink Wheelie

**Last updated:** December 6, 2026  
**Developer:** ZanTech (Fauzan Abdul Hakim)  
**Application ID:** `com.zantech.winkwheelie`  
**Hosted Web Version:** https://fauzanabdulhakim.github.io/winkwheelie/privacy-policy.html  
**Contact:** [GitHub Issues — winkwheelie](https://github.com/fauzanabdulhakim/winkwheelie/issues)

---

## 1. Privacy Commitment

**Wink Wheelie** is a 2D Augmented Reality (AR) endless runner mobile game built on a strict **100% On-Device Privacy** architecture.

We **do not collect, store, sell, or share** your personal information, photographs, video recordings, or facial biometric data with any developer server or third party.

---

## 2. Camera Permission & Face Data Processing

### Why does the app request `android.permission.CAMERA`?
Front-camera access is used **exclusively** for real-time eye-blink jump detection and for rendering the live camera sky backdrop while **AR Mode** is enabled on Android.

### How is face data processed?
1. **100% On-Device in Volatile RAM:**  
   Every camera frame is processed locally in device memory using the bundled **Google MediaPipe Face Landmarker** model (`face_landmarker.task`).
2. **Ephemeral Blink Scores Only:**  
   MediaPipe extracts only two transient numeric blendshape values (`eyeBlinkLeft` and `eyeBlinkRight`) to trigger cyclist jumps. Each camera frame is discarded immediately after inference.
3. **Zero Recording, Storage, or Upload:**  
   - No photos, screenshots, videos, face meshes, landmarks, or biometric templates are saved to internal or external storage.
   - No camera or facial data is ever transmitted to any server. Production release builds explicitly remove `INTERNET` and `ACCESS_NETWORK_STATE` permissions.
4. **Full User Control:**  
   You may decline camera access or turn off **AR Blink Control** at any time from the in-game menu. Turning AR off immediately releases the camera hardware and lets you keep playing in **Tap Mode**.

---

## 3. Locally Stored Preferences

Wink Wheelie stores only simple, non-personal gameplay preferences locally on your device via `SharedPreferences`:
- `high_score` — Your local best score
- `sensitivity` — Your preferred blink sensitivity level
- `audio_muted` — Your audio mute setting
- `camera_disclosure_accepted` — Your in-app camera disclosure preference

These values are not tied to your identity, never leave your device, and can be deleted at any time via your device's App Settings or by uninstalling the app.

---

## 4. Permissions Not Requested

Following the principle of least privilege, Wink Wheelie does **not** request or access:
- Internet or network access (`INTERNET`, `ACCESS_NETWORK_STATE`) in production release builds
- Microphone / audio recording (`RECORD_AUDIO`)
- GPS or approximate location
- Contacts, SMS, call logs, or external storage files
- Advertising ID (`AD_ID`)

---

## 5. Ads, Analytics, Accounts & Third-Party SDKs

- **No Advertisements:** The app displays zero third-party ads.
- **No Analytics or Trackers:** No behavioral tracking or telemetry SDKs are embedded.
- **No User Accounts:** Play completely offline without registration or sign-in.
- **On-Device Libraries Only:** Flutter, Flame Engine, AndroidX CameraX, Google MediaPipe Tasks Vision, `audioplayers`, and `shared_preferences` run locally without transmitting user data.

---

## 6. Children's Privacy

Wink Wheelie is safe for general audiences and does not collect personal information from anyone, including children under 13. The app has no ads, no in-app purchases, and no online chat or multiplayer features.

---

## 7. Changes to This Policy

We may update this Privacy Policy as new features are introduced. Updates will be published in this document and on the hosted Privacy Policy page with a revised date.

---

## 8. Contact

If you have questions or privacy inquiries, please contact the developer via the official repository:
- **Repository:** https://github.com/fauzanabdulhakim/winkwheelie
- **Issue Tracker:** https://github.com/fauzanabdulhakim/winkwheelie/issues
