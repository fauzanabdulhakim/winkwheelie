# Domain Docs

Cara engineering skills membaca dokumentasi domain repo ini saat mengeksplorasi codebase.

## Sebelum eksplorasi, baca file berikut

- **`GLOSSARY.md`** di root repo, atau
- **`GLOSSARY-MAP.md`** di root repo jika ada: file ini menunjuk ke masing-masing `GLOSSARY.md` per konteks. Baca semua yang relevan dengan topik.
- **`docs/adr/`**: baca ADR yang menyentuh area yang akan dikerjakan. Pada repo multi-context, periksa juga `src/<context>/docs/adr/` untuk keputusan tingkat konteks.

Jika salah satu file tersebut belum ada, **lanjutkan tanpa pemberitahuan**. Jangan laporkan ketiadaannya dan jangan sarankan untuk membuatnya di awal. Skill `/domain-modeling` (dipanggil melalui `/grill-with-docs` dan `/improve-codebase-architecture`) akan membuatnya secara bertahap saat istilah atau keputusan arsitektur benar-benar ditetapkan.

## Struktur file

Repo single-context (yang digunakan repo ini):

```
/
├── GLOSSARY.md
├── docs/adr/
│   ├── 0001-event-sourced-orders.md
│   └── 0002-postgres-for-write-model.md
└── src/
```

Repo multi-context (ditandai keberadaan `GLOSSARY-MAP.md` di root):

```
/
├── GLOSSARY-MAP.md
├── docs/adr/                          ← keputusan tingkat sistem
└── src/
    ├── ordering/
    │   ├── GLOSSARY.md
    │   └── docs/adr/                  ← keputusan khusus konteks
    └── billing/
        ├── GLOSSARY.md
        └── docs/adr/
```

## Gunakan kosakata dari glosarium

Saat output Anda menamai konsep domain (pada judul isu, usulan refactor, hipotesis, nama tes), gunakan istilah sebagaimana didefinisikan di `GLOSSARY.md`. Jangan bergeser ke sinonim yang secara eksplisit dihindari glosarium.

Jika konsep yang dibutuhkan belum ada di glosarium, itu adalah sinyal: bisa jadi Anda sedang menciptakan istilah baru yang tidak dipakai proyek (pertimbangkan ulang) atau memang ada celah dokumentasi (catat untuk `/domain-modeling`).

## Tandai konflik ADR

Jika output Anda bertentangan dengan ADR yang sudah ada, tampilkan secara eksplisit daripada diam-diam menimpanya:

> _Bertentangan dengan ADR-0007 (event-sourced orders), tetapi layak dibuka kembali karena…_
