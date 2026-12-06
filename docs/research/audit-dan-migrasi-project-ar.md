# Audit Teknis Mendalam & Strategi Migrasi Proyek AR: `game_blink_sparkAr`

> **Catatan Arsip:** Dokumen ini adalah studi historis pra-migrasi dari repositori lama `game_blink_sparkAr` (Meta Spark AR). Proyek telah selesai dimigrasi penuh menjadi **Wink Wheelie** pada folder `winkwheelie` dengan package `com.zantech.winkwheelie`. Untuk audit kesiapan rilis Google Play Store terkini, lihat [`audit-kesiapan-play-store.md`](audit-kesiapan-play-store.md).  
> **Tanggal Audit:** 2026 (berbasis inspeksi langsung sumber primer repositori dan verifikasi dokumentasi resmi terkini)  
> **Target Repositori Awal (Arsip):** `D:\Data\projectMobile\game_blink_sparkAr`  
> **Artefak Utama yang Diaudit:** `blink-game-tutorial.arproj`, `scripts/script.js`, `scripts/tsconfig.json`, 8 aset PNG di `textures/`, `README.md`, `AGENTS.md`, dan `docs/agents/*`  
> **Status Platform Asal:** **Dihentikan Permanen (End-of-Life)** — Meta Spark Studio, Meta Spark Player, dan Meta Spark Hub ditutup resmi sejak **14 Januari 2025**.

---

## Ringkasan Eksekutif

Repositori `game_blink_sparkAr` adalah prototipe **mini-game endless runner 2D berbasis deteksi kedipan mata (blink-to-jump)** yang dibangun di atas **Spark AR Studio v66–v80** (Januari 2020) untuk filter kamera Facebook dan Instagram. Pemain mengendalikan karakter pesepeda kartun (`bersepeda-png-[1-3].png`) agar melompati rintangan yang meluncur dari kanan ke kiri dengan cara mengedipkan mata.

Hasil audit sumber primer terhadap seluruh file repositori—termasuk pembongkaran arsip ZIP `blink-game-tutorial.arproj` (`main.json`, 117 node terkompilasi di `components_model`, 31 patch root di `patch_graphs_model`, 7 file font `.ttf`, dan 8 file PNG)—mengungkap **7 cacat kritis/bug nyata pada proyek asal**:

1. **Bug Logika Collision Terbalik (`Not` sebelum `Pulse`):** Deteksi tabrakan di `patch_graphs_model` mengalirkan `And(x_match, y_below)` melalui gerbang `Not` ke `Pulse.Turned On -> Game Over.Turn On`. Akibatnya, *Game Over* tidak muncul saat karakter menyentuh rintangan, melainkan **terlambat setelah rintangan selesai melewati karakter**, dan secara keliru **menambahkan +1 skor palsu (phantom score)** pada tabrakan yang seharusnya mematikan.
2. **Counter Skor Terkunci di `maxCount: 5` pada Runtime Terkompilasi:** Walaupun `valuesMap` editor menyimpan `Maximum Count = 100`, komponen terkompilasi `components_model[109]` (`builtin.counter`) menyimpan `params={"jumpValue":0,"maxCount":5}`, menyebabkan skor berpotensi *wrap-around* kembali ke `0` setiap mencapai 5.
3. **Bug Pengacakan Rintangan (`Random(0.934, 2)`):** Meski proyek membundel 4 tekstur rintangan (`textureGroup [1-4]`), patch `Random` + `Round` hanya menghasilkan nilai `1` atau `2`. Dua aset rintangan (indeks `0` peti *loot* dan indeks `3` paku) tidak pernah terpilih oleh randomizer.
4. **Loop Animasi Tidak Berhenti Saat Game Over & Bug Restart 2-Tap:** Status `Game Over` tidak memutus `Bg Loop.Enable` maupun `Collider_random.Enable`, dan tidak mereset posisi rintangan (`Loop Animation.Reset`). Untuk bermain lagi dari layar *Game Over*, pemain harus mengetuk layar **dua kali** dan berisiko langsung tertabrak saat *resume*.
5. **Material Layar Game Over Tanpa Tekstur:** `mat_gameover` menonaktifkan tekstur difus (`isDiffuseTextureIdentifierEnabled: false`) dan `mat_gameover_bg` mengaktifkannya tanpa referensi `diffuseTextureName`, menghasilkan kotak putih polos (`diffuseFactor: 16777215`).
6. **API Skrip Usang + Kebocoran Path Lokal:** `scripts/script.js` menggunakan API sinkron usang (`Scene.root.find()` dan `Patches.getScalarValue()`) yang dideprekasi sejak Spark AR v85+, serta menyisakan *dead code* `directionalLight0`. `scripts/tsconfig.json` membocorkan path Windows lokal (`C:/Users/fauza/AppData/Local/Temp/...`).
7. **Pemborosan Aset Ekstrem:** **79,6% ukuran `.arproj`** (556,3 KB terkompresi dari 699,2 KB) adalah **5 font `.ttf` yatim** yang tidak pernah dipakai di scene. Dua PNG (`Bg.png` 2,85 MB dan `clipart-banana-pile-banana-4.png` 2,08 MB) diekspor **tanpa kompresi deflate** (lebih besar daripada ukuran raw RGBA-nya!).

**Kesimpulan Kelayakan & Migrasi:**  
Karena **Meta Spark telah ditutup permanen sejak 14 Januari 2025**, file `.arproj`, Patch Graph, dan `scripts/script.js` **tidak dapat lagi dijalankan, diuji, maupun dipublikasikan**. Namun, **konsep gameplay inti** dan **sebagian aset visual** (setelah dioptimasi dan dibersihkan dari aset pihak ketiga berisiko hak cipta seperti peti PUBG) tetap layak digunakan ulang melalui **penulisan ulang penuh (full rewrite)** pada stack modern:
- **Rekomendasi Utama (Cross-Platform Mobile Standalone):** **Flutter (Dart) + Flame Game Engine + MediaPipe Face Landmarker** (atau `google_mlkit_face_detection` untuk MVP paling ringan) dengan Clean Architecture + MVVM.
- **Rekomendasi Android Native Murni:** **Kotlin + CameraX + MediaPipe Face Landmarker + Jetpack Compose / Canvas**.
- **Rekomendasi Distribusi Instan Tanpa Instalasi:** **WebAR (TypeScript) + `@mediapipe/tasks-vision` + HTML5 Canvas / PixiJS**.
- **Rekomendasi Pengganti Langsung Social AR:** **Snap Lens Studio (TypeScript)** atau **TikTok Effect House**.

---

## 1. Inventarisasi Sumber Primer Repositori

### 1.1 Struktur File & Riwayat Git

Berdasarkan inspeksi langsung direktori `D:\Data\projectMobile\game_blink_sparkAr` dan `git log --stat`:

- **Riwayat Git (`master`):** Hanya terdiri dari **2 commit** yang dibuat pada hari yang sama (**30 Januari 2020** oleh `Fauzan Abdul Hakim`):
  1. `81b8ca0` (`13:33:12 +0700`): `"game blink"` — menambahkan `README.md` (1 baris: `"# game_blink_sparkAr"`).
  2. `c44b726` (`13:34:18 +0700`): `"game blink file"` — menambahkan `blink-game-tutorial.arproj`, `scripts/script.js`, `scripts/tsconfig.json`, dan 8 file PNG di `textures/`.
- **File Untracked Saat Ini:** `AGENTS.md` dan `docs/agents/{domain.md, issue-tracker.md, triage-labels.md}` (konfigurasi alur kerja agen & issue tracker GitHub; belum ada `GLOSSARY.md` maupun `docs/adr/`).

