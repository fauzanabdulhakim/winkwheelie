/// Status siklus hidup utama permainan Blink Runner AR.
enum GameStatus {
  /// Layar awal sebelum pemain memulai sesi.
  ready,

  /// Permainan sedang berjalan aktif.
  playing,

  /// Permainan dijeda sementara oleh pemain atau lifecycle aplikasi.
  paused,

  /// Karakter menabrak rintangan dan sesi berakhir.
  gameOver,
}
