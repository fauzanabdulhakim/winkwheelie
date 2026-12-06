# Wink Wheelie

Game mobile *endless runner* sepeda 2D berbasis ketuk layar (*tap-to-play*), tempat pemain melompat, mengaktifkan Skill, menyelesaikan Mission, dan menempuh progresi Stage secara offline.

## Language

### Sesi & Progresi

**Run**:
Satu sesi permainan penuh sejak Runner mulai melaju hingga tabrakan fatal mengakhiri permainan.
_Avoid_: Match, session, game loop

**Stage**:
Tingkat tantangan berurutan dalam sebuah Run yang menetapkan tema waktu, cuaca aktif, kecepatan dasar, dan kelompok Wave.
_Avoid_: Level, biome, world, chapter

**Mission**:
Target tantangan terukur bagi pemain (baik dalam satu Run maupun kumulatif) yang mencatat kemajuan dan ditampilkan melalui menu Misi Aktif.
_Avoid_: Quest, task, achievement

**Player Profile**:
Rekaman progresi lokal milik pemain yang mencakup skor tertinggi, Stage yang sudah terbuka, Stage awal pilihan, progres Mission, dan status audio.
_Avoid_: Save file, user account, settings cache

### Aktor & Objek Lintasan

**Runner**:
Karakter pesepeda yang dikendalikan pemain di lintasan, lengkap dengan posisi vertikal, pose gerak, dan status buff aktif.
_Avoid_: Player, bike, cyclist

**Obstacle**:
Bahaya fisik di lintasan (statis di tanah, melayang di udara, bergerak, atau rapuh) yang harus dihindari, dilompati, atau dihancurkan oleh Runner.
_Avoid_: Hazard, enemy, barrier

**Wave**:
Sekelompok Obstacle, Ramp, dan/atau Collectible yang disusun dalam pola jarak serta irama tertentu dan diturunkan bersama pada suatu Stage.
_Avoid_: Pattern, formation, spawn group

**Ramp**:
Objek pelontar di permukaan lintasan yang melempar Runner lebih tinggi dari lompatan biasa untuk menjangkau jalur atas atau menghindari rangkaian Obstacle.
_Avoid_: Jump pad, spring, launcher

**Collectible**:
Objek bermanfaat di lintasan (seperti Baterai Energi) yang dapat diambil Runner untuk mempercepat pemulihan Skill atau menambah skor.
_Avoid_: Pickup, item, loot

### Mekanik Skill & Penilaian

**Skill**:
Kemampuan aktif milik Runner dengan durasi efek dan waktu jeda (cooldown), yaitu Double Jump, Wheelie Dash, dan Energy Shield.
_Avoid_: Power-up, ability, spell

**Near-Miss**:
Keberhasilan Runner melompat tipis melewati sebuah Obstacle di udara tanpa bertabrakan, yang memberi tambahan skor dan mempercepat pemulihan Skill.
_Avoid_: Close call, graze

**Combo**:
Rangkaian keberhasilan beruntun (melewati Obstacle, Near-Miss, menghancurkan Peti Rapuh, atau mengambil Collectible) yang meningkatkan pengali skor selama tidak terputus.
_Avoid_: Streak, multiplier chain