| Jalur File | Ukuran | Tipe / Peran | Status Pemakaian |
| :--- | ---: | :--- | :--- |
| `blink-game-tutorial.arproj` | 715.942 B (699,2 KB) | Arsip ZIP proyek Spark AR (`main.json` + 7 file `.ttf`) | File proyek utama (proprietary) |
| `scripts/script.js` | 27 baris (~750 B) | Skrip JS Spark AR (hanya jembatan skor ke teks) | Aktif di `scripts_model` (API usang) |
| `scripts/tsconfig.json` | 1 baris (251 B) | Konfigurasi TS auto-generated Spark AR | Non-portabel (path lokal `C:/Users/fauza/...`) |
| `textures/Bg.png` | 2.852.904 B (2,72 MB) | Latar jalan raya + pohon (1024×695, RGBA 8-bit) | Dipakai oleh `mat_bg` (`bg1`, `bg2`) |
| `textures/bersepeda-png-1.png` | 245.936 B (240,2 KB) | Sprite karakter frame 0 — posisi normal (722×784) | Dipakai `0-animation` (`mat_character`) |
| `textures/bersepeda-png-2.png` | 183.170 B (178,9 KB) | Sprite karakter frame 1 — transisi turun (722×784) | Dipakai `0-animation` (`mat_character`) |
| `textures/bersepeda-png-3.png` | 231.510 B (226,1 KB) | Sprite karakter frame 2 — pose *wheelie*/lompat (722×784) | Dipakai `0-animation` (`mat_character`) |
| `textures/92067-box-turquoise-playerunknowns-green-fortnite-loot-battlegrounds.png` | 188.784 B (184,4 KB) | Obstacle frame 0 — peti *air drop* PUBG (600×430) | Terdaftar di `Colli-animation`, **tidak pernah terpilih randomizer** |
| `textures/box_wooden.png` | 119.259 B (116,5 KB) | Obstacle frame 1 — peti kayu (512×512) | Dipakai `Colli-animation` |
| `textures/clipart-banana-pile-banana-4.png` | 2.080.619 B (1,98 MB) | Obstacle frame 2 — kulit pisang (1024×507) | Dipakai `Colli-animation` |
| `textures/pregos-e-parafusos-em-png-queroimagem-ceiça-crispim (2).png` | 16.941 B (16,5 KB) | Obstacle frame 3 — paku logam (320×640) | Terdaftar di `Colli-animation`, **tidak pernah terpilih randomizer** |
| `README.md` | 24 B | Hanya berisi string `"# game_blink_sparkAr"` | Dokumentasi kosong |
| `AGENTS.md` & `docs/agents/*` | 4 file Markdown | Konvensi agen (issue tracker, triage labels, domain) | Untracked, tidak mendokumentasikan kode game |

### 1.2 Struktur Internal Arsip `blink-game-tutorial.arproj`

Inspeksi biner menunjukkan `blink-game-tutorial.arproj` diawali signature `PK\x03\x04` (arsip ZIP) berisi **8 entri**:
- `main.json` (**805.628 B** tidak terkompresi; **71.934 B** terkompresi) — definisi lengkap scene, material, tekstur, manifest, patch graph, dan 117 komponen terkompilasi.
- **7 file biner TrueType Font (`.ttf`)** berheader `\x00\x01\x00\x00...GDEF` (total **1.184.196 B** tidak terkompresi; **642.784 B** terkompresi).

Metadata dokumen di root `main.json`:
- `creatorIdentifier`: `com.facebook.arstudio.skylight`
- `creatorPlatform`: `windows`
- `creatorFileVersion`: `{"dev": 0, "patch": 0, "prod": 66}` (dibuat pertama kali di **Spark AR Studio v66**)
- `version`: `{"dev": 0, "patch": 0, "prod": 80}` (terakhir disimpan di **Spark AR Studio v80**)
- `manifest.engineSDKVersion`: `80.0`
- `previousDocumentIds`: `["c79877ef20a049a68dce68d7993defb4"]` (mengindikasikan proyek diturunkan/disalin dari proyek tutorial sebelumnya, selaras dengan nama file `blink-game-tutorial.arproj`)
- `target.targetPlatforms`: `["facebook", "instagram"]`
- `cameraNear`: `0.01`, `cameraFar`: `50`, `measurementUnit`: `1`

---

## 2. Audit Detail Proyek

### 2.1 Tentang Proyek, Tujuan, dan Alur Permainan

Proyek ini adalah **AR Face-Controlled 2D Endless Runner** (mirip *Chrome Dino* / *Flappy-style obstacle jumper*):
- **Mekanik Inti:** Kamera depan melacak wajah pengguna (`facetracker0`). Bagian atas latar transparan menampilkan wajah pengguna secara *real-time*, sementara di bagian bawah layar terdapat jalan raya berjalan (`bg1`, `bg2`) dengan karakter anak bersepeda (`character`) yang melompat setiap kali pengguna **mengedipkan mata** (`Blink` patch) untuk menghindari rintangan (`colliders`) yang datang dari kanan ke kiri.
- **Target Pengguna:** Pengguna kasual Instagram Stories dan Facebook Camera (format potret 9:16, `manifest.supportsPortrait: true`, `supportsLandscape: false`).
- **Alur Permainan Aktual (direkonstruksi langsung dari `patch_graphs_model` & `components_model`):**
  1. **Keadaan Awal (Idle):** Saat filter dibuka, `Switch[217465]` berada pada kondisi `Off` (`Play = false`), `03_gameOver` tersembunyi (`hidden: true`), karakter diam di `(-125, -200, 0)`, rintangan diam di `(250, -220, 0)`, dan teks `number` menampilkan placeholder statis `"20\n"` hingga skrip menimpanya dengan nilai `score` (`0`). Tidak ada layar pembuka (*start screen*) atau instruksi (*"Tap to start"* / *"Blink to jump"*).
  2. **Memulai Permainan:** Pengguna mengetuk layar (`Screen Tap[217409] -> Switch[217465].Flip`), mengubah `Play` menjadi `true`. Hal ini mengaktifkan `Bg Loop` (siklus 3,0 detik) dan `Collider_random` (siklus 1,5 detik).
  3. **Aksi Melompat:** Setiap kali `Blink[222499]` mendeteksi kedipan mata, grup `character animation` memicu `Animation` naik selama **0,3 detik** (`[-125, -200, 0]` $\rightarrow$ `[-125, -80, 0]`, kurva easing ID `14`), lalu `Delay(0.3s)` memicu `Animation.Reverse` selama **0,3 detik** kembali ke tanah. Secara paralel, 3 node `Delay` (`0s`, `0.5s`, `0.6s`) mengubah frame sprite karakter (`frame 2` $\rightarrow$ `frame 1` $\rightarrow$ `frame 0`).
  4. **Pergantian Rintangan:** Setiap kali `Collider_random` menyelesaikan 1 iterasi (1,5 detik), sinyal `Looped` memicu `Random(0.934, 2) -> Round -> Colli-animation.Current Frame`.
  5. **Skor & Tabrakan:**
     - **Zona X:** `Equals[224619]` mengecek `|collider.x - character.x| <= 40` (yaitu `collider.x` $\in [-165, -85]$).
     - **Zona Y:** `Greater Than[224689]` mengecek `(collider.y + 100) > character.y`, yakni `-120 > character.y`.
     - **Skor:** Ketika rintangan memasuki zona X saat `Play && !GameOver`, `Counter[225653]` dinaikkan `+1` dan dikirim ke `script.js` melalui bridge `To Script` (`score`).
     - **Tabrakan & Game Over:** Seharusnya aktif saat `x_match && y_below`, tetapi karena cacat node `Not[225143]`, `Game Over` baru menyala saat kondisi tabrakan **berakhir**, menampilkan canvas `03_gameOver` bertuliskan `"Tap to replay"`.
  6. **Restart:** Mengetuk layar saat *Game Over* membalik `Switch[217465]` ke `Off`, yang melalui `Pulse[225317].Turned Off` mematikan `Game Over` dan mereset `Counter` ke `0`—namun permainan berhenti di posisi `Off`, memaksa pengguna mengetuk layar **kedua kalinya** untuk mulai lagi.

---

### 2.2 Audit Kode & Arsitektur

#### A. Analisis `scripts/script.js` dan `scripts/tsconfig.json`

Seluruh kode imperatif repositori hanya berjumlah **27 baris** di `scripts/script.js`:

```javascript
// scripts/script.js:11-24
const Diagnostics = require('Diagnostics');        // TIDAK TERPAKAI (dead import)
const Scene = require('Scene');
const Patches = require('Patches');

const directionalLight = Scene.root.find('directionalLight0'); // DEAD CODE + API USANG
const counterNumber = Scene.root.find('number');               // API USANG (sync)
const scoreNumber = Patches.getScalarValue('score');           // API USANG (sync)

const directionalLightIntensity = directionalLight.intensity;  // DEAD CODE
counterNumber.text = scoreNumber.toString();
```

