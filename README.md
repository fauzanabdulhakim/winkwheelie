<p align="center">
  <img src="store_assets/play_store_feature_graphic_1024x500.png" alt="Wink Wheelie — Game AR Sepeda Kontrol Kedipan Mata" width="100%" />
</p>

<h1 align="center">Wink Wheelie</h1>

<p align="center">
  <strong>Game AR 2D Endless Runner sepeda tanpa sentuh — setiap kedipan mata memicu aksi lompat <em>wheelie</em> secara real-time.</strong><br/>
  Dibangun dengan Flutter, Flame Engine, dan jembatan Native Android CameraX + Google MediaPipe Face Landmarker berlatensi rendah.
</p>

<p align="center">
  <a href="https://github.com/fauzanabdulhakim/winkwheelie/actions/workflows/flutter-ci.yml"><img src="https://img.shields.io/badge/CI-Flutter_Analyze_%26_Test-2563EB?logo=githubactions&logoColor=white" alt="Flutter CI" /></a>
  <img src="https://img.shields.io/badge/Package-com.zantech.winkwheelie-6366F1" alt="Package com.zantech.winkwheelie" />
  <img src="https://img.shields.io/badge/Flutter-3.50%2B-02569B?logo=flutter&logoColor=white" alt="Flutter 3.50+" />
  <img src="https://img.shields.io/badge/Flame_Engine-1.38-F97316" alt="Flame Engine 1.38" />
  <img src="https://img.shields.io/badge/MediaPipe-Tasks_Vision_1.3.0-0EA5E9" alt="MediaPipe 1.3.0" />
  <img src="https://img.shields.io/badge/Android-API_36_%7C_16_KB_Ready-22C55E?logo=android&logoColor=white" alt="Android API 36 & 16 KB Ready" />
  <img src="https://img.shields.io/badge/Privasi-100%25_On--Device-10B981" alt="Privasi 100% On-Device" />
  <a href="LICENSE"><img src="https://img.shields.io/badge/Lisensi-MIT-F59E0B" alt="Lisensi MIT" /></a>
</p>

---

## Ringkasan Proyek

**Wink Wheelie** (`com.zantech.winkwheelie`) adalah permainan mobile arkade 2D *Augmented Reality* (AR) yang berevolusi dari prototipe lawas Meta Spark AR (diarsipkan di `legacy/spark_ar/` setelah penghentian resmi Meta Spark pada 14 Januari 2025).

Alih-alih bergantung pada runtime filter media sosial yang telah ditutup, Wink Wheelie berjalan mandiri secara native di Android & iOS dengan deteksi kedipan mata *on-device* ultra-cepat menggunakan **Google MediaPipe Face Landmarker** (52 *facial blendshapes*) dan rendering 2D mulus 60–120 FPS berbasis **Flame Engine**.

---

## Fitur Utama

- **Pipeline AR Kedipan Mata Zero-Copy (Native Kotlin):**
  - **CameraX Preview HD (`720×1280`)** dirender langsung ke GPU `TextureRegistry` milik Flutter (tanpa salin byte ke Dart).
  - **Pipeline Analisis Ringan (`320×240` RGBA)** dengan *reusable `Bitmap` buffer* (aman terhadap *row stride* berbagai chipset & *thread-safe*) menjalankan **MediaPipe Face Landmarker (`LIVE_STREAM`)** di luar UI thread.
  - Hanya nilai *blendshape* ringan (`eyeBlinkLeft`, `eyeBlinkRight`, ~40 byte) yang dialirkan ke Dart via `EventChannel`, lalu disaring oleh `BlinkDetector` berbasis *hysteresis* + *debounce*.
- **Mode Ganda (Latar Kamera AR Penuh & Mode Ketuk Layar):**
  - **Mode AR Aktif:** Kamera depan tampil sebagai latar langit permainan yang hidup, lengkap dengan meteran kedipan real-time, slider sensitivitas, dan tombol *flip* kamera.
  - **Mode AR Nonaktif:** Kamera mati sepenuhnya untuk menghemat baterai dan menjaga privasi; latar berganti menjadi pemandangan langit animasi penuh dan game dimainkan lewat ketukan layar atau tombol `Spasi`.
- **Siklus 5 Fase Waktu & 5 Sistem Cuaca Dinamis:**
  - Transisi warna mulus dari **Pagi → Siang → Sore → Senja → Malam** dengan busur matahari bergerak, bintang berkedip, bulan sabit, dan **lampu depan sepeda otomatis** di malam hari.
  - Efek cuaca *crossfade* mulus: **Cerah** (burung terbang), **Berangin** (garis angin & daun berterbangan), **Hujan** (rintik berlapis, percikan aspal & kilat), **Salju** (serpihan melayang), dan **Badai Pasir** (kabut debu keemasan).
