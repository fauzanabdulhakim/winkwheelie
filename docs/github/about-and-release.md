# Metadata Repositori, About, & Rilis GitHub — Wink Wheelie

Panduan metadata resmi siap salin untuk memperbarui halaman **About**, **Topics**, **GitHub Pages (Privacy Policy)**, dan **GitHub Release** pada repositori publik **Wink Wheelie**.

---

## 1. Informasi Repositori

- **Nama Repositori:** `winkwheelie`
- **URL Repositori:** `https://github.com/fauzanabdulhakim/winkwheelie`
- **ID Paket / Application ID:** `com.zantech.winkwheelie`
- **Lisensi:** MIT License (`LICENSE`)

---

## 2. GitHub About

### Deskripsi Singkat *(Maks. 350 karakter — siap tempel di menu Edit Repository Details)*

```text
Game AR 2D endless runner sepeda tanpa sentuh yang dikendalikan kedipan mata secara real-time! Dibangun dengan Flutter, Flame Engine, dan Native CameraX + MediaPipe Face Landmarker (100% privasi on-device & siap Android 16 KB page size).
```

*(Alternatif Bahasa Inggris untuk audiens global GitHub)*:
```text
Hands-free 2D AR endless runner bike game controlled by real-time eye blinks! Built with Flutter, Flame Engine, and a zero-copy Native CameraX + MediaPipe Face Landmarker bridge (100% on-device privacy & Android 16 KB ready).
```

### Website / Homepage *(Aktifkan GitHub Pages dari folder `/docs` branch `master`)*
```text
https://fauzanabdulhakim.github.io/winkwheelie/privacy-policy.html
```

### GitHub Topics *(Salin & tempel di kolom Topics)*
```text
flutter, flame-engine, mediapipe, augmented-reality, face-tracking, blink-detection, endless-runner, mobile-game, android, camerax, kotlin, dart, clean-architecture, mvvm, privacy-first
```

---

## 3. Aktivasi Halaman Kebijakan Privasi (HTTPS untuk Google Play Console)

1. Buka **Settings → Pages** pada repositori `https://github.com/fauzanabdulhakim/winkwheelie/settings/pages`.
2. Pada bagian **Build and deployment → Source**, pilih **Deploy from a branch**.
3. Pilih branch **`master`** dan folder **`/docs`**, lalu klik **Save**.
4. Dalam ±1–2 menit, tautan Kebijakan Privasi aktif dapat diakses publik pada:
   `https://fauzanabdulhakim.github.io/winkwheelie/privacy-policy.html`
5. Tempelkan URL tersebut pada bagian **App content → Privacy policy** di Google Play Console.

---

## 4. Catatan Rilis GitHub (`v1.0.0` / `v1.0.1`)

**Tag:** `v1.0.0` *(atau `v1.0.1` setelah commit perbaikan Play Store)*  
**Judul Rilis:** `Wink Wheelie v1.0.0 — Rilis Perdana Flutter + Flame + Native MediaPipe AR`

### Isi Catatan Rilis (Siap Salin ke GitHub Releases)

```markdown
## 🚲👁️ Wink Wheelie — Game AR Sepeda Kontrol Kedipan Mata

Dengan bangga kami meluncurkan **Wink Wheelie** (`com.zantech.winkwheelie`), penulisan ulang total dari prototipe Meta Spark AR menjadi game mobile mandiri berbasis **Flutter + Flame Engine + Native Android MediaPipe AR** dengan privasi 100% di perangkat!

### ✨ Sorotan Utama
- **Kontrol Kedipan Mata Real-Time (Zero-Copy AR):** Pratinjau GPU CameraX HD (`720×1280`) dipadukan dengan pipeline analisis `320×240` *reusable buffer* menggunakan MediaPipe Face Landmarker `1.3.0` (`LIVE_STREAM`).
- **Mode AR Penuh & Mode Ketuk Layar:** Tampilkan kamera depan sebagai latar langit permainan, atau matikan mode AR kapan saja untuk menghentikan kamera sepenuhnya dan bermain lewat ketukan layar.
- **Siklus 5 Fase Waktu & 5 Cuaca Dinamis:** Transisi halus Pagi → Siang → Sore → Senja → Malam (bintang, bulan sabit, & lampu depan sepeda otomatis) serta cuaca Cerah, Berangin, Hujan, Salju, dan Badai Pasir.
- **Animasi 6-Frame & Dunia Parallax:** Gowes 4-frame 360°, lompat *wheelie*, mendarat *squash-and-stretch* dengan partikel debu ban, dan latar parallax 1,15×.
- **Audio Arkade BGM + 6 SFX:** Pemisahan `AndroidAudioFocus` agar SFX tidak pernah memutus BGM, dilengkapi tombol mute persisten.
- **Siap Google Play Store 2026:** Target Android 16 (API 36), 100% patuh 16 KB page size, aturan R8/ProGuard MediaPipe, simbol debug native (`SYMBOL_TABLE`), *Edge-to-Edge SafeArea*, serta *Prominent Disclosure* & Kebijakan Privasi in-app.
- **Privasi 100% On-Device:** Hanya meminta izin `CAMERA` (tanpa internet, mikrofon, lokasi, iklan, atau pelacak).

### ✅ Verifikasi Kualitas
- `flutter analyze`: **0 isu**
- `flutter test`: **24 / 24 pengujian unit & widget lulus**
- `flutter build appbundle --release`: **Lulus R8 minification & simbol debug native**
- Audit biner ELF 16 KB (`arm64-v8a` & `x86_64`): **100% patuh**
```

---

## 5. Perintah Otomatisasi GitHub CLI (`gh`) *(Opsional)*

Setelah login `gh auth login`, Anda dapat langsung memperbarui About, Topics, dan Release dari terminal:

```bash
# Perbarui deskripsi About, Homepage Privacy Policy, dan Topics repositori
gh repo edit fauzanabdulhakim/winkwheelie \
  --description "Game AR 2D endless runner sepeda tanpa sentuh yang dikendalikan kedipan mata secara real-time! Dibangun dengan Flutter, Flame Engine, dan Native CameraX + MediaPipe Face Landmarker (100% privasi on-device & siap Android 16 KB page size)." \
  --homepage "https://fauzanabdulhakim.github.io/winkwheelie/privacy-policy.html" \
  --add-topic flutter,flame-engine,mediapipe,augmented-reality,face-tracking,blink-detection,endless-runner,mobile-game,android,camerax,kotlin,dart,clean-architecture,mvvm,privacy-first
```