Temuan kode sumber:
1. **API Deprecated / Incompatible sejak Spark AR v85+:** `Scene.root.find()` dan `Patches.getScalarValue()` adalah API sinkron era v66–v80. Mulai Spark AR v85, Meta mewajibkan API asinkron (`await Scene.root.findFirst('number')` dan `await Patches.outputs.getScalar('score')`) karena pemuatan scene graf dilakukan secara asinkron. Skrip ini akan langsung gagal (*runtime error*) pada versi Meta Spark modern (v85–v180) tanpa migrasi `async/await`.
2. **Dead Code Sisa Template:** `Diagnostics` (baris 11), `directionalLight` (baris 16), dan `directionalLightIntensity` (baris 23) adalah sisa *boilerplate* default Spark AR Studio yang tidak dihapus.
3. **Nihil Error Handling & Null Safety:** Tidak ada pengecekan apakah `counterNumber` atau `scoreNumber` berhasil ditemukan, dan tidak ada `try/catch`. Jika objek teks `number` diganti namanya di scene, skrip langsung *crash*.
4. **Kebocoran Konfigurasi Lokal (`scripts/tsconfig.json:1`):**
   - Berisi `"baseUrl": "C:/Users/fauza/AppData/Local/Temp/226224e851982f78cd4bffa2548ca1c291927a/skylight-typedefs"`.
   - File auto-generated ini tidak seharusnya di-commit ke Git (tidak ada `.gitignore` di repositori), membocorkan nama akun Windows lokal, dan mematahkan IntelliSense/type-checking di mesin pengembang lain.

#### B. Analisis Arsitektur Patch Editor & Pola Desain

99% logika bisnis berada dalam Visual Patch Graph (`patch_graphs_model`, 31 node root + 3 grup kustom: `Bg Loop`, `Collider_random`, `character animation`, yang dikompilasi menjadi **117 node** di `components_model`).

| Aspek Arsitektur | Kondisi Aktual di `game_blink_sparkAr` | Penilaian |
| :--- | :--- | :--- |
| **Pemisahan Tanggung Jawab (Clean Code)** | Logika game, deteksi tabrakan, input kamera, animasi sprite, dan *presentation* tercampur langsung di satu root patch graph tanpa batas lapisan (*layer*). | **Buruk** |
| **Pola OOP / MVVM / MVP** | Tidak diterapkan. Seluruh state berupa 4 node `Switch`/`Toggle` dan 1 `Counter` yang saling terhubung lewat kabel *ad-hoc* tanpa *Finite State Machine* (FSM) eksplisit. | **Tidak Ada** |
| **Manajemen State** | State terpecah menjadi kombinasi boolean implisit (`Play`, `Game Over`, `Switch[225807]`, `Switch[225583]`) yang rentan desinkronisasi (terbukti memicu bug 2-tap restart & loop terus jalan). | **Rapuh** |
| **Testability (TDD)** | **0% unit-testable.** Logika terkurung dalam JSON proprietary `main.json` yang hanya bisa dieksekusi di runtime Spark AR Studio (yang kini sudah mati). | **Tidak Dapat Diuji** |
| **Reusability** | Grup patch `Bg Loop`, `Collider_random`, dan `character animation` memiliki nilai koordinat *hardcoded* (`-125`, `-200`, `-220`, `250`, `-250`) yang terikat langsung ke objek scene tertentu. | **Sangat Rendah** |

#### C. Katalog Bug Aktual & Race Conditions (Terverifikasi dari `main.json`)

| ID | Tingkat | Lokasi di `main.json` | Deskripsi Teknis Bug & Dampak |
| :--- | :--- | :--- | :--- |
| **BUG-01** | **Kritis** | `patch_model:224801` (`And`) $\rightarrow$ `225143` (`Not`) $\rightarrow$ `224857` (`Pulse`) $\rightarrow$ `225073` (`Game Over`); terkonfirmasi di `components_model[96, 102, 97, 100]` | **Logika Collision Terbalik:** `And` bernilai `true` saat tabrakan terjadi. Karena melewati `Not`, sinyal masuk ke `Pulse` menjadi `false` saat tabrakan dan baru berubah `false -> true` (`Turned On`) **setelah tabrakan berakhir**. Dampaknya: (1) Game Over telat muncul; (2) bersamaan dengan alur skor (`components_model[106..111]`), pemain menerima **+1 skor palsu** pada rintangan yang membunuhnya sebelum layar Game Over muncul. |
| **BUG-02** | **Kritis** | `components_model[109]` (`builtin.counter`, `params={"jumpValue":0,"maxCount":5}`) vs `valuesMap` (`Maximum Count: 100`) | **Desinkronisasi & Batas Skor Rendah:** Komponen terkompilasi menyimpan `maxCount: 5` (diduga hasil *stale compile* di Spark AR v80 atau nilai tidak ter-rebuild saat properti diubah). Di runtime, skor akan *wrap-around* dari `4 -> 0` (atau `99 -> 0` jika menggunakan `valuesMap`). Tidak ada skor tak terbatas. |
| **BUG-03** | **Tinggi** | `patch_model:220849` (`Random`: `Start Value = 0.934`, `End Value = 2`) $\rightarrow$ `220961` (`Round`) $\rightarrow$ `Colli-animation.Current Frame` | **Randomizer Rintangan Cacat:** Dari 4 frame tekstur (`0, 1, 2, 3`), `Round(Random(0.934, 2))` hanya menghasilkan **`1`** (`box_wooden.png`) atau **`2`** (`clipart-banana-pile-banana-4.png`). Frame `0` dan `3` menjadi *dead asset* setelah loop pertama. |
| **BUG-04** | **Tinggi** | `patch_model:217465` (`Switch`) $\rightarrow$ `217535` (`Play`) $\rightarrow$ `Bg Loop` & `Collider_random`; `225317` (`Pulse`) | **Animasi Tidak Berhenti Saat Game Over & Bug Restart 2-Tap:** `Game Over` tidak memutus `Enable` pada `Bg Loop` dan `Collider_random`. Background & rintangan tetap bergerak di belakang layar *Game Over*. Selain itu, `Loop Animation.Reset` tidak pernah dihubungkan; tap pertama saat Game Over hanya mematikan `Play` (idle) + reset skor, sehingga butuh **2 ketukan** untuk bermain lagi dan rintangan bisa langsung berada di posisi karakter. |
| **BUG-05** | **Sedang** | `patch_model:AEB400C9` (`character animation`) + `Blink[222499]` | **Race Condition Double-Blink & Input Tidak Terkunci:** `Blink` tidak di-gate oleh status `Play && !GameOver` maupun status `isJumping`. Jika pemain berkedip 2 kali cepat (mis. `t=0s` dan `t=0.2s`), `Delay(0.3s)` dari kedipan pertama tetap menembakkan `Animation.Reverse` pada `t=0.3s` di tengah lompatan kedua, memotong puncak lompatan secara paksa. Karakter juga tetap bisa melompat di layar Idle dan Game Over. |
| **BUG-06** | **Sedang** | `defaultMaterial:E409B499` (`mat_gameover`) & `D10B395C` (`mat_gameover_bg`) | **Tekstur Layar Game Over Hilang:** `mat_gameover` memiliki `isDiffuseTextureIdentifierEnabled: false`, sedangkan `mat_gameover_bg` memiliki `isDiffuseTextureIdentifierEnabled: true` namun **tanpa kunci `diffuseTextureName`**. Layar Game Over hanya merender warna difus putih polos (`16777215`). |
| **BUG-07** | **Rendah** | `2_d_text_model:F59AABE2` (`number`), `text: "20\n"` | **Placeholder & Newline Liar:** Nilai default teks skor di scene mengandung angka hardcoded `"20"` diikuti karakter newline (`\n`), berpotensi menggeser *vertical alignment* teks sebelum `script.js` meng-override nilainya. |

---

### 2.3 Audit Performa

#### A. Audit Aset Tekstur & Memori (Disk vs VRAM)

| File Tekstur | Dimensi (px) | Rasio Aspek | Ukuran Disk | Raw RGBA VRAM | Temuan Optimasi |
| :--- | :---: | :---: | ---: | ---: | :--- |
| `Bg.png` | 1024×695 | 1,47:1 | **2.852.904 B (2,72 MB)** | 2,71 MB | **KRITIS:** Diekspor tanpa kompresi deflate (348+ chunk IDAT 8 KB *uncompressed*); ukuran disk > raw RGBA! Bisa ditekan hingga ~90–150 KB (~95% penghematan) dengan WebP/PNG terkompresi. |
| `clipart-banana-pile-banana-4.png` | 1024×507 | 2,02:1 | **2.080.619 B (1,98 MB)** | 1,98 MB | **KRITIS:** Sama-sama *uncompressed PNG* padahal hanya clipart 3 warna! Resolusi 1024 px juga *oversized* untuk plane obstacle kecil (`sx=6.66`). |
| `bersepeda-png-1.png` | 722×784 | 0,92:1 | 245.936 B (240,2 KB) | 2,16 MB | Non-Power-of-Two (NPOT); resolusi terlalu besar untuk sprite 2D kecil di layar HP (256×256 atau 384×384 sudah cukup). |
| `bersepeda-png-2.png` | 722×784 | 0,92:1 | 183.170 B (178,9 KB) | 2,16 MB | Sama seperti frame 1; secara visual hampir identik dengan frame 1. |
| `bersepeda-png-3.png` | 722×784 | 0,92:1 | 231.510 B (226,1 KB) | 2,16 MB | Sama seperti frame 1; idealnya digabung menjadi 1 *sprite sheet / texture atlas*. |
| `92067-box-turquoise...png` | 600×430 | 1,40:1 | 188.784 B (184,4 KB) | 0,98 MB | NPOT; **tidak pernah tampil** karena BUG-03. |
| `box_wooden.png` | 512×512 | 1,00:1 | 119.259 B (116,5 KB) | 1,00 MB | Satu-satunya tekstur Power-of-Two (POT) yang proporsional. |
| `pregos-e-parafusos... (2).png` | 320×640 | 0,50:1 | 16.941 B (16,5 KB) | 0,78 MB | NPOT; **tidak pernah tampil** karena BUG-03. |
| **TOTAL (8 file PNG)** | — | — | **5.919.123 B (5,64 MB)** | **13,94 MB** | Total ukuran mentah melampaui batas standar paket filter AR mobile (dulu Spark AR membatasi ukuran ekspor 4 MB!). |

