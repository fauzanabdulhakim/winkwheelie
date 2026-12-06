# Panduan Kontribusi — Wink Wheelie

Terima kasih atas minat Anda untuk berkontribusi pada pengembangan **Wink Wheelie** (`com.zantech.winkwheelie`)!

## Standar Arsitektur & Kode

Proyek ini menerapkan prinsip rekayasa perangkat lunak berikut:
- **Clean Architecture + MVVM:** Pisahkan secara tegas lapisan `domain/` (pure Dart tanpa dependensi Flutter), `data/`, dan `presentation/`.
- **Test-Driven Development (TDD):** Setiap perbaikan bug atau penambahan fitur pada domain/ViewModel wajib disertai pengujian unit atau widget pada folder `test/`.
- **Komentar & Dokumentasi Bahasa Indonesia:** Gunakan Bahasa Indonesia yang jelas dan konsisten untuk komentar kode, pesan dokumentasi, dan catatan rilis.
- **Privasi On-Device:** Jangan menambahkan izin sensitif yang tidak diperlukan (seperti `INTERNET`, `RECORD_AUDIO`, `AD_ID`, atau SDK pelacakan pihak ketiga) ke manifest rilis utama.

## Alur Kontribusi

1. **Fork** repositori ini dan buat branch baru dari `master`:
   ```bash
   git checkout -b feat/nama-fitur-anda
   ```
2. Pastikan seluruh dependensi terpasang:
   ```bash
   flutter pub get
   ```
3. Lakukan perubahan kode disertai unit/widget test terkait.
4. Verifikasi kualitas kode sebelum membuka Pull Request:
   ```bash
   flutter analyze
   flutter test
   ```
5. Pastikan **tidak ada** file sensitif (`key.properties`, `*.jks`, `*.keystore`, `local.properties`) yang ikut ter-stage.
6. Buka **Pull Request** dengan deskripsi perubahan yang ringkas, jelas, dan tautkan isu terkait bila ada.

## Pelaporan Bug & Permintaan Fitur

Gunakan template resmi yang tersedia di halaman [GitHub Issues](https://github.com/fauzanabdulhakim/winkwheelie/issues) agar informasi perangkat, versi Android/Flutter, dan langkah reproduksi terdokumentasi lengkap.
