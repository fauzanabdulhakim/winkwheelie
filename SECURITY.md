# Kebijakan Keamanan — Wink Wheelie

## Versi yang Didukung

| Versi | Status Dukungan Keamanan |
| :--- | :---: |
| `1.0.x` | Didukung aktif |
| `< 1.0.0` (`legacy/spark_ar/`) | Diarsipkan (tidak didukung) |

## Prinsip Keamanan & Privasi Aplikasi

- **Pemrosesan Wajah 100% On-Device:** Seluruh analisis kamera melalui MediaPipe Face Landmarker berlangsung lokal di RAM tanpa penyimpanan permanen maupun pengiriman ke jaringan.
- **Least Privilege:** Manifest rilis utama hanya mendeklarasikan `android.permission.CAMERA` (tanpa internet, tanpa mikrofon, tanpa lokasi, tanpa Advertising ID).
- **Keamanan Kredensial Rilis:** Upload keystore (`*.jks`, `*.keystore`) dan `android/key.properties` dikecualikan dari kontrol versi melalui `.gitignore`.

## Melaporkan Kerentanan Keamanan

Jika Anda menemukan celah keamanan, potensi kebocoran memori/data kamera, atau masalah privasi pada **Wink Wheelie**:

1. **Jangan** mempublikasikan rincian eksploitasi secara terbuka di publik sebelum perbaikan dirilis.
2. Laporkan melalui tab **Security Advisories** di repositori GitHub resmi:
   https://github.com/fauzanabdulhakim/winkwheelie/security/advisories/new
3. Sertakan deskripsi masalah, langkah reproduksi, versi aplikasi, dan versi Android/perangkat yang diuji.

Kami menargetkan respons awal dalam waktu maksimal **3×24 jam** dan perbaikan terverifikasi pada rilis patch berikutnya.
