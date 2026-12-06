# Catatan Perubahan (Changelog)

Seluruh perubahan penting pada **Wink Wheelie** (`com.zantech.winkwheelie`) dicatat dalam dokumen ini mengikuti format [Keep a Changelog](https://keepachangelog.com/id/1.1.0/) dan [Semantic Versioning](https://semver.org/lang/id/).

## [Unreleased] — Persiapan Rilis Google Play Store

### Ditambahkan
- **Konfigurasi Signing Rilis & Simbol Debug Native:** Dukungan pembacaan `android/key.properties` otomatis pada `android/app/build.gradle.kts`, template aman `android/key.properties.example`, dan `ndk { debugSymbolLevel = "SYMBOL_TABLE" }` untuk Android Vitals Play Console.
- **Aturan R8 / ProGuard Produksi (`android/app/proguard-rules.pro`):** Aturan *keep* komprehensif untuk `com.google.mediapipe.**`, JNI `native <methods>`, Protobuf Lite (`GeneratedMessageLite`), dan jembatan native `com.zantech.winkwheelie`.
- **Prominent Disclosure & Kebijakan Privasi Resmi:** Overlay persetujuan privasi kamera saat *cold start* pertama (`CameraDisclosureOverlay`), dialog Kebijakan Privasi in-app di `StartMenuOverlay`, dokumen resmi `PRIVACY_POLICY.md`, serta halaman statis `docs/privacy-policy.html` siap GitHub Pages.
- **Penanganan Izin Kamera Ditolak Permanen:** Deteksi `permanentlyDenied` di `MainActivity.kt` disertai method native `openAppSettings` (`ACTION_APPLICATION_DETAILS_SETTINGS`) dan tombol cepat *"Buka Pengaturan Izin Kamera"* di UI.
- **Standar Repositori Publik Profesional:** Penambahan `LICENSE` (MIT), `CONTRIBUTING.md`, `SECURITY.md`, template GitHub Issue/PR, workflow GitHub Actions CI (`flutter-ci.yml`), serta laporan audit primer [`docs/research/audit-kesiapan-play-store.md`](docs/research/audit-kesiapan-play-store.md).
- **Cakupan Pengujian TDD Diperluas (24 Pengujian):** Menambahkan pengujian unit & widget untuk Prominent Disclosure, pencegahan race condition lifecycle izin kamera, `permanentlyDenied`, dialog privasi, dan tata letak Game Over landscape bebas overflow.

### Diperbaiki
- **Race Condition Izin Kamera Pertama Kali:** Menghilangkan bentrokan `ALREADY_STARTING` antara `AppLifecycleState.inactive` saat dialog izin sistem muncul dengan `MainActivity.onRequestPermissionsResult()`, serta antrean `pendingStartResults` yang aman.
- **Keamanan Thread Native & Orphan Camera Bind (`FaceBlinkVisionManager.kt`):** Sinkronisasi penutupan `faceLandmarker.close()` terhadap `analyzeFrame()` menggunakan `landmarkerLock` (mencegah risiko `SIGSEGV`), guard pembatalan `isStarting` pada callback asinkron CameraX, dan penyalinan buffer RGBA aman terhadap *row stride* perangkat tertentu.
- **Edge-to-Edge Android 16 (API 36) & Rotasi Landscape:** Aktivasi eksplisit `edgeToEdge` di `main.dart` & `MainActivity.kt`, pembungkusan `SafeArea` pada seluruh menu overlay, penambahan `SingleChildScrollView` pada `GameOverOverlay`, serta pembaruan rotasi target CameraX saat orientasi layar/tablet berubah.
- **Manifest Hardware Feature Filtering:** Menambahkan `android.hardware.camera` dan `android.hardware.camera.autofocus` dengan `android:required="false"` serta `android:allowBackup="false"` pada `AndroidManifest.xml`.
- **Pembersihan Sisa Rename Folder & Metadata ASO:** Membersihkan referensi path lama `game_blink_sparkAr` / `blink_runner_ar` pada konfigurasi IDE & cache build, serta membersihkan kata promosi/merek pihak ketiga pada panduan ASO `docs/store/play-store-aso-seo.md`.

---

## [1.0.0] - 2026-12-06

### Ditambahkan
- **Arsitektur Penuh Flutter + Flame Engine (`com.zantech.winkwheelie`):** Penulisan ulang total berbasis Clean Architecture + MVVM + TDD menggantikan prototipe Meta Spark AR (`legacy/spark_ar/`).
- **Jembatan Vision Native Zero-Copy Android:** Pratinjau GPU CameraX HD (`720×1280`) dipadukan dengan pipeline analisis `320×240` *reusable buffer* menggunakan Google MediaPipe Face Landmarker `1.3.0` (`LIVE_STREAM`, 52 *blendshapes*).
- **Mode AR Penuh & Mode Ketuk Layar:** Latar kamera depan penuh saat kontrol kedipan aktif, dan kamera otomatis nonaktif dengan latar langit animasi cerah saat dimatikan.
- **Siklus 5 Fase Waktu & 5 Cuaca Dinamis:** Transisi halus Pagi, Siang, Sore, Senja, dan Malam (dengan bintang, bulan sabit, serta lampu sepeda otomatis) bersama cuaca Cerah, Berangin, Hujan, Salju, dan Badai Pasir.
- **Animasi Pesepeda 6-Frame & Dunia Parallax:** Siklus gowes 4-frame 360°, lompat *wheelie*, mendarat *squash-and-stretch* dengan partikel debu ban, trotoar merah-putih simetris, dan tanaman parallax 1,15×.
- **Mesin Audio Arkade:** BGM *looping* ceria + 6 efek suara terpisah dengan pemisahan `AndroidAudioFocus` dan tombol bisu persisten.
- **Kit Branding & ASO Play Store:** Ikon master `1024×1024`, Android Adaptive Icon, 15 ukuran AppIcon iOS, ikon Play Store `512×512`, Feature Graphic `1024×500`, dan panduan ASO dwibahasa (`docs/store/play-store-aso-seo.md`).

### Diperbaiki
- Menuntaskan seluruh 7 bug kritis dari prototipe Spark AR lama (tabrakan terbalik/skor palsu, batas skor `maxCount: 5`, randomizer rintangan rusak, loop Game Over tidak berhenti & restart 2 ketukan, double-blink di udara, layar Game Over putih polos, serta ukuran aset PNG yang belum terkompresi).
- Memperbarui `com.google.mediapipe:tasks-vision` ke `1.3.0` dengan `useLegacyPackaging = false` sehingga mencapai **100% kepatuhan Android 16 KB Page Size** pada seluruh pustaka `.so` 64-bit.
- Memperketat `.gitignore` terhadap file keystore, konfigurasi penandatanganan, dan kredensial lokal.
