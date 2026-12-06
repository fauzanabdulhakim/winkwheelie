# Kebijakan Privasi — Wink Wheelie

**Terakhir diperbarui:** 6 Desember 2026  
**Pengembang:** ZanTech (Fauzan Abdul Hakim)  
**ID Paket Aplikasi:** `com.zantech.winkwheelie`  
**Kontak:** [GitHub Issues — winkwheelie](https://github.com/fauzanabdulhakim/winkwheelie/issues)

---

## 1. Ringkasan Komitmen Privasi

**Wink Wheelie** adalah permainan arkade 2D *Augmented Reality* (AR) yang dirancang dengan prinsip **Privasi 100% di Perangkat (*On-Device Privacy*)**.

Kami **tidak mengumpulkan, tidak menyimpan, tidak menjual, dan tidak membagikan** data pribadi, foto, video, maupun data biometrik wajah Anda kepada pihak mana pun.

---

## 2. Penggunaan Kamera & Pemrosesan Data Wajah (*Face Data*)

### Mengapa Aplikasi Meminta Izin Kamera (`android.permission.CAMERA`)?
Izin kamera depan digunakan **secara eksklusif** untuk fitur kontrol kedipan mata (*blink-to-jump*) dan menampilkan pratinjau kamera langsung sebagai latar langit permainan saat **Mode AR** diaktifkan.

### Bagaimana Data Wajah Diproses?
1. **100% Lokal di Memori Perangkat (*On-Device*):**  
   Setiap frame kamera diproses secara *real-time* di RAM perangkat menggunakan pustaka **Google MediaPipe Face Landmarker** (`face_landmarker.task`) yang tertanam lokal di dalam aplikasi.
2. **Hanya Angka Skor Kedipan Sesaat:**  
   Mesin MediaPipe hanya mengekstrak dua nilai numerik sementara (`eyeBlinkLeft` dan `eyeBlinkRight`) untuk memicu aksi lompat karakter sepeda. Frame gambar langsung dibuang dari memori setelah diproses.
3. **Tanpa Perekaman, Penyimpanan, atau Pengunggahan:**  
   - Tidak ada foto, tangkapan layar, video, *face mesh*, atau templat biometrik yang disimpan di penyimpanan internal/eksternal perangkat.
   - Tidak ada data kamera atau wajah yang dikirim ke server pengembang maupun pihak ketiga. Versi rilis aplikasi ini **tidak meminta izin akses internet (`INTERNET`)**.
4. **Kontrol Penuh Pengguna:**  
   Anda dapat menolak izin kamera atau mematikan **Kontrol Kedipan Mata (AR)** kapan saja melalui menu permainan. Saat dimatikan, kamera depan langsung dihentikan sepenuhnya dan Anda tetap dapat bermain menggunakan **Mode Ketuk Layar** (*Tap Mode*).

---

## 3. Data yang Disimpan Secara Lokal di Perangkat

Wink Wheelie hanya menyimpan preferensi permainan sederhana secara lokal pada perangkat Anda menggunakan `SharedPreferences` Android/iOS:
- **Skor Tertinggi (`high_score`)**
- **Tingkat Sensitivitas Kedipan (`sensitivity`)**
- **Status Bisu Audio (`audio_muted`)**
- **Status Persetujuan Informasi Kamera (`camera_disclosure_accepted`)**

Data lokal ini tidak terhubung dengan identitas pribadi Anda, tidak dikirim keluar perangkat, dan dapat dihapus kapan saja melalui menu *Hapus Data Aplikasi* di Pengaturan Android atau dengan mencopot pemasangan aplikasi.

---

## 4. Izin yang Tidak Digunakan

Wink Wheelie menerapkan prinsip *least privilege* dan **tidak** meminta atau mengakses:
- Akses Internet / Jaringan (pada versi rilis produksi)
- Mikrofon / Rekaman Audio (`RECORD_AUDIO`)
- Lokasi GPS / Lokasi Perkiraan
- Kontak, SMS, Log Panggilan, atau File Penyimpanan Eksternal
- Advertising ID (`AD_ID`)

---

## 5. Iklan, Analitik, Akun Pengguna, & SDK Pihak Ketiga

- **Tanpa Iklan:** Aplikasi tidak menampilkan iklan pihak ketiga.
- **Tanpa Analitik & Pelacakan:** Aplikasi tidak menyertakan SDK pelacakan perilaku atau *telemetry* eksternal.
- **Tanpa Akun / Login:** Aplikasi dapat dimainkan sepenuhnya secara luring (*offline*) tanpa registrasi atau pembuatan akun.
- **Pustaka Lokal:** Seluruh pustaka pihak ketiga yang digunakan (Flutter, Flame Engine, AndroidX CameraX, Google MediaPipe Tasks Vision, `audioplayers`, `shared_preferences`) beroperasi secara lokal di perangkat tanpa mengirim data pengguna ke server eksternal.

---

## 6. Privasi Anak-Anak

Wink Wheelie aman dimainkan oleh berbagai kalangan usia karena aplikasi ini tidak mengumpulkan informasi pribadi apa pun dari siapa pun, termasuk anak-anak di bawah usia 13 tahun, serta bebas dari iklan, pembelian dalam aplikasi, maupun fitur obrolan/interaksi daring.

---

## 7. Perubahan pada Kebijakan Privasi

Kami dapat memperbarui Kebijakan Privasi ini dari waktu ke waktu apabila terdapat penambahan fitur baru. Setiap perubahan akan ditampilkan pada halaman ini dengan tanggal pembaruan terbaru.

---

## 8. Kontak

Apabila Anda memiliki pertanyaan terkait Kebijakan Privasi ini, silakan hubungi pengembang melalui repositori resmi:
- **Repositori & Dukungan:** https://github.com/fauzanabdulhakim/winkwheelie
- **Pelaporan Isu Privasi:** https://github.com/fauzanabdulhakim/winkwheelie/issues

---

## Privacy Policy Summary (English)

**Wink Wheelie (`com.zantech.winkwheelie`)** processes front-camera frames **100% locally on your device** in volatile memory (RAM) using Google MediaPipe Face Landmarker solely to detect real-time eye blinks (`eyeBlinkLeft` / `eyeBlinkRight`) for gameplay controls.

- **No Face Data Collected, Stored, or Shared:** No photos, videos, facial landmarks, or biometric templates are ever recorded, saved to disk, or transmitted to any server.
- **Offline & Zero Trackers:** The release build requests only `CAMERA` permission (no microphone, no location, no `INTERNET`, no `AD_ID`, no ads, no analytics, and no user accounts).
- **Local Preferences Only:** Only your local high score, blink sensitivity, mute toggle, and disclosure preference are stored locally on your device via `SharedPreferences`.
- **Optional Camera Usage:** You can disable AR mode at any time to shut down the camera completely and play via tap controls.