- **Animasi Pesepeda 6-Frame & Dunia Parallax:**
  - Siklus gowes 4-frame 360° yang mengikuti kecepatan laju, aksi lompat *wheelie*, animasi mendarat *squash-and-stretch* dengan partikel debu ban, trotoar merah-putih simetris, dan tanaman tepi jalan parallax 1,15×.
- **Mesin Audio Arkade (BGM + 6 SFX):**
  - Musik latar arkade *looping* ditambah 6 efek suara terpisah (`jump`, `land`, `score`, `gameover`, `new_record`, `button`) dengan `AndroidAudioFocus.none` pada seluruh SFX agar tidak pernah memutus BGM, serta tombol *mute* persisten.
- **Siap Kebijakan Google Play Store 2026:**
  - Menargetkan **Android 16 (API 36)** dengan dukungan *edge-to-edge* penuh (`SafeArea` + responsif portrait/landscape/tablet).
  - **100% Patuh Android 16 KB Memory Page Size** (`tasks-vision:1.3.0`, `minSdk = 28`, `useLegacyPackaging = false`, terverifikasi 16 KB ELF alignment pada `arm64-v8a` & `x86_64`).
  - Dilengkapi aturan R8/ProGuard khusus MediaPipe (`proguard-rules.pro`), `debugSymbolLevel = "SYMBOL_TABLE"`, *in-app Prominent Disclosure* sebelum izin kamera, tombol Pengaturan Aplikasi untuk *permanently denied*, serta halaman **Kebijakan Privasi** resmi.

---

## Arsitektur (Clean Architecture + MVVM + TDD)

```text
winkwheelie/
├── lib/
│   ├── main.dart                                   # Titik masuk & konfigurasi Edge-to-Edge
│   ├── app/wink_wheelie_app.dart                   # Komposisi dependensi & MaterialApp
│   ├── core/
│   │   ├── constants/                              # AssetPaths & GameConfig (fisika, hitbox, ambang)
│   │   └── theme/app_theme.dart                    # Palet warna & gaya komponen terpadu
│   ├── domain/                                     # Pure Dart (100% unit-testable, bebas dependensi Flutter)
│   │   ├── entities/                               # BlinkSample, GameStatus, RunnerEntity, ObstacleEntity, EnvironmentState
│   │   ├── repositories/                           # Kontrak VisionTracking, HighScore, & GameAudio
│   │   └── services/                               # BlinkDetector, GameEngine, EnvironmentDirector
│   ├── data/
│   │   ├── datasources/native_vision_channel.dart  # MethodChannel & EventChannel (com.zantech.winkwheelie)
│   │   └── repositories/                           # NativeVision, SharedPreferences, & AssetAudio
│   └── presentation/
│       ├── game/wink_wheelie_flame_game.dart       # Renderer 2D Flame (siklus hari, cuaca, parallax, partikel)
│       ├── viewmodels/game_viewmodel.dart          # Orkestrator state MVVM (ChangeNotifier)
│       ├── screens/game_screen.dart                # Layar utama, manajemen lifecycle & SafeArea
│       └── widgets/                                # ArCameraBackground, HUD, Start/Pause/GameOver, & Privacy Disclosure
├── android/
│   ├── key.properties.example                      # Template konfigurasi Upload Keystore rilis Play Store
│   └── app/
│       ├── build.gradle.kts                        # Konfigurasi com.zantech.winkwheelie, signing, R8, & 16 KB
│       ├── proguard-rules.pro                      # Aturan keep R8/ProGuard untuk MediaPipe JNI & Protobuf
│       └── src/main/
│           ├── AndroidManifest.xml                 # Least-privilege CAMERA + uses-feature required="false"
│           ├── assets/face_landmarker.task         # Model resmi Google MediaPipe Face Landmarker (3,58 MB)
│           └── kotlin/com/zantech/winkwheelie/
│               ├── MainActivity.kt                 # FlutterFragmentActivity, kanal native, izin kamera & rotasi
│               └── FaceBlinkVisionManager.kt       # CameraX + MediaPipe 1.3.0 LIVE_STREAM + GPU SurfaceTexture
├── assets/                                         # Sprite 2D teroptimasi, audio WAV, & aset master branding
├── store_assets/                                   # Ikon Play Store (512×512) & Feature Graphic (1024×500)
├── test/                                           # Suite pengujian unit & widget TDD (24 pengujian lulus)
├── docs/
│   ├── privacy-policy.html                         # Halaman HTML Kebijakan Privasi siap GitHub Pages
│   ├── research/audit-kesiapan-play-store.md       # Audit menyeluruh kebijakan Google Play Store 2025–2026
│   ├── research/audit-dan-migrasi-project-ar.md    # Studi teknis & riwayat migrasi dari Meta Spark AR
│   ├── store/play-store-aso-seo.md                 # Panduan ASO/SEO & metadata Google Play Store (ID & EN)
│   └── github/about-and-release.md                 # Metadata About, Topics, & catatan rilis GitHub
├── PRIVACY_POLICY.md                               # Kebijakan Privasi resmi (ID & ringkasan EN)
├── CHANGELOG.md                                    # Riwayat perubahan versi
├── CONTRIBUTING.md                                 # Panduan kontribusi
├── SECURITY.md                                     # Kebijakan keamanan & pelaporan kerentanan
└── LICENSE                                         # Lisensi MIT
```

