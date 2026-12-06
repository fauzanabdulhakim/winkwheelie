# Issue tracker: GitHub

Isu dan spesifikasi untuk repo ini dikelola sebagai GitHub Issues. Gunakan `gh` CLI untuk semua operasi.

## Konvensi

- **Membuat isu**: `gh issue create --title "..." --body "..."`. Gunakan heredoc untuk isi multi-baris.
- **Membaca isu**: `gh issue view <number> --json number,title,body,labels,comments`.
- **Melihat daftar isu**: `gh issue list --state open --json number,title,body,labels,comments --jq '[.[] | {number, title, body, labels: [.labels[].name], comments: [.comments[].body]}]'` dengan filter `--label` dan `--state` yang sesuai.
- **Menjadikan isu sebagai sub-isu dari induk**: `gh issue create --parent <parent> ...`, atau `gh issue edit <parent> --add-sub-issue <child>` setelahnya (`gh` 2.94+). Untuk versi `gh` lebih lama: `gh api --method POST repos/<owner>/<repo>/issues/<parent>/sub_issues -F sub_issue_id=<child-db-id>` (database id, seperti pada bagian **Blocking** di bawah). Jika sub-issue tidak tersedia, tulis `Part of #<parent>` di bagian paling atas isi isu anak.
- **Blocking**: Gunakan **native issue dependencies** bawaan GitHub sebagai representasi kanonis yang terlihat di UI. Tambahkan relasi dengan `gh issue create --blocked-by <n>,<n> ...` atau `gh issue edit <child> --add-blocked-by <blocker>` (`gh` 2.94+). Untuk versi `gh` lebih lama: `gh api --method POST repos/<owner>/<repo>/issues/<child>/dependencies/blocked_by -F issue_id=<blocker-db-id>`, dengan `<blocker-db-id>` adalah **database id** numerik dari blocker (`gh api repos/<owner>/<repo>/issues/<n> --jq .id`, _bukan_ `#number` atau `node_id`). Jika dependencies tidak tersedia, gunakan baris `Blocked by: #<n>, #<n>` di bagian paling atas isi isu anak. Tiket dianggap tidak terblokir ketika semua blocker sudah ditutup (`closed`).
- **Menghitung blocker yang masih terbuka**: `gh api repos/<owner>/<repo>/issues/<n> --jq .issue_dependencies_summary.blocked_by` (hanya blocker terbuka; `0` berarti siap dikerjakan). `gh issue view <n> --json blockedBy` juga menampilkan blocker yang sudah ditutup, jadi filter dengan: `--jq '[.blockedBy.nodes[] | select(.state == "OPEN")] | length'`.
- **Berkomentar di isu**: `gh issue comment <number> --body "..."`
- **Menambah / menghapus label**: `gh issue edit <number> --add-label "..."` / `--remove-label "..."`
- **Menutup isu**: kirim penjelasan terlebih dahulu lewat `gh issue comment <number> --body "..."`, lalu jalankan `gh issue close <number>`. Pada isu yang sudah ditutup, `gh issue close --comment` akan mengabaikan komentar dan tetap mengembalikan exit code 0.

Repo ditentukan dari `git remote -v`; `gh` mendeteksinya otomatis saat dijalankan di dalam direktori clone.

Buat isu hanya di repo milik pengguna sendiri. Jangan pernah membuat isu di `mattpocock/skills` (repo asal skill ini) kecuali milik pengguna. Di repo fork, `gh` bisa mengarah ke upstream secara default, jadi sebelum `gh issue create` pertama dalam satu sesi, cek target dengan `gh repo view --json nameWithOwner` dan konfirmasi ke pengguna jika bukan repo miliknya.

## Pull requests as a triage surface

**PRs as a request surface: no.** _(Ubah ke `yes` jika repo ini memperlakukan PR eksternal sebagai feature request; `/triage` membaca flag ini.)_

Jika diatur ke `yes`, PR menggunakan label dan status yang sama dengan isu, memakai padanan `gh pr`:

- **Membaca PR**: `gh pr view <number>`, lalu `gh pr view <number> --comments` (di luar TTY, `--comments` hanya menampilkan komentar tanpa body), dan `gh pr diff <number>` untuk diff.
- **Melihat daftar PR eksternal untuk triage**: `gh api --paginate 'repos/{owner}/{repo}/pulls?state=open' --jq '.[] | select(.author_association | IN("OWNER","MEMBER","COLLABORATOR") | not) | {number, title, author: .user.login, author_association, labels: [.labels[].name]}'`.
- **Komentar / label / tutup**: `gh pr comment`, `gh pr edit --add-label`/`--remove-label`, `gh pr close`.

GitHub berbagi satu ruang penomoran untuk isu dan PR, sehingga `#42` bisa merujuk ke salah satunya: periksa dengan `gh pr view 42` lalu fallback ke `gh issue view 42`.

## Saat skill meminta "publish to the issue tracker"

Buat GitHub issue baru.

## Saat skill meminta "fetch the relevant ticket"

Baca tiket sesuai konvensi **Membaca isu** di atas.

## Operasi wayfinding

Digunakan oleh `/wayfinder`. **Map** adalah satu isu induk dengan isu **child** sebagai tiket.

- **Map**: satu isu berlabel `wayfinder:map` yang memuat body Notes / Decisions-so-far / Fog. Buat dengan `gh issue create --label wayfinder:map`.
- **Child ticket**: isu yang ditautkan ke map sebagai GitHub sub-issue (lihat **Menjadikan isu sebagai sub-isu dari induk**). Jika sub-issue tidak aktif, tambahkan child ke task list di body map dan tulis `Part of #<map>` di bagian paling atas body child. Label: `wayfinder:<type>` (`research`/`prototype`/`grilling`/`task`). Saat diklaim, tiket di-assign ke pengembang yang mengerjakan.
- **Blocking**: lihat **Blocking** di bagian Konvensi.
- **Frontier query**: daftar child map yang masih terbuka (`gh issue list --state open`, dibatasi ke sub-issue / task list map), buang yang memiliki blocker terbuka (lihat **Menghitung blocker yang masih terbuka** atau isu terbuka di baris `Blocked by`) atau sudah memiliki assignee; urutan pertama pada map yang dipilih.
- **Claim**: `gh issue edit <n> --add-assignee @me` sebagai aksi tulis pertama di sesi.
- **Resolve**: jalankan `gh issue comment <n> --body "<jawaban>"`, lalu `gh issue close <n>`, kemudian tambahkan ringkasan konteks (inti + tautan) ke bagian Decisions-so-far di map.