*Catatan:* Di `exportConfig`, `useSmartCompressionGlobally: true` (`globalSmartQuality: 75`, ETC2/PVRTC) akan mengompresi tekstur saat *export* ke Meta Spark Hub, namun pada sumber repositori ukuran tekstur mentah 5,64 MB dan pemborosan resolusi NPOT tetap membebani *pipeline* build serta VRAM (13,94 MB uncompressed RGBA; tidak digabung ke dalam satu *texture atlas*).

#### B. Audit Font Bloat di `.arproj`

Terdapat **7 font TrueType (`.ttf`)** tertanam langsung di dalam arsip `blink-game-tutorial.arproj`:

| Nama Font | Status di Scene | Ukuran Uncompressed | Ukuran Compressed |
| :--- | :---: | ---: | ---: |
| `Facebook Narrow Bold` | **Dipakai** (`text`, `text0`) | 77.728 B | 35.024 B |
| `Facebook Sans Bold` | **Dipakai** (`number`) | 74.204 B | 38.132 B |
| `Facebook Hand Bold` | Tidak dipakai | 243.408 B | 128.142 B |
| `Facebook Stencil Bold` | Tidak dipakai | 73.568 B | 35.877 B |
| `NotoSans Bold` | Tidak dipakai | 203.012 B | 116.177 B |
| `NotoSerif Bold` | Tidak dipakai | 248.544 B | 139.062 B |
| `NotoSerif Bold Italic` | Tidak dipakai | 263.732 B | 150.370 B |
| **Total 5 Font Yatim** | **Tidak dipakai** | **1.032.264 B (87,2%)** | **569.628 B (88,6% dari font / 79,6% dari total `.arproj`)** |

#### C. Draw Calls, Scene Overhead, & Lifecycle Mobile

- **Draw Calls & Material:** Scene memiliki **5 material** (`mat_bg`, `mat_character`, `mat_colliders`, `mat_gameover`, `mat_gameover_bg`), **5 plane**, **1 rectangle**, dan **3 objek 2D text** — total ~8–9 draw call aktif (tergolong sangat ringan untuk GPU modern). Semua material menggunakan *unlit/flat shading* (`lightingEnabled: false`, `blendMode: 5` / Alpha Blend, `writeDepth: true`, `readDepth: true`).
- **Overhead Lampu 3D Mubazir:** Scene tetap menyertakan `directionalLight0` (`intensity: 0.8`) dan `ambientLight0` (`intensity: 0.2`) meskipun **seluruh 5 material tidak menggunakan pencahayaan (`lightingEnabled: false`)**.
- **Beban Face Tracking & Target 60 FPS:** `manifest.effectFramerate: 60` dan `effectUsesFaceTracker3D: true` (`faceTrackerMaxFaces: 1`). Di perangkat Android kelas menengah/bawah, menjalankan inferensi *face tracking 3D* pada 60 FPS bersamaan dengan evaluasi 117 komponen reaktif per frame—ditambah **BUG-04** yang membiarkan `Time Driver` terus aktif saat layar *Game Over*—berpotensi memicu *thermal throttling* dan pemborosan baterai saat idle/game over.

---

### 2.4 Audit UI & UX, Menu, dan Fitur

#### A. Inventaris Elemen UI di Scene (`main.json`)

Semua elemen UI dibangun di dalam 4 `composition_model` (`width: 3.6`, `height: 7.4`, `scale: 0.06757`) yang **bersarang di bawah `facetracker0`**:

1. **`01_background`**: `bg1` dan `bg2` (2 plane jalan raya + pohon yang bergulir horizontal).
2. **`02_gameElement`**: `character` (plane pesepeda) dan `colliders` (plane rintangan).
3. **`03_gameOver`** (`hidden: true` saat awal):
   - `bg` (`rectangle_model` 3.6×7.4, material `mat_gameover_bg` — putih polos karena tanpa tekstur).
   - `gameOverPlane` (`plane` 55.47×55.47, material `mat_gameover` — putih polos karena tekstur dinonaktifkan).
   - `text0` (`2_d_text_model`): `"Tap to replay"`, warna hitam (`color: 0`), `fontSize: 0.3`, posisi `y: -2`.
4. **`04_score`**:
   - `text`: `"YOUR SCORE"`, `pinnedTop: true`, `fontSize: 0.3`, posisi `y: 3.2`.
   - `number`: teks angka skor dinamis (default `"20\n"`), `fontSize: 0.8`, posisi `y: 2.1`.

#### B. Matriks Kelengkapan Fitur UX

| Fitur Standar Mobile Game | Status | Keterangan Audit |
| :--- | :---: | :--- |
| Start Screen / Title Menu | **Tidak Ada** | Langsung masuk ke scene game diam; pemain tidak diberi tahu harus tap layar untuk mulai. |
| Instruksi / Onboarding ("Blink to Jump") | **Tidak Ada** | Tidak ada teks petunjuk kedipan mata maupun indikator kalibrasi wajah (*face not detected*). |
| Tombol Pause / Resume | **Tidak Ada** | Mengetuk layar saat bermain justru membalik `Switch[217465]` ke `Off`, sekaligus **mereset skor ke 0** (`Pulse[225317].Turned Off -> Switch[225807] -> Counter.Jump(0)`). |
| Layar Game Over | **Rusak / Tidak Lengkap** | Ada, namun kedua materialnya (`mat_gameover`, `mat_gameover_bg`) putih polos tanpa ilustrasi/teks "GAME OVER"; hanya menampilkan teks kecil `"Tap to replay"`. |
| Mekanisme Restart | **Cacat UX** | Butuh **2 kali tap** karena tap pertama hanya mematikan `Play` dan menyembunyikan layar Game Over. |
| Skor Saat Ini (Live Score) | **Ada (Cacat)** | Ditampilkan via `04_score/number`, namun terdampak BUG-01 (skor palsu saat mati) & BUG-02 (`maxCount: 5`). |
| High Score / Persistence | **Tidak Ada** | `manifest.effectUsesPersistence: false`; skor hilang setiap sesi. |
| Audio / BGM / SFX | **Tidak Ada** | `sounds: []`, `internal_sounds_model: []`, `playback_controllers_model: []`. Tidak ada efek suara lompat, skor, maupun tabrakan. |
| Progresi Kesulitan (Difficulty Scaling) | **Tidak Ada** | Kecepatan rintangan konstan (`Duration: 1.5s` untuk jarak 500 unit = 333,3 unit/detik selamanya). |
| Responsivitas Rasio Layar | **Buruk** | Seluruh 4 canvas ditaruh di bawah **`facetracker0`** dengan ukuran tetap `3.6 × 7.4` (rasio 18:37) tanpa fleksibilitas *safe area/notch*. Pergerakan kepala pengguna memengaruhi transformasi canvas, dan teks `"YOUR SCORE"` / `"number"` tidak memiliki `scaleToFit` maupun proteksi *notch/Dynamic Island*. |

---

### 2.5 Audit Animasi & Aset Visual