---

## Memulai Pengembangan

### Prasyarat

- **Flutter SDK** `>= 3.24` *(terverifikasi pada Flutter `3.50.1` / Dart `3.14.0`)*
- **Android SDK** dengan Android Gradle Plugin `9.3.1`, Gradle `9.5.0`, NDK `28.2+`, dan perangkat fisik Android (`minSdk 28` / Android 9+) untuk pengujian kamera AR langsung.

### Perintah Pengembangan & Pengujian

```bash
# 1. Pasang seluruh dependensi
flutter pub get

# 2. Jalankan analisis statis (target: 0 isu)
flutter analyze

# 3. Jalankan seluruh pengujian unit & widget TDD (24 pengujian)
flutter test

# 4. Jalankan pada perangkat Android terhubung
flutter run
```

### Panduan Build Rilis Google Play Store (AAB)

1. **Siapkan Upload Keystore (simpan di luar folder repositori):**
   ```bash
   keytool -genkey -v -keystore /lokasi/aman/winkwheelie-upload-keystore.jks \
     -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. **Buat konfigurasi penandatanganan lokal:**  
   Salin [`android/key.properties.example`](android/key.properties.example) menjadi `android/key.properties` dan isi kredensial keystore Anda *(file ini sudah masuk `.gitignore` dan tidak akan pernah ter-commit)*.
3. **Bangun Android App Bundle (`.aab`) terobfuskasi & siap 16 KB:**
   ```bash
   flutter build appbundle --release \
     --obfuscate \
     --split-debug-info=build/app/outputs/symbols
   ```
4. **Uji rilis pada perangkat fisik** sebelum unggah ke jalur *Closed Testing* / *Production* Google Play Console.

---

## Privasi & Keamanan

- **Hanya Izin Kamera (`CAMERA`):** Versi rilis produksi tidak meminta izin `INTERNET`, `RECORD_AUDIO`, lokasi, kontak, ataupun `AD_ID`.
- **100% Pemrosesan Lokal (*On-Device*):** Inferensi wajah MediaPipe berjalan eksklusif di RAM perangkat; tidak ada gambar, video, atau templat wajah yang disimpan maupun dikirim ke server mana pun.
- **Transparansi Penuh:** Aplikasi menampilkan *Prominent Disclosure* sebelum izin kamera diminta pertama kali serta menyediakan dialog & tautan Kebijakan Privasi langsung di menu utama.
- Baca selengkapnya di [`PRIVACY_POLICY.md`](PRIVACY_POLICY.md) dan [`SECURITY.md`](SECURITY.md).

---

## Dokumentasi Terkait

- **Audit Kesiapan Google Play Store (2025–2026):** [`docs/research/audit-kesiapan-play-store.md`](docs/research/audit-kesiapan-play-store.md)
- **Panduan ASO & SEO Google Play Store:** [`docs/store/play-store-aso-seo.md`](docs/store/play-store-aso-seo.md)
- **Riwayat Audit & Migrasi Meta Spark AR:** [`docs/research/audit-dan-migrasi-project-ar.md`](docs/research/audit-dan-migrasi-project-ar.md)
- **Metadata Repositori & Catatan Rilis GitHub:** [`docs/github/about-and-release.md`](docs/github/about-and-release.md)
- **Riwayat Perubahan:** [`CHANGELOG.md`](CHANGELOG.md)

---

## Kontribusi & Lisensi

Kontribusi sangat terbuka! Silakan baca [`CONTRIBUTING.md`](CONTRIBUTING.md) sebelum membuat Pull Request.  
Proyek ini dirilis di bawah lisensi **MIT** — lihat berkas [`LICENSE`](LICENSE) untuk rincian lengkap.
