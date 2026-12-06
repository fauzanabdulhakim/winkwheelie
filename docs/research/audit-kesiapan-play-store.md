# Audit Mendalam Kesiapan Rilis Google Play Store — **Wink Wheelie**

> **Tanggal Audit:** 6 Desember 2026  
> **Proyek:** Wink Wheelie (`com.zantech.winkwheelie`, versi `1.0.0+1`)  
> **Stack Aktual:** Flutter `3.50.1` (Dart `3.14.0`) + Flame `1.38.2` + Native Android CameraX `1.4.1` + MediaPipe Tasks Vision `1.3.0` + AGP `9.3.1` + Gradle `9.5.0` + Kotlin `2.4.20` + NDK `28.2.13676358`  
> **Ruang Lingkup:** Audit menyeluruh kebijakan resmi Google Play Store (2025–2026) berbasis sumber primer resmi, verifikasi biner ELF 16 KB & AAR lokal, serta inspeksi seluruh kode sumber Kotlin/Dart, Gradle, Manifest, aset game, dan aset Store Listing di `D:\Data\projectMobile\winkwheelie`.

---

## 1. Ringkasan Eksekutif

Secara fondasi arsitektur dan kompatibilitas platform Android terbaru, **Wink Wheelie** sudah berada di jalur yang sangat baik:
- **Target API Level:** Sudah otomatis mengarah ke **Android 16 (API 36)** melalui `flutter.targetSdkVersion` di Flutter `3.50.1` — **LULUS** tenggat wajib Google Play 31 Agustus 2026 (API 36).
- **16 KB Memory Page Sizes:** Terverifikasi secara empiris pada level biner ELF `PT_LOAD` (`libmediapipe_tasks_jni.so = 16384`, `libdartjni.so = 16384`, `libflutter.so = 65536`) + `jniLibs.useLegacyPackaging = false` — **LULUS** penuh tanpa perlu pengecualian.
- **Privasi & Least Privilege:** Main `AndroidManifest.xml` tidak meminta izin `INTERNET`, `RECORD_AUDIO`, lokasi, maupun `AD_ID`; seluruh inferensi wajah berjalan 100% *on-device* di RAM menggunakan model lokal `face_landmarker.task` (3,58 MB).
- **Aset Grafis Utama:** Ikon Play Store (`512×512`, 32-bit PNG, 454 KB) dan Feature Graphic (`1024×500`, 24-bit PNG tanpa alpha, 654 KB) sudah **LULUS** spesifikasi resmi.

Namun, proyek ini **BELUM SIAP DIUNGGAH KE GOOGLE PLAY CONSOLE** karena ditemukan **4 BLOCKER kritis**, **5 temuan PRIORITAS TINGGI (HIGH)**, **4 temuan SEDANG (MEDIUM)**, dan **7 tindakan manual wajib di Play Console**:

1. **BLOCKER-01 (Build Signing):** `android/app/build.gradle.kts:37` masih menandatangani build `release` dengan **`debug` keystore** (`signingConfig = signingConfigs.getByName("debug")`). Google Play Console akan langsung menolak AAB.
2. **BLOCKER-02 (R8 Release Crash Risk pada MediaPipe):** Inspeksi langsung `FlutterPlugin.kt:212` membuktikan Flutter `3.50.1` **otomatis mengaktifkan `isMinifyEnabled = true` & `isShrinkResources = true`** pada build release, sementara inspeksi langsung AAR `tasks-vision-1.3.0.aar` dan `tasks-core-1.3.0.aar` membuktikan **MediaPipe `1.3.0` TIDAK menyertakan `proguard.txt` (consumer ProGuard rules)** dan proyek **belum memiliki `android/app/proguard-rules.pro`**. Build release berisiko tinggi *crash* (`UnsatisfiedLinkError` / `NoSuchMethodError` / `ExceptionInInitializerError`) pada panggilan JNI/Protobuf MediaPipe.
3. **BLOCKER-03 (Race Condition Izin Kamera Pertama Kali):** Saat pengguna baru menekan **"Izinkan"** pada dialog izin `CAMERA` Android, `AppLifecycleState.inactive -> resumed` memicu `GameViewModel.handleAppResumed()` → `startVisionTracking()` secara paralel dengan `MainActivity.onRequestPermissionsResult()` → `startVisionSession()`. Keduanya bertabrakan pada `isStarting.compareAndSet(false, true)` di `FaceBlinkVisionManager.kt:95`, menghasilkan error `ALREADY_STARTING` yang membuat `GameViewModel:103-105` **otomatis mematikan mode AR (`_blinkControlEnabled = false`)** tepat setelah izin diberikan! Ditambah belum adanya *in-app prominent disclosure / rationale* sebelum dialog izin sistem.
4. **BLOCKER-04 (Privacy Policy URL & Akses In-App + Screenshots):** Google Play mewajibkan **Privacy Policy URL HTTPS aktif** untuk *semua* aplikasi (bahkan yang tidak mengumpulkan data) serta minimal **2 screenshot ponsel** (disarankan 4–8 screenshot) di Play Console; keduanya belum tersedia/diterbitkan.

---

## 2. Matriks Ringkasan Status Kesiapan Google Play Store