1. **Mekanisme Animasi (100% Patch Editor, 0% Script):**
   - **Infinite Scrolling Background (`Bg Loop`):** 1 `Loop Animation` (`Duration: 3.0s`, linear curve `0`) menggerakkan `bg1` dari `x = 200` ke `-600` dan `bg2` dari `x = 1000` ke `200` (jarak 800 unit = kecepatan **266,7 unit/detik**). Transisi sambungan *seamless* secara matematis karena tepat saat `bg1` di `-600`, `bg2` berada di `200` dan langsung bertukar tempat.
   - **Obstacle Movement (`Collider_random`):** 1 `Loop Animation` (`Duration: 1.5s`, linear curve `0`) menggerakkan `colliders` dari `x = 250` ke `-250` pada `y = -220` (jarak 500 unit = kecepatan **333,3 unit/detik**, lebih cepat 25% dari background sehingga secara visual rintangan "meluncur/tergelincir" di atas aspal!).
   - **Character Jump (`character animation`):** `Animation` (`Duration: 0.3s`, easing curve `14`) menaikkan `y` dari `-200` ke `-80` (+120 unit), lalu `Delay(0.3s)` membalik animasi ke `-200` (total airtime **0,6 detik**). Sprite diubah pada `t=0s` (`frame 2` *wheelie*), `t=0.5s` (`frame 1`), `t=0.6s` (`frame 0`).
   - **Ketiadaan Idle/Pedaling Animation:** Saat berada di tanah, karakter **membeku statis** pada `bersepeda-png-1.png` (roda dan kaki tidak berputar sama sekali), mengurangi rasa hidup (*game feel*).
2. **Kualitas Aset Visual & Masalah Proporsi/Lisensi:**
   - **Art Direction Clash:** Menggabungkan ilustrasi vektor kartun (`Bg.png`, `bersepeda-png-*`), peti isometrik vektor (`box_wooden.png`), clipart bergaris tebal (`clipart-banana-pile-banana-4.png`), render semi-realistis 3D peti PUBG (`92067-box-turquoise...`), dan vektor gradien logam (`pregos-e-parafusos...`).
   - **Distorsi Rasio Aspek:** Plane `colliders` berbentuk persegi 1:1 (`sx = 6.657, sy = 6.657`), sehingga kulit pisang (`1024×507`, rasio 2,02:1) akan terdistorsi menyempit 2× dan paku (`320×640`, rasio 1:2) akan melebar 2×.
   - **Risiko Hak Cipta (IP) & Penamaan File:** `92067-box-turquoise-playerunknowns-green-fortnite-loot-battlegrounds.png` jelas merupakan aset *air drop crate* dari **PUBG** (berisiko pelanggaran IP/DMCA jika dipublikasikan di Play Store/App Store). File `pregos-e-parafusos-em-png-queroimagem-ceiça-crispim (2).png` mengandung karakter non-ASCII (`ç`), spasi, dan tanda kurung yang **tidak valid untuk Android resource naming** (`[a-z0-9_]`) dan rawan error lintas OS.

---

### 2.6 Audit Keamanan & Privasi

1. **Capabilities & Permissions di `manifest`:**
   - **Aktif:** `effectUsesFaceTracker: true`, `effectUsesFaceTracker3D: true`, `effectUsesTouchGestures: true`, `touchGesturesSupportsTap: true`, `effectUsesJavascriptToPatchesBridging: true`, `effectUsesTwoDimensionalText: true`, `cameraControlDefaultCameraFacing: 0` (kamera depan).
   - **Tidak Aktif (Aman):** `effectUsesNetworking: false`, `effectUsesLocation: false`, `effectUsesPersistence: false`, `effectUsesAudio: false`, `effectUsesMicrophone: false`.
   - **Temuan Kebersihan Izin (Least Privilege):** Scene tetap menyertakan objek `Microphone` (`microphone_model:FA0EE0DC-...`) dan `manifest.effectDisablesMicrophone: false` meskipun tidak ada fitur audio/suara. Seharusnya mikrofon dinonaktifkan secara eksplisit.
2. **Penanganan Data Kamera & Biometrik Wajah:**
   - Pada arsitektur Spark AR, pemrosesan wajah dilakukan *on-device* di dalam *sandbox* aplikasi induk (Instagram/Facebook) tanpa akses jaringan (`effectUsesNetworking: false`).
   - **Implikasi Krusial Saat Migrasi ke Aplikasi Mobile Standalone:** Begitu menjadi aplikasi mandiri (Android/iOS/Web), tanggung jawab kepatuhan privasi berpindah sepenuhnya ke pengembang aplikasi:
     - **Pemrosesan 100% On-Device:** Frame kamera dan koordinat landmark/blendshape wajah WAJIB diproses di memori lokal (*ephemeral*), tidak pernah disimpan ke disk, log, atau dikirim ke server.
     - **Kepatuhan Store & Regulasi:** Wajib mendeklarasikan penggunaan kamera (`android.permission.CAMERA`, `NSCameraUsageDescription` di iOS), mengisi **Google Play Data Safety** & **Apple App Privacy Nutrition Labels**, menyediakan *in-app consent* yang jelas sebelum membuka kamera, serta mematuhi **UU PDP (UU No. 27/2022 di Indonesia)** dan **GDPR/BIPA** terkait data biometrik/wajah (meski hanya deteksi kedipan *ephemeral* tanpa identifikasi identitas/biometric template).
3. **Kebocoran Metadata Pengembang & Integritas:**
   - `scripts/tsconfig.json:1` mengekspos path sistem lokal (`C:/Users/fauza/AppData/Local/Temp/...`).
   - Tidak ada *dependency manager* (`package.json`), tidak ada `.gitignore`, dan tidak ada penyimpanan skor terenkripsi/anti-tamper (jika nanti ditambah *leaderboard* online, validasi skor sisi server wajib diterapkan).

---

## 3. Kelayakan Penggunaan Ulang Pasca Penutupan Total Meta Spark AR

### 3.1 Fakta Resmi Penutupan Meta Spark (Sumber Primer)

- **Pengumuman Resmi:** Pada **27 Agustus 2024**, Meta menerbitkan pengumuman resmi di blog **Meta Spark** (`spark.meta.com`) mengenai keputusan menghentikan seluruh platform alat dan konten pihak ketiga Meta Spark demi memfokuskan investasi pada teknologi komputasi generasi berikutnya (seperti kacamata AR).
- **Tanggal Penutupan Permanen:** Efektif **14 Januari 2025**, seluruh ekosistem pihak ketiga Meta Spark—termasuk **Meta Spark Studio**, **Meta Spark Player**, dan **Meta Spark Hub**—resmi dimatikan dan tidak lagi dapat diakses. Seluruh efek AR buatan kreator/brand pihak ketiga dihapus dari Facebook, Instagram, dan Messenger (hanya efek *first-party* buatan internal Meta yang dipertahankan).
- **Dampak Langsung terhadap Repositori Ini:** File `blink-game-tutorial.arproj` dan `scripts/script.js` **sepenuhnya mati secara operasional** (*non-executable* & *non-publishable*). Bahkan jika ditemukan *installer* lama Spark AR Studio secara tidak resmi, efek tidak bisa diuji di Meta Spark Player resmi maupun dipublikasikan ke platform mana pun.

### 3.2 Analisis Jujur: Apakah Proyek Ini Bisa Dipakai Ulang?

**Jawaban jujur:** **TIDAK bisa dipakai ulang secara langsung (*drop-in*)** di mesin game, aplikasi mobile, maupun platform AR lain mana pun. Namun, **proyek ini SANGAT LAYAK dijadikan cetak biru (blueprint) dan aset awal** untuk dibangun ulang (*clean rewrite*) menjadi:
1. **Game Mobile AR Standalone (Android / iOS):** **Sangat Layak.** Mekanik *blink-to-jump* ringan, viral-friendly, dan mudah dimainkan satu tangan tanpa menyentuh layar. Bahkan pada aplikasi standalone Anda terbebas dari batasan ukuran 4 MB, batas durasi, serta bisa menambahkan *high score*, *leveling*, *audio SFX*, *skin karakter*, dan monetisasi.
2. **Aplikasi AR Non-Game (Edukasi/Kesehatan/Aksesibilitas):** **Layak secara konsep mekanik.** Mesin deteksi kedipan mata (*blink event detector* berbasis blendshape/eye-open probability) dapat dipakai ulang untuk aplikasi latihan kesehatan mata (*blink reminder / dry-eye therapy*), kontrol *hands-free* untuk aksesibilitas disabilitas motorik, atau *liveness detection* (anti-spoofing KYC).
3. **Platform Social AR Lain (Snap Lens Studio / TikTok Effect House):** **Layak (migrasi tercepat untuk distribusi sosial)**, tetapi seluruh patch graph dan scene tetap harus dibangun ulang dari nol di editor target.
4. **WebAR (Browser Mobile & Desktop):** **Sangat Layak untuk distribusi viral berbasis tautan (URL/QR)** tanpa mengharuskan pengguna mengunduh aplikasi dari Play Store/App Store.

### 3.3 Pemisahan Eksplisit: Reusable vs Non-Portable

| Kategori | Komponen di Repositori | Status | Catatan Teknis Penggunaan Ulang |
| :--- | :--- | :---: | :--- |
| **REUSABLE (Bisa Dipakai Ulang)** | **Konsep Gameplay & Game Loop** (*Blink-to-Jump* endless runner, kecepatan scrolling, durasi lompat 0,6s, mekanik skor per rintangan) | **100% Reusable** | Perlu diperbaiki cacat desainnya (tambah *difficulty scaling*, *pedaling loop*, FSM yang benar, dan perbaikan collision AABB). |
| **REUSABLE (Dengan Optimasi)** | `textures/Bg.png`, `textures/bersepeda-png-[1-3].png`, `textures/box_wooden.png`, `textures/clipart-banana-pile-banana-4.png` | **Reusable Bersyarat** | Wajib dikompres ulang (WebP/PNG optimal — menghemat >90% ukuran), diseragamkan gaya visual & resolusi (mis. *sprite atlas*), serta diverifikasi lisensi komersialnya. |
| **TIDAK DISARANKAN** | `textures/92067-box-turquoise...fortnite...png` & `pregos-e-parafusos... (2).png` | **Ganti Aset** | Risiko hak cipta IP PUBG, inkonsistensi gaya visual, dan nama file tidak valid Android. |
| **NON-PORTABLE (Buang / Tulis Ulang)** | `blink-game-tutorial.arproj` (`main.json`, scene hierarchy, 4 `composition_model`, 5 `defaultMaterial`) | **0% Portable** | Format ZIP+JSON proprietary Spark AR; tidak ada *importer* resmi ke Flutter, Unity, Kotlin, Lens Studio, atau Web. |
| **NON-PORTABLE** | Visual Patch Graph (31 patch root, 117 `components_model`) | **0% Portable** | Hanya berfungsi sebagai *spesifikasi referensi logika* untuk ditulis ulang menjadi kode terstruktur. |
| **NON-PORTABLE** | `scripts/script.js` & `scripts/tsconfig.json` | **0% Portable** | Bergantung pada modul runtime proprietary (`Scene`, `Patches`, `Diagnostics`), API usang v80, dan hanya berisi 27 baris. |
| **NON-PORTABLE** | 7 File Font `.ttf` internal `.arproj` (`Facebook Sans/Narrow/Hand/Stencil`) | **0% Portable (Lisensi)** | Font beridentitas `com.facebook.editor.fonts.*` adalah font proprietary Meta; wajib diganti font *open-source* (mis. Google Fonts: *Fredoka*, *Poppins*, *Plus Jakarta Sans*). |

---

## 4. Analisis & Rekomendasi Migrasi Tech Stack Modern (2025–2026)

### 4.1 Evaluasi Stack Lama vs Opsi Modern

Stack lama (**Spark AR JS subset ES5/ES6 + Proprietary Visual Patch Graph**) tidak memiliki tipe statis, tidak dapat di-unit-test, tidak mendukung Clean Architecture/MVVM, dan telah kehilangan seluruh runtime-nya. Berikut evaluasi objektif 6 opsi tech stack modern berbasis dokumentasi resmi primer:

#### 1. Flutter (Dart) + Flame Game Engine + MediaPipe Face Landmarker / Google ML Kit
- **Mekanisme Deteksi Kedipan:**
  - **Opsi A — Google ML Kit (`google_mlkit_face_detection`):** Memberikan `leftEyeOpenProbability` dan `rightEyeOpenProbability` (`0.0`–`1.0`) secara ringan dan terakselerasi *hardware* di Android/iOS. **Batasan resmi ML Kit:** klasifikasi mata terbuka hanya akurat pada wajah frontal (sudut Euler Y sekitar `-18°` hingga `+18°`) dan hanya mendukung mobile (Android/iOS).
  - **Opsi B — MediaPipe Face Landmarker:** Menghasilkan **478 landmark wajah 3D** dan **52 ARKit-compatible blendshapes**, termasuk **`eyeBlinkLeft` (indeks 9)** dan **`eyeBlinkRight` (indeks 10)** (`0.0`–`1.0`) secara akurat bahkan saat kepala sedikit menoleh, mendukung Android, iOS, dan Web.
- **Game Engine & Rendering:** **Flame** (`docs.flame-engine.org`), didukung resmi dalam *Flutter Casual Games Toolkit*, menyediakan *game loop* 60–120 FPS, *sprite animation*, *parallax background*, deteksi tabrakan *Hitbox/AABB*, audio SFX, dan integrasi mulus dengan widget Flutter (menu, HUD, pengaturan, dialog).
- **Kesesuaian Clean Code/MVVM/TDD:** **Sangat Tinggi.** Dart mendukung OOP & *null-safety* ketat; arsitektur MVVM/Bloc/Riverpod + *unit test* murni pada logika game & *blink state machine* berjalan tanpa emulator.

#### 2. Kotlin (Android Native) + CameraX + MediaPipe Face Landmarker / ML Kit + Jetpack Compose
- **Mekanisme Deteksi Kedipan:** **CameraX (`ImageAnalysis`)** menyalurkan frame kamera secara *zero-copy/backpressure-safe* ke **MediaPipe Face Landmarker Android SDK** (`com.google.mediapipe:tasks-vision`, mode `LIVE_STREAM`) atau **Google ML Kit Face Detection**.
- **Catatan Penting tentang ARCore:** Berdasarkan dokumentasi resmi Google ARCore & Unity AR Foundation, **ARCore Augmented Faces TIDAK mendukung facial blendshapes secara native** (hanya menyediakan 468-point 3D mesh dan 3 *region poses*: ujung hidung & dahi kiri/kanan). Oleh karena itu, untuk *blink detection* di Android Native, **MediaPipe Face Landmarker** (yang memiliki 52 blendshapes `eyeBlinkLeft`/`eyeBlinkRight`) atau **ML Kit** jauh lebih unggul daripada ARCore Augmented Faces!
- **Rendering & UI:** Jetpack Compose `Canvas` (atau `SurfaceView`/OpenGL untuk grafis lebih kompleks) + Kotlin Coroutines/Flow.
- **Kesesuaian Clean Code/MVVM/TDD:** **Sangat Tinggi** (standar industri Android: MVVM + `ViewModel` + `StateFlow` + JUnit5/MockK). Kelemahan utama: **hanya Android** (perlu Swift/ARKit terpisah untuk iOS).

#### 3. Unity (C#) + AR Foundation (ARKit/ARCore) / MediaPipe Unity Plugin
- **Mekanisme Deteksi Kedipan & Jebakan Cross-Platform AR Foundation:**
  - Di **iOS (ARKit)**, `ARFaceManager` mendukung `ARKitBlendShapeLocation` (`EyeBlinkLeft`, `EyeBlinkRight`) secara native dengan presisi tinggi.
  - Di **Android (ARCore)**, sesuai matriks dukungan resmi Unity AR Foundation, **`supportsBlendShapes` bernilai `false`**. Artinya, proyek Unity AR Foundation **TIDAK BISA** mendeteksi kedipan di Android menggunakan ARCore bawaan saja — Anda tetap harus mengintegrasikan plugin pihak ketiga seperti **MediaPipe Unity Plugin (`homuler/MediaPipeUnityPlugin`)** atau menghitung rasio bukaan mata (*Eye Aspect Ratio / EAR*) manual dari vertex mesh 468 titik.
- **Kelebihan & Kekurangan:** Sangat kuat jika proyek berkembang menjadi game AR 3D kompleks dengan fisika/shader kaya. Namun untuk game 2D *endless runner* sederhana seperti ini, ukuran APK/IPA Unity (30–60 MB+), waktu startup, lisensi runtime, dan kompleksitas integrasi MediaPipe Android tergolong **overkill** dibanding Flutter+Flame atau WebAR.

#### 4. WebAR (TypeScript) + `@mediapipe/tasks-vision` + HTML5 Canvas / PixiJS / Three.js
- **Mekanisme Deteksi Kedipan:** Paket npm resmi **`@mediapipe/tasks-vision`** menjalankan `FaceLandmarker` langsung di browser melalui WebAssembly + WebGL GPU delegate (`runningMode: "VIDEO"` atau `"LIVESTREAM"`), menghasilkan `eyeBlinkLeft` dan `eyeBlinkRight` secara *real-time* dari `navigator.mediaDevices.getUserMedia()`.
- **Rendering:** HTML5 Canvas 2D atau **PixiJS** (WebGL 2D super cepat untuk sprite & parallax); bisa naik ke **Three.js** bila butuh efek 3D wajah.
- **Kelebihan & Kekurangan:** Distribusi instan lewat link (mirip pengalaman klik filter IG/TikTok, *zero install*), lintas platform (Android Chrome, iOS Safari, Desktop), TypeScript sangat cocok untuk Clean Code/OOP/TDD (Vitest/Jest). Keterbatasan: bergantung performa browser mobile (khususnya Safari iOS untuk alokasi memori WebGL/WASM), izin kamera diminta setiap sesi baru di beberapa WebView sosial media (in-app browser IG/TikTok kadang membatasi akses kamera WebRTC).