| ID | Kategori Persyaratan | Status | Prioritas | Bukti Aktual di Repositori | Aksi Konkret yang Diperlukan |
| :--- | :--- | :---: | :---: | :--- | :--- |
| **G-01** | Target API Level (API 36 per 31 Agt 2026) | **LULUS** | — | `android/app/build.gradle.kts:9,24` memakai `flutter.compileSdkVersion` & `flutter.targetSdkVersion` (`36` di Flutter `3.50.1`) | Pertahankan; uji langsung di emulator/perangkat Android 16 (API 36). |
| **G-02** | 16 KB Memory Page Sizes (Android 15+) | **LULUS** | — | `build.gradle.kts:23,42-46,67` (`minSdk=28`, `useLegacyPackaging=false`, `tasks-vision:1.3.0`); NDK `28.2.13676358`; semua `.so` 64-bit terverifikasi `p_align >= 16384` | Lakukan verifikasi akhir pada `.aab` release menggunakan `bundletool`/APK Analyzer sebelum upload. |
| **G-03** | Release Signing & Upload Keystore (`key.properties`) | **BLOCKER** | **Blocker** | `android/app/build.gradle.kts:33-39` memakai `signingConfigs.getByName("debug")`; belum ada `signingConfigs.create("release")` | Buat upload keystore (`keytool`), buat `android/key.properties` (sudah di-`.gitignore`), dan konfigurasikan `signingConfigs` di `build.gradle.kts`. |
| **G-04** | R8/ProGuard Rules untuk MediaPipe & Mapping File | **BLOCKER** | **Blocker** | Tidak ada `android/app/proguard-rules.pro`; `tasks-vision-1.3.0.aar` & `tasks-core-1.3.0.aar` **tanpa `proguard.txt`**; Flutter `3.50.1` otomatis menyalakan `isMinifyEnabled = true` | Tambahkan `android/app/proguard-rules.pro` dengan keep rules MediaPipe/JNI/Protobuf & uji fisik APK/AAB release! |
| **G-05** | Kamera Runtime Permission, Lifecycle Race & Prominent Disclosure | **BLOCKER** | **Blocker** | `MainActivity.kt:62-119`, `GameScreen:55-63`, `GameViewModel.kt:68-109,226-239`, `FaceBlinkVisionManager.kt:95` | Perbaiki race condition `requestPermissions` vs `onResume`; tambah dialog *in-app prominent disclosure* sebelum izin kamera; tambah tombol *Buka Pengaturan* saat *permanently denied*. |
| **G-06** | Privacy Policy URL Aktif & Tautan In-App | **BLOCKER** | **Blocker** | Belum ada file kebijakan privasi terpublikasi (HTTPS); `StartMenuOverlay.dart:243` hanya teks 1 baris tanpa tautan/dialog kebijakan lengkap | Publikasikan halaman Privacy Policy HTTPS (mis. GitHub Pages) & sediakan tombol/dialog *Kebijakan Privasi* di dalam `StartMenuOverlay`. |
| **G-07** | Native Debug Symbols (`ndk.debugSymbolLevel`) & Dart Obfuscation | **PERLU PERBAIKAN** | **High** | `android/app/build.gradle.kts:33-39` belum mengatur `ndk { debugSymbolLevel = "SYMBOL_TABLE" }` atau `"FULL"` | Tambahkan `ndk { debugSymbolLevel = "SYMBOL_TABLE" }` pada `buildTypes.release` dan bangun dengan `--obfuscate --split-debug-info`. |
| **G-08** | Native Thread Safety & Orphan Camera Bind (`FaceBlinkVisionManager`) | **PERLU PERBAIKAN** | **High** | `FaceBlinkVisionManager.kt:110-203,218-236,278-320` (`faceLandmarker?.close()` di Main Thread vs `detectAsync()` di `analysisExecutor`) | Serialisasi penutupan `faceLandmarker` di `analysisExecutor` (atau pakai lock); cek `if (!isStarting.get()) return@addListener` di `cameraProviderFuture`. |
| **G-09** | Edge-to-Edge Mandatory (API 36) & Overflow Overlay | **PERLU PERBAIKAN** | **High** | `game_screen.dart:153-199` overlay menu tanpa `SafeArea`; `game_over_overlay.dart:27-35` tanpa `SingleChildScrollView`; `MainActivity.kt` belum eksplisit `enableEdgeToEdge()` | Bungkus semua overlay dengan `SafeArea`, tambah `SingleChildScrollView` pada `GameOverOverlay`, dan uji edge-to-edge pada Android 15/16 (portrait & landscape). |
| **G-10** | Large Screen Resizability & Rotasi Kamera AR Landscape (API 36) | **PERLU PERBAIKAN** | **High** | `lib/main.dart:9-13` mengizinkan landscape, namun `FaceBlinkVisionManager.kt:186-193,302-307` mengasumsikan orientasi portrait statis | Adaptasikan target rotasi `Preview`/`ImageAnalysis` & `displayW/displayH` terhadap `display.rotation` saat orientasi/ukuran jendela berubah. |
| **G-11** | Manifest Hardware Feature Filtering (`CAMERA`) | **PERLU PERBAIKAN** | **Medium** | `AndroidManifest.xml:3-6` hanya menyetel `camera.front` `required="false"`, belum `android.hardware.camera` & `camera.autofocus` | Tambahkan `<uses-feature android:name="android.hardware.camera" android:required="false" />` dan `camera.autofocus` `required="false"`. |
| **G-12** | Store Listing Assets (Screenshots) & Audit Teks ASO | **PERLU PERBAIKAN** | **Medium** | `store_assets/` baru punya icon `512×512` & feature graphic `1024×500`; belum ada screenshot. `play-store-aso-seo.md:28,37,84` memuat kata `"gratis"` & nama merek pihak ketiga | Ambil min. 4 screenshot `1080×1920` (plus tablet jika perlu); hapus kata `"gratis"` di variasi Short Description & pertimbangkan melembutkan penyebutan merek pihak ketiga. |
| **G-13** | Kebijakan Families vs Target Audience (`Everyone` / Anak < 13) | **TINDAKAN MANUAL CONSOLE** | **High** | `play-store-aso-seo.md:6` menyebut target *"segala usia (Everyone / 3+)"* dengan grafis kartun ceria | Tentukan secara sadar di Play Console apakah target usia `13+` atau *Mixed Audience* (termasuk anak < 13 tahun). Jika termasuk anak < 13, pastikan kepatuhan penuh *Families Policy* & kamera. |
| **G-14** | Format AAB, Versioning & Batas Ukuran 200 MB | **LULUS** | — | `pubspec.yaml:19` (`1.0.0+1`); total aset hanya ~4,66 MB (`face_landmarker.task` 3,58 MB + gambar 699 KB + audio 399 KB) | Bangun rilis wajib via `flutter build appbundle --release`; tidak perlu Play Asset Delivery (jauh di bawah 200 MB). |
| **G-15** | Data Safety Form, Account Deletion & Advertising ID (`AD_ID`) | **TINDAKAN MANUAL CONSOLE** | **High** | Tidak ada login/akun, tidak ada iklan/analytics, tidak ada `INTERNET`/`AD_ID` di main manifest, pemrosesan wajah 100% on-device | Isi Data Safety: **No data collected/shared**; Account Deletion: **Tidak berlaku (tanpa akun)**; Ads & AD_ID: **No**. |
| **G-16** | Content Rating (IARC), App Access & Permissions Declaration | **TINDAKAN MANUAL CONSOLE** | **Medium** | Game offline tanpa login, tanpa kekerasan/judi/UGC | Lengkapi kuesioner IARC, deklarasi App Access (semua fitur dapat diakses tanpa login), & catatan reviewer cara uji mode AR + mode Tap. |
| **G-17** | Closed Testing Wajib Akun Personal (12 Tester / 14 Hari) | **TINDAKAN MANUAL CONSOLE** | **Blocker (jika akun personal baru)** | Berlaku untuk akun developer personal yang dibuat ≥ 13 November 2023 | Jalankan Closed Test dengan min. 12 tester (disarankan 15–20) *opted-in* aktif selama 14 hari berturut-turut sebelum mengajukan akses Production. |
| **G-18** | Kebersihan Manifest & Third-Party SDK Compliance | **LULUS (dengan catatan)** | **Low** | Semua plugin (`flame`, `audioplayers_android`, `shared_preferences_android`, `jni`, `mediapipe`, `camerax`) tidak menyuntikkan permission tersembunyi | Tetap verifikasi *merged manifest* release AAB final & tambahkan `<monochrome>` adaptive icon + `android:allowBackup` eksplisit (opsional). |

---

## 3. Audit Mendalam per Area Persyaratan Resmi Google Play (2025–2026)

### 3.1 Target API Level Google Play (Android 15 / API 35 & Android 16 / API 36)