#### 5. Rust (Bevy / Core Engine via UniFFI ke Kotlin/Swift/Flutter)
- **Evaluasi Realistis Ekosistem Mobile AR 2025–2026:**
  - **Bevy** mendukung iOS secara matang dan Android melalui `bevy_android` / `cargo-apk` atau embedded `SurfaceView`/`UIView` (mis. pola `bevy-in-app`). **Mozilla UniFFI** sangat efektif membangkitkan binding Kotlin & Swift otomatis dari *core crate* Rust.
  - **Mengapa Rust OVERKILL untuk proyek ini:** Ekosistem Rust **tidak memiliki SDK AR mobile maupun Face Landmarker *first-party*** (tidak ada crate resmi MediaPipe, ML Kit, ARKit, atau ARCore). Anda tetap harus menulis lapisan kamera + ML inferensi di Kotlin (CameraX+MediaPipe) dan Swift (AVFoundation+ARKit/MediaPipe), lalu menyalurkan data melintasi batas FFI ke Rust setiap frame. Untuk game 2D *endless runner* dengan <10 objek layar, biaya kompleksitas *toolchain* (NDK, Xcode, FFI marshalling, kurva belajar ECS) tidak sebanding dengan manfaat performanya.
  - **Kapan Rust Cocok:** Jika Anda membangun *proprietary cross-platform physics/simulation engine* berat, pemrosesan sinyal CV/DSP kustom berlatensi ultra-rendah (*custom ONNX/Candle/TFLite C++ bridge*), atau game 3D berskala besar yang berbagi *deterministic core* lintas Android, iOS, Desktop, dan WASM.

#### 6. Alternatif Social AR: Snap Lens Studio & TikTok Effect House
- **Snap Lens Studio (TypeScript/JavaScript):** Mendukung penuh **TypeScript** (OOP, *static typing*), menyediakan *Face Expressions* bawaan (`EyeBlinkLeft`, `EyeBlinkRight`) yang sangat akurat dan *zero-boilerplate*. Cocok jika tujuan utama tetap distribusi filter media sosial (Snapchat + Snap Camera Kit SDK untuk embed ke aplikasi pihak ketiga).
- **TikTok Effect House:** Berbasis *Visual Scripting* (node **Facial Movement Detection** / **Event Trigger: Detect Face Expression -> Blink**) + dukungan skrip JS/TS terbatas. Distribusi organik paling besar di Indonesia untuk konten video pendek viral, namun kembali membawa risiko **vendor lock-in** seperti kasus penutupan Meta Spark.

---

### 4.2 Matriks Perbandingan Komprehensif Tech Stack

| Kriteria | Flutter + Flame + MediaPipe/ML Kit | Kotlin Native + CameraX + MediaPipe | Unity (C#) + AR Foundation + MediaPipe | WebAR (TS) + MediaPipe Vision + PixiJS | Rust (Bevy / UniFFI) | Snap Lens Studio / TikTok Effect House |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **Performa 2D Mobile** | Sangat Baik (60–120 FPS Impeller/Skia) | Optimal Native (60–120 FPS) | Sangat Baik (overhead startup & size besar) | Baik (30–60 FPS, bergantung browser) | Optimal Native (tetapi overhead FFI kamera) | Optimal di dalam aplikasi host |
| **Akurasi Blink Tracking** | Sangat Tinggi (MediaPipe 52 blendshapes) / Baik (ML Kit frontal) | Sangat Tinggi (MediaPipe native SDK) | Tinggi di iOS (ARKit); **wajib plugin MediaPipe di Android** | Sangat Tinggi (`@mediapipe/tasks-vision` GPU) | Bergantung wrapper native (tidak ada SDK first-party) | Sangat Tinggi (bawaan platform) |
| **Cross-Platform (Android & iOS)** | **Ya (1 codebase)** | Tidak (Android saja) | Ya (1 codebase, config AR beda) | **Ya + Desktop (1 codebase)** | Parsial (tetap butuh host Kotlin + Swift) | Ya (via aplikasi Snapchat / TikTok) |
| **Ekosistem AR & Game 2D** | Sangat Baik (Flame + Casual Games Toolkit) | Baik (Jetpack Compose/Canvas) | Terbaik untuk 3D; berat untuk 2D sederhana | Sangat Baik (PixiJS, Three.js, Vite) | Berkembang untuk game; **minim untuk mobile AR** | Sangat Baik untuk filter AR; terbatas di luar platform |
| **Kurva Belajar** | Rendah–Sedang | Rendah (jika familiar Android) | Sedang–Tinggi | Rendah (TS/Web standar) | **Sangat Tinggi** (Rust + ECS + NDK + UniFFI) | Rendah–Sedang |
| **Kesesuaian Clean Code / MVVM / TDD** | **Sangat Tinggi** (Dart null-safe, MVVM/Bloc, unit test cepat) | **Sangat Tinggi** (MVVM, Coroutines, JUnit) | Tinggi (C# OOP, NUnit, perlu disiplin memisahkan MonoBehaviour) | **Sangat Tinggi** (TS strict, Vitest/Jest) | Tinggi (tipe ketat), namun integrasi UI/AR terpecah | Sedang (Lens Studio TS baik; Effect House minim TDD) |
| **Vendor Lock-in** | Rendah (Open-Source) | Rendah (Android resmi) | Sedang (Lisensi Unity) | **Sangat Rendah (Standar Web)** | Sangat Rendah (Open-Source) | **Sangat Tinggi** (risiko sama dengan Meta Spark) |
| **Estimasi Waktu Migrasi MVP** | **2–3 minggu** | **2–3 minggu** | 3–5 minggu | **1–2 minggu** | 6–10 minggu | **1–2 minggu** |

---

### 4.3 Rekomendasi Arsitektur Bersih & Strategi Migrasi

#### A. Arsitektur Target (Clean Architecture + MVVM + Pure Domain Game Engine)

Apa pun stack utama yang dipilih (Flutter/Dart, Kotlin, atau TypeScript), terapkan pemisahan tegas **4 lapisan** agar seluruh logika game dapat diuji 100% dengan **TDD** tanpa kamera fisik:

```text
┌──────────────────────────────────────────────────────────────────────┐
│ Presentation / UI Layer (MVVM View & ViewModel)                      │
│ - StartScreen, GameHUD (Live Score, High Score, Pause), GameOverView │
│ - CameraPreviewLayer + GameCanvas (Flame / Compose Canvas / PixiJS)  │
└───────────────────────────────┬──────────────────────────────────────┘
                                │ observes State / sends Actions
┌───────────────────────────────▼──────────────────────────────────────┐
│ Domain Layer (100% Pure Logic — Zero Framework/Camera Dependency)    │
│ - GameStateMachine (IDLE -> PLAYING -> PAUSED -> GAME_OVER)          │
│ - BlinkDetector (Hysteresis Threshold + Debounce/Cooldown + EAR)     │
│ - Physics & JumpController (gravitasi/kurva lompat, anti double-jump)│
│ - ObstacleSpawner (PRNG merata untuk semua N rintangan, scaling)     │
│ - CollisionEngine (AABB 2D akurat dengan hitbox padding adil)        │
│ - ScoreCalculator (tambah skor hanya saat obstacle terlewati aman)   │
└───────────────────────────────┬──────────────────────────────────────┘
                                │ implements Interfaces (DI / Port)
┌───────────────────────────────▼──────────────────────────────────────┐
│ Data / Platform Adapter Layer                                        │
│ - FaceTrackingAdapter (MediaPipe FaceLandmarker / ML Kit)            │
│ - ScoreStorageRepository (SharedPreferences / DataStore / localStorage)│
│ - AudioService (SFX jump, score, hit + BGM dengan mute toggle)       │
└──────────────────────────────────────────────────────────────────────┘
```

**Algoritma Deteksi Kedipan yang Tahan Derau (Menggantikan Patch `Blink` Spark AR):**
Gunakan **Hysteresis Schmitt Trigger + Cooldown** pada skor blendshape `blinkScore = (eyeBlinkLeft + eyeBlinkRight) / 2` (atau `1.0 - eyeOpenProbability` di ML Kit):
- **Threshold Tutup (`T_close = 0.55`):** Transisi `OPEN -> CLOSED` dan memicu *event* `OnBlinkTriggered` **tepat satu kali** (edge-triggered) jika `cooldownElapsed >= 250 ms` dan `gameState == PLAYING` dan `!player.isJumping`.
- **Threshold Buka (`T_open = 0.30`):** Hanya reset state kembali ke `OPEN` setelah `blinkScore < 0.30` agar getaran nilai di sekitar `0.50` tidak memicu lompatan ganda palsu (*debouncing*).

#### B. Rekomendasi Pilihan Berdasarkan Skenario Target

| Skenario Tujuan Produk | Rekomendasi Stack Utama | Alasan Strategis |
| :--- | :--- | :--- |
| **1. Game Mobile AR Standalone Cross-Platform (Android & iOS)** *(Rekomendasi Utama)* | **Flutter (Dart) + Flame Engine + MediaPipe Face Landmarker** (atau `google_mlkit_face_detection` untuk MVP super cepat) | 1 basis kode untuk Android & iOS, ringan (~15–25 MB), bebas vendor lock-in, mendukung Clean Code/MVVM/TDD secara optimal, cocok untuk 2D game + kamera live background. |
| **2. Aplikasi Android Native Murni / Portofolio Android** | **Kotlin + CameraX + MediaPipe Face Landmarker + Jetpack Compose** | Integrasi kamera paling stabil di Android, kontrol penuh lifecycle/memori, standar industri MVVM Android modern, menghindari keterbatasan blendshape ARCore. |
| **3. Kampanye Viral / Demo Instan Tanpa Instalasi** | **WebAR (TypeScript) + `@mediapipe/tasks-vision` + PixiJS / Canvas 2D + Vite** | Waktu bangun tercepat (1–2 minggu), cukup bagikan link/QR, bisa langsung diuji di HP maupun laptop, cocok sebagai *companion prototype* sebelum merilis ke Play Store. |
| **4. Pengganti Langsung Filter Media Sosial** | **Snap Lens Studio (TypeScript)** *(prioritas kualitas kode)* atau **TikTok Effect House** *(prioritas jangkauan lokal)* | Tidak perlu membangun ulang distribusi pengguna, namun disarankan tetap memiliki versi WebAR/Flutter agar tidak kembali terdampak penutupan platform pihak ketiga. |

#### C. Roadmap Migrasi Bertahap (4 Fase — Estimasi 3–4 Minggu untuk Flutter + Flame)

1. **Fase 1 — Kurasi & Optimasi Aset + Kontrak Domain (Hari 1–3):**
   - Kompres ulang `Bg.png` dan `bersepeda-png-[1-3].png` ke **WebP/PNG optimal** (<150 KB total), tambahkan frame *pedaling* (2–4 frame roda berputar), dan ganti seluruh obstacle bermasalah (hapus peti PUBG dan file bernama non-ASCII; buat 4 obstacle bergaya kartun seragam dalam 1 *sprite atlas*).
   - Siapkan font *open-source* (mis. *Fredoka* / *Poppins*) dan aset audio SFX bebas royalti (lompat, skor, tabrakan).
   - Definisikan `GLOSSARY.md` dan ADR awal di `docs/adr/` (pilihan stack, kebijakan privasi on-device).
2. **Fase 2 — Pure Domain Engine Berbasis TDD (Hari 4–8):**
   - Implementasikan `GameStateMachine`, `BlinkDetector` (hysteresis + cooldown), `JumpController`, `ObstacleSpawner` (distribusi seragam semua rintangan + *difficulty scaling*), `CollisionEngine` (AABB akurat), dan `ScoreCalculator` (skor hanya naik setelah `obstacle.right < player.left` tanpa tabrakan).
   - Tulis *unit test* komprehensif untuk seluruh skenario termasuk regresi terhadap **BUG-01 s.d. BUG-05** (mis. tidak ada *phantom score*, tidak ada *double-blink cut*, restart langsung mereset posisi rintangan).
3. **Fase 3 — Integrasi Kamera, Face Landmarker, & Flame Renderer (Hari 9–15):**
   - Hubungkan feed kamera depan *real-time* di belakang kanvas Flame berlatar transparan (bagian langit transparan `Bg.png` menampakkan wajah pemain).
   - Integrasikan MediaPipe Face Landmarker (`eyeBlinkLeft`/`eyeBlinkRight`) pada *background isolate/thread* dengan *frame throttling* (mis. 30 FPS untuk inferensi ML sementara render game berjalan mulus di 60 FPS) guna menjaga suhu & baterai perangkat.
   - Tambahkan fallback kontrol sentuh (*tap-to-jump accessibility mode*) jika wajah tidak terdeteksi atau izin kamera ditolak.
4. **Fase 4 — Polish UI/UX, Kepatuhan Privasi, & Profiling Perangkat Nyata (Hari 16–21):**
   - Bangun layar lengkap: *Start Screen* + *Onboarding kalibrasi wajah* ("Kedipkan mata untuk melompat"), HUD *Live Score* + *High Score* lokal + tombol *Pause/Mute*, dan layar *Game Over* dengan 1-tap *Replay* yang bersih.
   - Lakukan *profiling* FPS, latensi kedipan (*blink-to-jump latency* target < 80 ms), konsumsi RAM/baterai di perangkat Android kelas menengah, serta verifikasi deklarasi privasi *on-device processing*.

---

## 5. Daftar Referensi Sumber Primer

### Sumber Internal Repositori
- `blink-game-tutorial.arproj` (`main.json`, `fonts`, `textures`, `materials`, `scene`, `manifest`, `exportConfig`, `patch_graphs_model`, `components_model`, `scripts_model`)
- `scripts/script.js` (baris 1–27)
- `scripts/tsconfig.json` (baris 1)
- `textures/*` (8 file PNG)
- `README.md`, `AGENTS.md`, `docs/agents/{domain.md, issue-tracker.md, triage-labels.md}`

### Sumber Eksternal Resmi (Terverifikasi)
1. **Meta Spark Platform Shutdown (27 Agustus 2024 / Efektif 14 Januari 2025):** Meta Official Update — [spark.meta.com](https://spark.meta.com/) (pengumuman penutupan Meta Spark Studio, Player, Hub, dan efek pihak ketiga efektif 14 Januari 2025).
2. **Google AI Edge — MediaPipe Face Landmarker (478 landmarks & 52 blendshapes `eyeBlinkLeft`/`eyeBlinkRight`):** [ai.google.dev/edge/mediapipe/solutions/vision/face_landmarker](https://ai.google.dev/edge/mediapipe/solutions/vision/face_landmarker) dan definisi blendshape resmi di [github.com/google-ai-edge/mediapipe (`face_blendshapes_graph.cc`)](https://github.com/google-ai-edge/mediapipe/blob/master/mediapipe/tasks/cc/vision/face_landmarker/face_blendshapes_graph.cc).
3. **MediaPipe Tasks Vision (Web / TypeScript):** [@mediapipe/tasks-vision (npm)](https://www.npmjs.com/package/@mediapipe/tasks-vision).
4. **Google ML Kit — Face Detection & Eye Open Probability:** [developers.google.com/ml-kit/vision/face-detection](https://developers.google.com/ml-kit/vision/face-detection) dan [Face Detection Concepts](https://developers.google.com/ml-kit/vision/face-detection/face-detection-concepts).
5. **Flutter Casual Games Toolkit & Flame Engine:** [flutter.dev/games](https://flutter.dev/games) dan [docs.flame-engine.org](https://docs.flame-engine.org/).
6. **Android CameraX & Jetpack Compose:** [developer.android.com/media/camera/camerax](https://developer.android.com/media/camera/camerax) dan [github.com/google/jetpack-camera-app](https://github.com/google/jetpack-camera-app).
7. **Unity AR Foundation — Face Tracking & Platform Support (ARKit Blendshapes vs ARCore):** [docs.unity3d.com — AR Foundation Face Tracking](https://docs.unity3d.com/Packages/com.unity.xr.arfoundation@latest/manual/features/face-tracking/index.html), [Platform Support](https://docs.unity3d.com/Packages/com.unity.xr.arfoundation@latest/manual/features/face-tracking/platform-support.html), dan [ARKit Face Tracking](https://docs.unity3d.com/Packages/com.unity.xr.arkit@latest/manual/face-tracking.html).
8. **Snap Lens Studio (TypeScript & Face Expressions) & TikTok Effect House:** [docs.lensstudio.com](https://docs.lensstudio.com/) dan [effecthouse.tiktok.com/learn](https://effecthouse.tiktok.com/learn/).
9. **Rust Mobile (Bevy & Mozilla UniFFI):** [bevyengine.org](https://bevyengine.org/) dan [github.com/mozilla/uniffi-rs](https://github.com/mozilla/uniffi-rs).