- **Persyaratan Resmi (Sumber Primer):**
  - Sejak **31 Agustus 2025**, seluruh aplikasi baru dan pembaruan wajib menargetkan minimal **Android 15 (API level 35)**.
  - Sejak **31 Agustus 2026**, seluruh **aplikasi baru dan pembaruan aplikasi ponsel/tablet** wajib menargetkan minimal **Android 16 (API level 36)** atau lebih tinggi (ekstensi hanya diberikan hingga 1 November 2026). Aplikasi lama yang tidak diperbarui wajib minimal API 35 agar tetap dapat ditemukan oleh pengguna baru pada perangkat Android versi lebih baru.
  - Sumber: [Meet Google Play's target API level requirement](https://developer.android.com/google/play/requirements/target-sdk) dan [Play Console Help: Target API level requirements](https://support.google.com/googleplay/android-developer/answer/11926878).
- **Kondisi Aktual Proyek:**
  - `android/app/build.gradle.kts:9,24` menyetel `compileSdk = flutter.compileSdkVersion` dan `targetSdk = flutter.targetSdkVersion`.
  - Inspeksi langsung pada Flutter SDK lokal (`Flutter 3.50.1`, `packages/flutter_tools/gradle/src/main/kotlin/FlutterExtension.kt:23,34,42`) membuktikan nilai default:
    - `compileSdkVersion = 36`
    - `targetSdkVersion = 36`
    - `ndkVersion = "28.2.13676358"`
  - `minSdk = 28` (`android/app/build.gradle.kts:23`) sesuai prasyarat `com.google.mediapipe:tasks-vision:1.3.0` (`AndroidManifest.xml` di AAR menetapkan `android:minSdkVersion="28"`).
- **Status:** **LULUS.**

---

### 3.2 Kebijakan 16 KB Memory Page Sizes (Android 15+)

- **Persyaratan Resmi (Sumber Primer):**
  - Google Play mewajibkan aplikasi yang menargetkan Android 15 (API 35)+ dan memuat kode native (`.so`) mendukung perangkat dengan **ukuran halaman memori 16 KB** (tenggat awal 1 November 2025, ekstensi Play Console hingga 31 Mei 2026, pemblokiran keras mulai 1 Februari 2027).
  - Seluruh ELF shared library 64-bit (`arm64-v8a`, `x86_64`) wajib memiliki `PT_LOAD` segment alignment minimal `16384` (16 KB) atau kelipatannya (`65536`), dan disimpan **uncompressed** & **16 KB ZIP-aligned** dalam APK/AAB (AGP ≥ 8.5.1 dengan `useLegacyPackaging = false`).
  - Sumber: [Support 16 KB page sizes](https://developer.android.com/guide/practices/page-sizes).
- **Verifikasi Empiris Biner di Proyek Ini:**
  - Konfigurasi Gradle (`android/app/build.gradle.kts:42-46,67`):
    - `com.google.mediapipe:tasks-vision:1.3.0`
    - `packaging { jniLibs { useLegacyPackaging = false } }`
    - AGP `9.3.1` (`android/settings.gradle.kts:22`) & NDK `28.2.13676358`.
  - Inspeksi ELF header langsung terhadap seluruh library native 64-bit yang masuk ke build release:
    | Library Native (`.so`) | Asal Artefak | ABI 64-bit | `PT_LOAD p_align` | Status 16 KB |
    | :--- | :--- | :---: | :---: | :---: |
    | `libmediapipe_tasks_jni.so` | `com.google.mediapipe:tasks-core:1.3.0` | `arm64-v8a`, `x86_64` | `16384` (16 KB) | **LULUS** |
    | `libflutter.so` | Flutter Engine `3.50.1` (`flutter.jar`) | `arm64-v8a`, `x86_64` | `65536` (64 KB) | **LULUS** |
    | `libdartjni.so` | Plugin `jni-1.2.1` (NDK r28 CMake) | `arm64-v8a`, `x86_64` | `16384` (16 KB) | **LULUS** |
- **Status:** **LULUS.** *(Tetap wajib diverifikasi ulang pada file `.aab` release final menggunakan APK Analyzer Android Studio sebelum upload).*

---

### 3.3 Edge-to-Edge Enforcement (API 35/36), Display Cutouts & Large-Screen Resizability

- **Persyaratan Resmi (Sumber Primer):**
  - Pada **Android 15 (API 35)**, *edge-to-edge* aktif secara default dengan opt-out sementara (`windowOptOutEdgeToEdgeEnforcement`).
  - Pada **Android 16 (API 36)** (target proyek ini!), **opt-out edge-to-edge DIHAPUS/DIABAIKAN sepenuhnya**. Aplikasi wajib menggambar di belakang *status bar*, *navigation bar*, serta *display cutout*, dan mengelola *window insets* secara tepat agar kontrol interaktif tidak tertutup bilah sistem.
  - Selain itu, pada **Android 16 (API 36)** untuk layar besar (`sw >= 600dp` — tablet, foldable, desktop windowing), sistem **mengabaikan pembatasan orientasi (`screenOrientation`), rasio aspek tetap, dan `resizeableActivity="false"`** secara default.
  - Sumber: [Android 15 Behavior Changes](https://developer.android.com/about/versions/15/behavior-changes-15), [Android 16 Behavior Changes](https://developer.android.com/about/versions/16/behavior-changes-16), dan [Display content edge-to-edge](https://developer.android.com/develop/ui/views/layout/edge-to-edge).
- **Temuan Audit Aktual di Proyek:**
  1. **Overlay tanpa `SafeArea`:** Pada `lib/presentation/screens/game_screen.dart:106-200`, hanya lapisan HUD (baris 106) yang dibungkus `SafeArea`. Ketiga overlay utama — `StartMenuOverlay` (baris 154), `PauseMenuOverlay` (baris 174), dan `GameOverOverlay` (baris 193) — **tidak dibungkus `SafeArea`**, sehingga pada Android 15/16 *edge-to-edge* (khususnya mode landscape dengan *camera cutout* samping & *gesture nav bar*), konten menu dapat tertimpa bar sistem/cutout.
  2. **Risiko Overflow pada `GameOverOverlay`:** Berbeda dengan `StartMenuOverlay` dan `PauseMenuOverlay` yang memakai `SingleChildScrollView`, `lib/presentation/widgets/game_over_overlay.dart:27-50` menggunakan `Center -> ConstrainedBox -> Container -> Column` **tanpa `SingleChildScrollView`**. Pada mode landscape (yang diizinkan oleh `lib/main.dart:9-13`) atau saat pengguna mengaktifkan *Large Font / Display Size* (Aksesibilitas Android), layar Game Over berisiko mengalami `RenderFlex overflow` atau tombol `"Menu & Kalibrasi Kedipan"` terpotong keluar layar.
  3. **Ketidaksesuaian Rotasi Kamera AR di Landscape/Large Screen:** `lib/main.dart:9-13` mengizinkan `portraitUp`, `landscapeLeft`, dan `landscapeRight`. Namun `FaceBlinkVisionManager.kt:186-193` menghitung `displayW/displayH` hanya dari `camera.cameraInfo.sensorRotationDegrees` (yang statis 90°/270° terhadap bodi perangkat, bukan relatif terhadap `display.rotation` saat ini!), dan tidak merekonfigurasi target rotation saat perangkat diputar ke landscape atau jendela di-resize pada tablet/foldable. Akibatnya preview GPU Texture AR bisa tampak gepeng/terputar 90° di mode landscape atau multi-window tablet.
  4. **Theme / System UI:** `android/app/src/main/res/values/styles.xml` dan `values-night/styles.xml` masih menggunakan template default `Theme.Light.NoTitleBar` / `Theme.Black.NoTitleBar` dan `MainActivity.kt` belum memanggil `WindowCompat.setDecorFitsSystemWindows(window, false)` atau `SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge)` secara eksplisit untuk konsistensi Android 9–16 (`minSdk 28` hingga `API 36`).
- **Status:** **PERLU PERBAIKAN (HIGH).**

---

### 3.4 Play App Signing, Upload Keystore, R8/ProGuard, Mapping File & Native Debug Symbols

- **Persyaratan Resmi (Sumber Primer):**
  - **Play App Signing:** Wajib untuk semua aplikasi baru yang dirilis sejak Agustus 2021. Developer menandatangani `.aab` secara lokal menggunakan **Upload Key** (`.jks`/`.keystore` terpisah dari debug key), sementara Google mengelola *App Signing Key* akhir.
  - **R8 & Mapping File:** Build release disarankan mengaktifkan R8 (`isMinifyEnabled = true`, `isShrinkResources = true`) dan menjaga aturan *keep* yang benar untuk library refleksi/JNI; AAB otomatis menyertakan `mapping.txt` untuk deobfuscation di Android Vitals.
  - **Native Debug Symbols:** Aplikasi dengan `.so` native harus menyertakan simbol debug (`ndk { debugSymbolLevel = "SYMBOL_TABLE" }` atau `"FULL"`) di dalam AAB agar Google Play Console tidak memunculkan peringatan *missing native debug symbols* dan stack trace crash native dapat dibaca di Android Vitals.
  - **Dart Obfuscation:** Flutter merekomendasikan `--obfuscate --split-debug-info=<dir>` untuk melindungi simbol Dart dan menyimpan arsip simbol untuk deobfuscation stack trace.
  - Sumber: [Sign your app / Play App Signing](https://developer.android.com/studio/publish/app-signing), [Play Console Help: Use Play App Signing](https://support.google.com/googleplay/android-developer/answer/9842756), [Shrink, obfuscate, and optimize your app](https://developer.android.com/build/shrink-code), [Flutter: Build and release an Android app](https://docs.flutter.dev/deployment/android), [Flutter: Obfuscate Dart code](https://docs.flutter.dev/deployment/obfuscate).
- **Temuan Audit Aktual di Proyek:**
  1. **BLOCKER — Debug Signing pada Release Build (`android/app/build.gradle.kts:33-39`):**
     ```kotlin
     buildTypes {
         release {
             // TODO: Add your own signing config for the release build.
             signingConfig = signingConfigs.getByName("debug")
         }
     }
     ```
     Belum ada `signingConfigs.create("release")` yang membaca `android/key.properties`. *(Catatan positif: `.gitignore:51-64` dan `android/.gitignore:12-14` sudah melindungi `key.properties`, `*.jks`, dan `*.keystore` agar tidak ter-commit ke Git).*
  2. **BLOCKER — Ketiadaan `android/app/proguard-rules.pro` untuk MediaPipe `1.3.0`:**
     - Inspeksi `FlutterPlugin.kt:210-221` membuktikan Flutter `3.50.1` otomatis mengaktifkan `isMinifyEnabled = true`, `isShrinkResources = true`, dan `proguard-android-optimize.txt` untuk build `release`, serta memuat `android/app/proguard-rules.pro` **jika file tersebut ada**.
     - Inspeksi langsung arsip AAR `tasks-vision-1.3.0.aar` dan `tasks-core-1.3.0.aar` di cache Gradle membuktikan **keduanya TIDAK menyertakan `proguard.txt`**.
     - Saat ini **tidak ada file `android/app/proguard-rules.pro`** di repo. Tanpa aturan `-keep` untuk `com.google.mediapipe.tasks.**`, `com.google.mediapipe.framework.**`, method `native`, dan `com.google.protobuf.GeneratedMessageLite`, R8 akan meng-obfuscate/menghapus kelas/field yang dipanggil dari C++ JNI (`libmediapipe_tasks_jni.so`), yang berisiko fatal menyebabkan **crash di build release** meski di mode debug berjalan mulus.
  3. **HIGH — Ketiadaan `ndk { debugSymbolLevel = ... }`:**
     - `android/app/build.gradle.kts` belum menambahkan `ndk { debugSymbolLevel = "SYMBOL_TABLE" }` (atau `"FULL"`) pada `buildTypes.release`. Akibatnya Play Console akan menampilkan peringatan *This App Bundle contains native code, and you've not uploaded debug symbols*.
- **Status:** **BLOCKER (Signing & ProGuard) + HIGH (Native Debug Symbols).**

---

### 3.5 Format Rilis AAB, Versi & Ukuran Aset / Play Asset Delivery

- **Persyaratan Resmi (Sumber Primer):**
  - Semua aplikasi baru wajib diunggah dalam format **Android App Bundle (`.aab`)** (`flutter build appbundle --release`).
  - `versionCode` harus berupa bilangan bulat positif yang **selalu meningkat** di setiap unggahan ke Play Console (`pubspec.yaml` format `major.minor.patch+versionCode`).
  - Batas ukuran unduhan terkompresi modul dasar (*base module*) AAB adalah **200 MB**; jika melebihi 200 MB diperlukan *Play Asset Delivery* (PAD) atau *Play Feature Delivery*.
  - Sumber: [About Android App Bundles](https://developer.android.com/guide/app-bundle), [Play Asset Delivery](https://developer.android.com/guide/playcore/asset-delivery), [Flutter: Build and release an Android app](https://docs.flutter.dev/deployment/android).
- **Kondisi Aktual Proyek:**
  - `pubspec.yaml:19`: `version: 1.0.0+1` (`versionName = "1.0.0"`, `versionCode = 1`). Valid untuk rilis awal.
  - Inventaris ukuran aset yang dibundel ke aplikasi (terverifikasi dari `pubspec.yaml:61-63` & `android/app/src/main/assets/`):
    - `android/app/src/main/assets/face_landmarker.task`: **3.758.596 B (3,58 MB)**
    - `assets/images/` (12 PNG teroptimasi): **715.589 B (699 KB)**
    - `assets/audio/` (1 BGM + 6 SFX WAV): **408.892 B (399 KB)**
    - *(Catatan: `assets/branding/` sebesar 2,19 MB TIDAK didaftarkan di `pubspec.yaml`, sehingga tidak membebani ukuran AAB — sudah bersih!)*
  - Total aset hanya **~4,66 MB** (total estimasi unduhan AAB per ABI termasuk Flutter + MediaPipe sekitar ~25–35 MB), **sangat jauh di bawah batas 200 MB**. Play Asset Delivery tidak diperlukan.
- **Status:** **LULUS.**

---

### 3.6 Kebijakan Privasi, Google Play User Data Policy, Data Safety & Kamera / Face Data

- **Persyaratan Resmi (Sumber Primer):**
  1. **Privacy Policy Wajib untuk SEMUA Aplikasi:** Seluruh aplikasi di Google Play (termasuk yang tidak mengumpulkan data pengguna) **wajib** menyertakan tautan **Privacy Policy URL** HTTPS aktif, publik (tanpa login), dan tidak dapat diedit pada bagian *App content > Privacy policy* di Play Console. Kebijakan harus menjelaskan secara transparan penggunaan izin kamera dan pemrosesan data wajah lokal. Untuk aplikasi dengan akses kamera/wajah (dan wajib jika menyasar anak/keluarga), tautan kebijakan privasi juga sangat disarankan tersedia langsung **di dalam aplikasi**.
     - Sumber: [Prepare your app for review](https://support.google.com/googleplay/android-developer/answer/9859455), [User Data Policy](https://support.google.com/googleplay/android-developer/answer/10144311).
  2. **Data Safety Form — On-Device vs Ephemeral Processing (Face Data):**
     - Berdasarkan dokumentasi resmi Google Play Data Safety, **"Collection"** didefinisikan sebagai *mengirim data keluar dari perangkat pengguna* (ke server pengembang atau pihak ketiga).
     - Data kamera/wajah yang diproses **100% secara lokal di perangkat (*on-device*)** dan **tidak pernah meninggalkan perangkat** (tidak diunggah ke server, tidak disimpan sebagai foto/video/biometric template) **TIDAK diklasifikasikan sebagai "collected" maupun "shared"** pada formulir Data Safety.
     - *(Sebagai perbandingan, "ephemeral processing" merujuk pada data yang dikirim ke server namun hanya diproses di RAM lalu langsung dibuang — kategori ini tetap wajib diisi di formulir Play Console, meskipun tidak tampil di listing. Wink Wheelie bahkan tidak mengirim data ke server sama sekali — tidak punya izin `INTERNET` di main manifest!).*
     - Meski demikian, formulir Data Safety **tetap wajib disubmit** dengan deklarasi *"No, this app does not collect or share user data"*, dan **Privacy Policy URL wajib secara eksplisit menjelaskan penanganan face data** (mis. *"Kamera depan hanya digunakan real-time di memori perangkat oleh MediaPipe Face Landmarker untuk menghitung skor kedipan mata (`eyeBlinkLeft`/`eyeBlinkRight`); tidak ada gambar, video, maupun template wajah yang direkam, disimpan, atau dikirim ke pihak mana pun"*).
     - Sumber: [Provide information for Google Play's Data safety section](https://support.google.com/googleplay/android-developer/answer/10787469).
  3. **Prominent Disclosure & Runtime Permission (`CAMERA`):**
     - Di bawah kebijakan *User Data*, akses data sensitif kamera/wajah memerlukan transparansi jelas di dalam aplikasi sebelum akses dimulai. Walaupun pemrosesan murni on-device tanpa transmisi biasanya tidak selalu memicu penolakan *Prominent Disclosure* seperti aplikasi yang mengunggah wajah ke server, **saat ini Wink Wheelie langsung memicu dialog sistem `CAMERA` pada detik pertama aplikasi dibuka (`GameViewModel.initialize()` baris 77–79)** bahkan sebelum pengguna membaca penjelasan privasi di `StartMenuOverlay`!
     - Menampilkan dialog penjelasan singkat (*in-app rationale / prominent disclosure*) dengan tombol eksplisit **"Aktifkan Kamera AR"** vs **"Main Mode Ketuk (Tanpa Kamera)"** sebelum meminta izin `CAMERA` pertama kali sangat kuat untuk: (a) mencegah penolakan reviewer Play Store atas akses kamera tak terduga saat cold start, (b) memberi opsi *opt-in* yang ramah privasi, sekaligus (c) menghindari race condition lifecycle saat startup!
     - Sumber: [User Data Policy (Prominent Disclosure & Consent)](https://support.google.com/googleplay/android-developer/answer/10144311).
- **Kondisi Aktual Proyek:**
  - **Pemrosesan On-Device (LULUS):** Terverifikasi di `FaceBlinkVisionManager.kt:253-376` bahwa `Bitmap` hanya dipakai ulang di memori, `MediaPipe` berjalan lokal dari aset `face_landmarker.task`, dan hanya dua angka `Double` (`eyeBlinkLeft`, `eyeBlinkRight`) yang dikirim lewat `EventChannel` ke Dart — tidak ada penyimpanan disk, log frame, maupun transmisi jaringan.
  - **Privacy Policy URL (BLOCKER):** Belum ada dokumen `PRIVACY_POLICY.md` / URL HTTPS aktif, dan `StartMenuOverlay.dart:243` baru berupa 1 baris teks statis tanpa tautan/dialog kebijakan privasi lengkap.
  - **Prominent Disclosure & Cold-Start Permission (BLOCKER / HIGH):** Izin `CAMERA` diminta otomatis saat `initState -> initialize()` tanpa *pre-permission disclosure* dan memicu bug race condition (lihat Bagian 4.1).
- **Status:** **BLOCKER (Privacy Policy URL & Alur Izin Kamera Awal).**

---

### 3.7 Penghapusan Akun/Data, Advertising ID (`AD_ID`), Permissions & Third-Party SDK

- **Persyaratan Resmi (Sumber Primer):**
  - **Account Deletion Policy:** Hanya berlaku untuk aplikasi yang memungkinkan pembuatan akun pengguna di dalam aplikasi. Karena Wink Wheelie tidak memiliki sistem login/akun dan tidak menyimpan data di server, persyaratan *in-app & web account deletion* **tidak berlaku** (cukup nyatakan tidak ada fitur pembuatan akun di Play Console).
    - Sumber: [Understanding Google Play's app account deletion requirements](https://support.google.com/googleplay/android-developer/answer/13327111).
  - **Advertising ID (`AD_ID`):** Aplikasi yang tidak menggunakan iklan maupun Google Play Services Advertising ID tidak boleh mendeklarasikan `com.google.android.gms.permission.AD_ID` dan harus menjawab **"No"** pada deklarasi Advertising ID & Ads di Play Console (*App content > Advertising ID* & *Ads*).
    - Sumber: [Advertising ID Policy](https://support.google.com/googleplay/android-developer/answer/6048248).
  - **Third-Party SDK & Manifest Merging:** Developer bertanggung jawab penuh atas izin dan perilaku data seluruh SDK pihak ketiga.
- **Hasil Audit Dependensi & Manifest Proyek:**
  - `android/app/src/main/AndroidManifest.xml:3`: Hanya mendeklarasikan `android.permission.CAMERA`. Tidak ada `INTERNET`, `RECORD_AUDIO`, `ACCESS_FINE_LOCATION`, maupun `AD_ID`. (`INTERNET` hanya ada di `src/debug/AndroidManifest.xml` dan `src/profile/AndroidManifest.xml` untuk Flutter tooling, tidak masuk ke release build).
  - Hasil inspeksi `AndroidManifest.xml` seluruh dependensi aktual (`pubspec.lock`, AAR, & *merged release manifest*):
    - `com.google.mediapipe:tasks-vision:1.3.0` & `tasks-core:1.3.0`: menarik dependensi transitif `com.google.android.datatransport:transport-backend-cct:3.1.0` & `transport-runtime:3.1.0` yang sebelumnya menyuntikkan `INTERNET`, `ACCESS_NETWORK_STATE`, dan service Firelog ke merged manifest. **Sudah diperbaiki** dengan `android/app/src/release/AndroidManifest.xml` (`tools:node="remove"`) sehingga rilis produksi 100% bebas izin jaringan dan layanan telemetri!
    - `audioplayers_android: 5.3.0`: `<manifest package="xyz.luan.audioplayers"/>` — **0 permission** ditambahkan.
    - `shared_preferences_android: 2.5.5`: **0 permission** ditambahkan (hanya menyimpan `high_score`, `sensitivity`, `audio_muted`, `camera_disclosure_accepted` di perangkat lokal).
    - `jni: 1.2.1` & `jni_flutter: 1.1.0` (ditarik transitif): **0 permission** ditambahkan.
    - `flame: 1.38.2` & `material_ui: 1.12.0`: Pure Dart / UI toolkit — **0 permission** & **0 telemetri**.
  - **Celah Manifest Hardware Filtering (`MEDIUM`):** Di `AndroidManifest.xml:3-6`, karena `android.permission.CAMERA` dideklarasikan, Google Play secara implisit mewajibkan `android.hardware.camera` dan `android.hardware.camera.autofocus` kecuali keduanya secara eksplisit diberi `android:required="false"`. Saat ini baru `android.hardware.camera.front` yang diberi `android:required="false"`.
    - Sumber: [Android Manifest `<uses-feature>` — Permissions that imply feature requirements](https://developer.android.com/guide/topics/manifest/uses-feature-element#permissions-features).
- **Status:** **LULUS (SDK & Privasi) + PERLU PERBAIKAN MEDIUM (`<uses-feature>` Manifest) + TINDAKAN MANUAL CONSOLE (Deklarasi Ads/AD_ID/Account Deletion).**

---

### 3.8 Families Policy, Target Audience, Content Rating (IARC), Metadata ASO & Store Listing Assets

- **Persyaratan Resmi (Sumber Primer):**
  - **Target Audience & Families Policy:** Jika developer memilih target usia mencakup anak di bawah 13 tahun (*Children* atau *Mixed Audience*), atau jika reviewer Google Play menilai tampilan visual kartun/permainan memiliki daya tarik kuat terhadap anak-anak (*appeals to children*), maka **Google Play Families Policy** berlaku ketat. Khusus aplikasi dengan kamera yang menargetkan anak/keluarga, kamera dikategorikan *sensitive sensor data* sehingga wajib dibatasi ketat hanya untuk fungsi inti, bebas SDK non-certified, dan Privacy Policy harus memenuhi aturan privasi anak (COPPA/GDPR-K).
    - Sumber: [Families Policy Requirements](https://support.google.com/googleplay/android-developer/answer/9893335), [Target audience and content](https://support.google.com/googleplay/android-developer/answer/9867159).
  - **Content Rating (IARC):** Wajib mengisi kuesioner IARC di Play Console untuk mendapatkan rating usia resmi (ESRB, PEGI, USK, dll.).
    - Sumber: [Content ratings for apps and games](https://support.google.com/googleplay/android-developer/answer/9859655).
  - **Store Listing Graphic Assets:**
    - App Icon: tepat `512×512 px`, 32-bit PNG, maks `1024 KB`, tanpa sudut membulat/bayangan manual.
    - Feature Graphic: tepat `1024×500 px`, JPEG atau **24-bit PNG (tanpa alpha)**, maks `15 MB`.
    - Screenshots: **minimal 2 screenshot** (disarankan 4–8, sisi terpendek ≥ `320 px` / ≥ `1080 px` untuk promosi editorial), rasio `16:9` atau `9:16`, JPEG atau 24-bit PNG tanpa alpha.
    - Sumber: [Add preview assets to showcase your app](https://support.google.com/googleplay/android-developer/answer/9866151), [Google Play icon design specifications](https://developer.android.com/distribute/google-play/resources/icon-design-specifications).
  - **Metadata Policy:** App Title maks 30 karakter (dilarang emoji, *ALL CAPS*, kata harga/promo seperti *"Free/Gratis"*, klaim peringkat `#1/Best`); Short Description maks 80 karakter; Full Description maks 4.000 karakter (hindari keyword stuffing, testimoni palsu, dan penyebutan merek pihak ketiga secara berlebihan).
    - Sumber: [Metadata Policy](https://support.google.com/googleplay/android-developer/answer/9898842).
- **Hasil Audit Aktual di Proyek:**
  1. **Aset Grafis (`store_assets/`):**
     - `store_assets/play_store_icon_512.png`: `512×512 px`, `Format32bppArgb` (32-bit PNG), `454.630 B` (444 KB < 1024 KB) → **LULUS**.
     - `store_assets/play_store_feature_graphic_1024x500.png`: `1024×500 px`, `Format24bppRgb` (24-bit PNG tanpa alpha), `654.303 B` (639 KB) → **LULUS**.
     - **Screenshots:** **BELUM ADA** file screenshot di `store_assets/`! Wajib siapkan minimal 2 (disarankan 6) screenshot ponsel `1080×1920` (24-bit PNG/JPEG tanpa alpha) sebelum publikasi.
  2. **Audit Teks ASO (`docs/store/play-store-aso-seo.md`):**
     - Rekomendasi App Title (`Wink Wheelie: Game AR Kedip` 27–29 kar, `Wink Wheelie: AR Blink Runner` 29 kar): bersih dari emoji & promosi → **LULUS**.
     - **Temuan Metadata (MEDIUM):**
       - Baris 28 (Alternatif Short Description ID): `"Main sepeda pakai kedipan mata! Game AR unik, cepat, gratis & aman di kamera."` → Hindari kata **`gratis`** dalam metadata promosi karena rawan terkena bendera *price/promotional info* pada audit metadata Play Store (gunakan variasi utama baris 26 yang sudah aman).
       - Baris 37 & 84 (Full Description ID/EN): menyebut 3 merek pihak ketiga sekaligus (**"TikTok, Instagram Reels, dan YouTube Shorts"**). Sebaiknya ganti dengan frasa generik seperti *"video pendek & media sosial"* agar tidak memicu *false positive* penolakan *Impersonation / Intellectual Property / Brand Spam* saat review otomatis.
  3. **Pertimbangan Families Policy (HIGH — Konsol):**
     - `docs/store/play-store-aso-seo.md:6` menulis target *"segala usia (Everyone / 3+)"*. Mengingat estetika game ini penuh warna & bertema pesepeda kartun, jika Anda memilih target usia **`13+`** saja di Play Console, reviewer Google bisa tetap menilai aplikasi menarik bagi anak-anak dan meminta revisi (*Design for Families* / *Not designed for children* banner) — atau sebaliknya jika Anda memilih **`Semua usia / termasuk < 13 tahun`**, Anda otomatis tunduk pada **Families Policy**.
     - Kabar baiknya: karena Wink Wheelie **tidak memiliki iklan, tidak mengumpulkan data apa pun, tidak memiliki chat/UGC, tidak ada IAP, dan kamera 100% on-device**, Wink Wheelie sebenarnya **sangat ramah terhadap kepatuhan Families Policy** selama Privacy Policy Anda mencantumkan klausul privasi anak (COPPA/GDPR-K) dan tidak ada tautan eksternal tak terlindungi untuk anak (atau gunakan *parental gate* untuk tautan web eksternal jika memilih target anak).
- **Status:** **PERLU PERBAIKAN MEDIUM (Screenshots & Revisi Teks ASO) + TINDAKAN MANUAL CONSOLE (IARC & Target Audience/Families).**

---

### 3.9 Persyaratan Closed Testing Akun Personal (12 Tester / 14 Hari)

- **Persyaratan Resmi (Sumber Primer):**
  - Seluruh **akun developer personal** yang dibuat pada atau setelah **13 November 2023** wajib menjalankan **Closed Test** dengan minimal **12 tester** yang *opted-in* secara aktif dan berkelanjutan selama **minimal 14 hari berturut-turut** sebelum tombol **Apply for Production Access** terbuka. (Akun Organisasi / Perusahaan dan akun personal lama sebelum 13 Nov 2023 dikecualikan).
  - Tester tidak cukup hanya dimasukkan ke daftar email; mereka wajib mengeklik tautan *opt-in*, menginstal aplikasi dari Google Play, dan benar-benar membuka/menguji aplikasi selama periode 14 hari agar pengajuan akses Production disetujui.
  - Sumber: [App testing requirements for new personal developer accounts](https://support.google.com/googleplay/android-developer/answer/14151465).
- **Rekomendasi Praktis:** Jika akun Play Console yang digunakan adalah akun personal baru, rekrut **15–20 tester** (untuk cadangan bila ada yang *opt-out* di tengah jalan) dan kumpulkan catatan umpan balik singkat untuk menjawab formulir evaluasi *Production Access*.
- **Status:** **TINDAKAN MANUAL CONSOLE (Blocker Jadwal Rilis jika akun personal baru).**

---

## 4. Audit Celah Teknis & Stabilitas Produksi (Kode Sumber Aktual)

Selain persyaratan administratif Play Console, peninjau otomatis (Google Play Pre-Launch Report di Firebase Test Lab) dan peninjau manusia akan menguji aplikasi pada berbagai perangkat nyata (ponsel, tablet, Android 14/15/16). Berikut celah teknis konkret yang ditemukan di kode saat ini:

### 4.1 [BLOCKER-CODE-01] Race Condition Permission Dialog vs App Lifecycle (`GameScreen` ↔ `GameViewModel` ↔ `MainActivity` ↔ `FaceBlinkVisionManager`)
- **Lokasi Bukti:**
  - `lib/presentation/viewmodels/game_viewmodel.dart:68-109, 226-239`
  - `lib/presentation/screens/game_screen.dart:55-63`
  - `android/app/src/main/kotlin/com/zantech/winkwheelie/MainActivity.kt:62-119`
  - `android/app/src/main/kotlin/com/zantech/winkwheelie/FaceBlinkVisionManager.kt:95-98`
- **Akar Masalah:**
  1. Saat aplikasi dibuka pertama kali (`GameScreen.initState`), `GameViewModel.initialize()` langsung memanggil `startVisionTracking()` → `MainActivity.handleStartTracking()` → `ActivityCompat.requestPermissions(CAMERA)`.
  2. Ketika dialog izin sistem Android muncul di atas `MainActivity`, Flutter memicu `didChangeAppLifecycleState(AppLifecycleState.inactive)` → `GameScreen` memanggil `handleAppPaused()` → `stopVisionTracking()`.
  3. Begitu pengguna menekan **"Izinkan"**, Android memicu `AppLifecycleState.resumed` (`handleAppResumed()` → `startVisionTracking()`) **sekaligus** memanggil `MainActivity.onRequestPermissionsResult()` → `startVisionSession(pending)`.
  4. Dua panggilan `FaceBlinkVisionManager.startTracking()` masuk bersamaan. Yang pertama menyetel `isStarting = true`, yang kedua langsung ditolak oleh `if (!isStarting.compareAndSet(false, true))` dengan error `ALREADY_STARTING` → `GameViewModel:103-105` melihat `session.state != VisionTrackingState.running` dan **langsung mengubah `_blinkControlEnabled = false`**, mematikan kamera AR padahal pengguna baru saja mengizinkannya!
  5. Selain itu, di `MainActivity.kt:73`, jika `handleStartTracking()` dipanggil kedua kalinya saat `pendingStartResult` masih terisi, `pendingStartResult` lama ditimpa tanpa dibalas, meninggalkan `Future` Dart tergantung selamanya.
- **Rekomendasi Perbaikan:**
  - Tambahkan flag `_isRequestingCameraPermission` / hindari memanggil `stopVisionTracking()` pada `AppLifecycleState.inactive` (cukup pada `AppLifecycleState.paused` atau `hidden`, bukan `inactive` yang terpicu oleh dialog izin sistem!).
  - Di `MainActivity.kt`, balas `pendingStartResult` sebelumnya (atau antrekan) sebelum menimpa, dan jangan memicu `startVisionTracking()` otomatis saat cold start tanpa *in-app prominent disclosure* terlebih dahulu (atau tunda hingga pengguna menekan tombol persetujuan pada dialog onboarding singkat sekali pakai yang statusnya disimpan di `SharedPreferences`).

### 4.2 [HIGH-CODE-02] Native Thread Race Condition (`SIGSEGV`) & Orphan Camera Bind di `FaceBlinkVisionManager.kt`
- **Lokasi Bukti:**
  - `android/app/src/main/kotlin/com/zantech/winkwheelie/FaceBlinkVisionManager.kt:110-203` (async `cameraProviderFuture.addListener`)
  - `android/app/src/main/kotlin/com/zantech/winkwheelie/FaceBlinkVisionManager.kt:218-236` (`stopTracking()` di Main Thread)
  - `android/app/src/main/kotlin/com/zantech/winkwheelie/FaceBlinkVisionManager.kt:278-320` (`analyzeFrame()` di `analysisExecutor` background thread)
- **Akar Masalah:**
  1. **Native Crash Risk (`FaceLandmarker.close()` vs `detectAsync()`):** `stopTracking()` berjalan di Main Thread dan langsung memanggil `faceLandmarker?.close(); faceLandmarker = null`, sementara `analyzeFrame()` berjalan di `analysisExecutor` dan bisa sedang mengeksekusi `landmarker.detectAsync(mpImage, frameTimeMs)` secara bersamaan. Menutup instance JNI MediaPipe saat `detectAsync` sedang berjalan berisiko menyebabkan crash native (`SIGSEGV` / `IllegalStateException`) di perangkat nyata dan Pre-Launch Report Play Store.
  2. **Orphan Async Camera Bind:** Jika `stopTracking()` dipanggil saat `ProcessCameraProvider.getInstance(context)` masih menunggu callback `addListener` (mis. pengguna cepat meminimalkan aplikasi atau mematikan toggle AR), `stopTracking()` menyetel `isStarting.set(false)`, tetapi blok `addListener` di baris 112 **tidak mengecek `if (!isStarting.get()) return@addListener`**. Akibatnya `provider.bindToLifecycle(...)` tetap dieksekusi dan menyalakan kamera di latar belakang!
- **Rekomendasi Perbaikan:**
  - Gunakan objek `synchronized(landmarkerLock)` (atau pindahkan `faceLandmarker?.close()` ke `analysisExecutor.execute { ... }`) serta tandai `isRunning.set(false)` lebih dulu sebelum menjadwalkan penutupan `faceLandmarker`, sehingga `detectAsync()` dan `close()` tidak pernah berjalan bersamaan.
  - Tambahkan pengecekan di awal `cameraProviderFuture.addListener`:
    ```kotlin
    if (!isStarting.get()) {
        return@addListener
    }
    ```
  - Pastikan `reusableRawBitmap` & `reusableOrientedBitmap` tidak di-`recycle()` sebelum `stopTracking()` selesai menjamin tidak ada frame in-flight.

### 4.3 [HIGH-CODE-03] Ketiadaan `proguard-rules.pro` untuk MediaPipe `tasks-vision:1.3.0` di Release Build
- **Lokasi Bukti:**
  - Tidak ada file `android/app/proguard-rules.pro`
  - `FlutterPlugin.kt:210-221` (mengaktifkan R8 release secara default di Flutter `3.50.1`)
  - AAR `tasks-vision-1.3.0.aar` & `tasks-core-1.3.0.aar` (terverifikasi tidak mengandung `proguard.txt`)
- **Rekomendasi Perbaikan:**
  Buat file `android/app/proguard-rules.pro` dengan aturan minimal yang aman untuk MediaPipe, Protobuf, CameraX, dan Kotlin/Flutter:
  ```proguard
  # MediaPipe Tasks Vision & Core (JNI + Protobuf + Reflection)
  -keep class com.google.mediapipe.tasks.** { *; }
  -keep class com.google.mediapipe.framework.** { *; }
  -keep class com.google.mediapipe.components.** { *; }
  -keep class com.google.mediapipe.proto.** { *; }

  # Pertahankan seluruh native method bindings (JNI)
  -keepclasseswithmembernames class * {
      native <methods>;
  }

  # Pertahankan Protobuf Lite messages yang dipakai MediaPipe graph
  -keepclassmembers class * extends com.google.protobuf.GeneratedMessageLite {
      *;
  }

  # Flutter wrapper & MainActivity channels
  -keep class com.zantech.winkwheelie.** { *; }
  ```
  Setelah ditambahkan, **WAJIB** bangun `flutter build apk --release` (atau `appbundle --release`) dan uji langsung fitur kamera AR + kedipan mata pada perangkat fisik!

### 4.4 [HIGH-CODE-04] Edge-to-Edge Inset & Risiko Overflow pada Overlay Menu
- **Lokasi Bukti:**
  - `lib/presentation/screens/game_screen.dart:153-199` (`StartMenuOverlay`, `PauseMenuOverlay`, `GameOverOverlay` tidak dibungkus `SafeArea`)
  - `lib/presentation/widgets/game_over_overlay.dart:25-136` (tidak ada `SingleChildScrollView`)
- **Rekomendasi Perbaikan:**
  - Bungkus `StartMenuOverlay`, `PauseMenuOverlay`, dan `GameOverOverlay` di dalam `SafeArea` (terutama melindungi bagian atas/bawah/cutout samping saat landscape).
  - Bungkus isi kartu `GameOverOverlay` dengan `SingleChildScrollView` agar aman di layar landscape pendek (`height ~ 360dp`) dan font scale aksesibilitas (`1.5x`).
  - Panggil `SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge)` (dengan `SystemUiOverlayStyle` status/navigation bar transparan) di `lib/main.dart` agar perilaku *edge-to-edge* konsisten dari Android 9 hingga Android 16.

### 4.5 [HIGH-CODE-05] Penanganan Rotasi Kamera AR pada Mode Landscape & Large Screens (API 36)
- **Lokasi Bukti:**
  - `lib/main.dart:9-13` (mengizinkan landscape)
  - `android/app/src/main/kotlin/com/zantech/winkwheelie/FaceBlinkVisionManager.kt:139-193, 296-307`
- **Rekomendasi Perbaikan:**
  - Baca rotasi layar aktual (`display?.rotation ?: Surface.ROTATION_0`) dan teruskan ke `Preview.Builder().setTargetRotation(rotation)` serta `ImageAnalysis.Builder().setTargetRotation(rotation)` (atau perbarui via `preview.targetRotation` / `imageAnalysis.targetRotation` saat `onConfigurationChanged` di `MainActivity`).
  - Hitung `displayW`/`displayH` berdasarkan orientasi layar relatif terhadap sensor, bukan asumsi portrait statis.
  - Uji tampilan AR pada mode landscape ponsel & emulator tablet (600dp+) karena Pre-Launch Report Google Play juga menjalankan uji di tablet/foldable.

### 4.6 [MEDIUM-CODE-06] Manifest Hardware Filtering & Permanently Denied Camera Permission
- **Lokasi Bukti:**
  - `android/app/src/main/AndroidManifest.xml:3-6`
  - `android/app/src/main/kotlin/com/zantech/winkwheelie/MainActivity.kt:62-119`
  - `lib/presentation/widgets/camera_ar_preview.dart:192-210`
- **Rekomendasi Perbaikan:**
  - Tambahkan pada `android/app/src/main/AndroidManifest.xml`:
    ```xml
    <uses-feature
        android:name="android.hardware.camera"
        android:required="false" />
    <uses-feature
        android:name="android.hardware.camera.autofocus"
        android:required="false" />
    <uses-feature
        android:name="android.hardware.camera.front"
        android:required="false" />
    ```
  - Di `MainActivity.kt`, tambahkan pengecekan `ActivityCompat.shouldShowRequestPermissionRationale(this, Manifest.permission.CAMERA)` dan sediakan method `openAppSettings` (`Settings.ACTION_APPLICATION_DETAILS_SETTINGS`) pada `CONTROL_CHANNEL` agar jika pengguna menolak izin kamera secara permanen, tombol di UI bisa membuka halaman Pengaturan Aplikasi Android secara langsung.

### 4.7 Catatan Positif (Aspek Teknis yang Sudah Solid)
- **Zero-Copy GPU Preview + Reusable Bitmap Buffer:** `FaceBlinkVisionManager.kt` memakai `TextureRegistry.SurfaceTextureEntry` (`720×1280`) dan `reusableRawBitmap`/`reusableOrientedBitmap` (`320×240`) untuk mencegah GC spike.
- **Audio Focus Hygiene:** `AssetAudioRepository` (`lib/data/repositories/asset_audio_repository.dart:61-92`) memisahkan `AndroidAudioFocus.gain` (BGM) dan `AndroidAudioFocus.none` (SFX), serta menghentikan BGM saat `handleAppPaused()`.
- **Clean Architecture & Automated Tests:** Pemisahan Domain / Data / Presentation + suite 21 test (`flutter test`) memudahkan regresi saat perbaikan dilakukan.
- **Manifest Exported & Security:** `MainActivity` sudah `android:exported="true"`, tidak ada `usesCleartextTraffic`, tidak ada `INTERNET` di main manifest, dan `.gitignore` sudah mengamankan file keystore & `key.properties`.

---

## 5. Rencana Eksekusi Perbaikan Terurut (Siap Dikerjakan)

### Tahap 1 — Perbaikan Kode & Build Konfigurasi (Wajib Sebelum Build AAB)
1. **Buat Upload Keystore & Konfigurasi Release Signing (`BLOCKER-01`):**
   - Jalankan di luar folder repo (atau simpan aman yang di-ignore `.gitignore`):
     ```powershell
     keytool -genkey -v -keystore C:\Users\zhans\keys\winkwheelie-upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
     ```
   - Buat `android/key.properties` (jangan pernah di-commit!):
     ```properties
     storePassword=<PASSWORD_KEYSTORE>
     keyPassword=<PASSWORD_KEY>
     keyAlias=upload
     storeFile=C:/Users/zhans/keys/winkwheelie-upload-keystore.jks
     ```
   - Perbarui `android/app/build.gradle.kts` untuk memuat `key.properties` ke `signingConfigs.create("release")` (fail-fast jika `key.properties` tidak ada pada task release, atau fallback hanya untuk debug) dan tambahkan `ndk { debugSymbolLevel = "SYMBOL_TABLE" }` pada `buildTypes.release`.
2. **Tambahkan `android/app/proguard-rules.pro` (`BLOCKER-02`):**
   - Tambahkan aturan keep MediaPipe, JNI, dan Protobuf Lite seperti pada Bagian 4.3.
3. **Perbaiki Alur Permission Kamera, Lifecycle Race & Thread Safety (`BLOCKER-03` & `HIGH-CODE-02`):**
   - Tambahkan dialog *in-app prominent disclosure / consent* sebelum pemanggilan pertama izin `CAMERA` + tombol *"Main Tanpa Kamera"*.
   - Ubah `GameScreen.didChangeAppLifecycleState` agar tidak memanggil `stopVisionTracking()` saat `AppLifecycleState.inactive` (gunakan `paused`/`hidden`) sehingga tidak bentrok dengan dialog izin sistem.
   - Serialisasi `faceLandmarker.close()` terhadap `analyzeFrame()` di `FaceBlinkVisionManager.kt` dan tambahkan guard `if (!isStarting.get()) return@addListener`.
   - Tambahkan method `openAppSettings` untuk kasus *permanently denied*.
4. **Perbaiki Edge-to-Edge, Overflow & Rotasi Landscape (`HIGH-CODE-04` & `HIGH-CODE-05`):**
   - Tambahkan `SafeArea` pada `StartMenuOverlay`, `PauseMenuOverlay`, `GameOverOverlay` dan `SingleChildScrollView` pada `GameOverOverlay`.
   - Perbaiki rotasi `Preview`/`ImageAnalysis` pada `FaceBlinkVisionManager.kt` agar responsif di mode landscape & tablet.
5. **Lengkapi `<uses-feature>` di `AndroidManifest.xml` (`MEDIUM-CODE-06`):**
   - Tambahkan `android.hardware.camera` & `android.hardware.camera.autofocus` dengan `android:required="false"`.
6. **Publikasikan Privacy Policy HTTPS & Tambah Tautan In-App (`BLOCKER-04`):**
   - Buat dokumen Privacy Policy bilingual (ID & EN) yang secara eksplisit menjelaskan pemrosesan wajah on-device oleh MediaPipe, tidak adanya pengumpulan/penyimpanan/pengunggahan data wajah, penyimpanan lokal `SharedPreferences`, serta klausul privasi anak bila menargetkan semua usia.
   - Host secara publik di HTTPS (mis. GitHub Pages `https://fauzanabdulhakim.github.io/winkwheelie/privacy-policy.html`).
   - Tambahkan tombol/tautan **"Kebijakan Privasi"** di `StartMenuOverlay` (membuka dialog kebijakan ringkas + URL lengkap).

### Tahap 2 — Build & Verifikasi Teknis Release Lokal
1. Jalankan `flutter analyze` dan `flutter test` (pastikan seluruh unit/widget test termasuk test baru untuk permission & overlay lulus 100%).
2. Bangun release App Bundle dengan obfuscation & debug symbols terpisah:
   ```powershell
   flutter build appbundle --release --obfuscate --split-debug-info=build/app/outputs/symbols
   ```
   *(Simpan folder `build/app/outputs/symbols` di arsip rilis setiap versi untuk deobfuscation crash Dart!)*
3. Uji build **release** (bukan debug!) di perangkat Android fisik (`flutter install --release` atau via `bundletool build-apks` dari `app-release.aab`):
   - Verifikasi **MediaPipe Face Landmarker** berjalan normal di build R8 minified (tidak crash saat inisialisasi maupun kedipan!).
   - Verifikasi skenario: (a) Cold start → dialog disclosure → Izinkan kamera → AR langsung menyala; (b) Tolak kamera → fallback mode ketuk mulus; (c) Tolak permanen → tombol Pengaturan Aplikasi; (d) Minimize/resume berulang-ulang tanpa crash/camera leak; (e) Rotasi portrait ↔ landscape & font besar tanpa overflow.
4. Verifikasi `.aab` final di Android Studio **APK Analyzer**:
   - Pastikan seluruh `.so` 64-bit berstatus 16 KB aligned & uncompressed.
   - Pastikan merged `AndroidManifest.xml` release **tidak** memuat `INTERNET` atau `AD_ID`.
   - Pastikan `BUNDLE-METADATA/com.android.tools.build.debugsymbols/` dan `obfuscation/proguard.map` ikut terpaket di dalam `.aab`.

### Tahap 3 — Aset Toko & Checklist Manual Google Play Console
1. **Siapkan Screenshots (`store_assets/`):** Ambil 4–6 screenshot ponsel `1080×1920` (24-bit PNG/JPEG tanpa alpha) sesuai rencana di `docs/store/play-store-aso-seo.md` (dan 2+ screenshot tablet 7"/10" jika ingin tampil optimal di tablet).
2. **Revisi Teks ASO:** Gunakan variasi Short Description tanpa kata `"gratis"` dan hindari penyebutan merek pihak ketiga secara berlebihan di Full Description.
3. **Lengkapi *App Content* di Play Console:**
   - **Privacy Policy:** Masukkan URL HTTPS aktif.
   - **App Access:** Semua fungsionalitas dapat diakses tanpa login/kredensial.
   - **Ads:** **No** (tidak mengandung iklan).
   - **Content Rating (IARC):** Isi kuesioner secara jujur (perkiraan rating `Everyone` / `3+`).
   - **Target Audience & Content:** Putuskan secara konsisten (`13+` atau *Mixed Audience* dengan kepatuhan penuh Families Policy).
   - **Data Safety:** Deklarasikan **No** (tidak mengumpulkan maupun membagikan data pengguna; pemrosesan kamera/wajah 100% on-device tanpa transmisi).
   - **Advertising ID:** **No**.
   - **Account Deletion:** Tidak berlaku (aplikasi tidak mendukung pembuatan akun).
4. **Enrol Play App Signing & Jalankan Closed Testing (jika akun personal baru):**
   - Unggah `app-release.aab` ke jalur **Closed Testing**, undang min. **15–20 tester** (target min. 12 aktif) selama **14 hari berturut-turut**, pantau **Pre-Launch Report** & **Android Vitals** (0 crash/ANR), lalu ajukan **Production Access**.

---

## 6. Referensi Sumber Primer Resmi

1. **Google Play Target API Level Requirements:**  
   - https://developer.android.com/google/play/requirements/target-sdk  
   - https://support.google.com/googleplay/android-developer/answer/11926878
2. **Android 16 KB Memory Page Sizes:**  
   - https://developer.android.com/guide/practices/page-sizes
3. **Android 15 & 16 Behavior Changes (Edge-to-Edge & Large Screens / Resizability):**  
   - https://developer.android.com/about/versions/15/behavior-changes-15  
   - https://developer.android.com/about/versions/16/behavior-changes-16  
   - https://developer.android.com/develop/ui/views/layout/edge-to-edge
4. **Play App Signing, R8/ProGuard, Mapping File & Native Debug Symbols:**  
   - https://developer.android.com/studio/publish/app-signing  
   - https://support.google.com/googleplay/android-developer/answer/9842756  
   - https://developer.android.com/build/shrink-code  
   - https://support.google.com/googleplay/android-developer/answer/9848633
5. **Flutter Android Release, Signing & Obfuscation:**  
   - https://docs.flutter.dev/deployment/android  
   - https://docs.flutter.dev/deployment/obfuscate
6. **Android App Bundle (AAB), Size Limit (200 MB) & Play Asset Delivery:**  
   - https://developer.android.com/guide/app-bundle  
   - https://developer.android.com/guide/playcore/asset-delivery
7. **Google Play User Data Policy, Prominent Disclosure, Data Safety & Privacy Policy:**  
   - https://support.google.com/googleplay/android-developer/answer/10144311  
   - https://support.google.com/googleplay/android-developer/answer/10787469  
   - https://support.google.com/googleplay/android-developer/answer/9859455
8. **Account Deletion Policy & Advertising ID (`AD_ID`):**  
   - https://support.google.com/googleplay/android-developer/answer/13327111  
   - https://support.google.com/googleplay/android-developer/answer/6048248
9. **Families Policy, Target Audience & IARC Content Rating:**  
   - https://support.google.com/googleplay/android-developer/answer/9893335  
   - https://support.google.com/googleplay/android-developer/answer/9867159  
   - https://support.google.com/googleplay/android-developer/answer/9859655
10. **Store Listing Graphic Assets & Metadata Policy:**  
    - https://support.google.com/googleplay/android-developer/answer/9866151  
    - https://support.google.com/googleplay/android-developer/answer/9898842  
    - https://developer.android.com/distribute/google-play/resources/icon-design-specifications
11. **Closed Testing Requirements (12 Testers / 14 Days):**  
    - https://support.google.com/googleplay/android-developer/answer/14151465
12. **Android Manifest `<uses-feature>` Implicit Hardware Filtering:**  
    - https://developer.android.com/guide/topics/manifest/uses-feature-element#permissions-features
13. **Google MediaPipe Face Landmarker Android SDK:**  
    - https://ai.google.dev/edge/mediapipe/solutions/vision/face_landmarker/android
