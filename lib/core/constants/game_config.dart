/// Konstanta konfigurasi fisika dan dunia virtual Wink Wheelie.
///
/// Dunia virtual memakai koordinat terstandarisasi agar simulasi fisika,
/// kecepatan, dan hitbox bersifat deterministik di seluruh ukuran layar.
abstract final class GameConfig {
  // Dimensi dunia virtual permainan (skala proporsional ke layar Flame)
  static const double worldWidth = 1000.0;
  static const double worldHeight = 600.0;
  static const double groundY = 516.0;

  // Dimensi dan posisi dasar Runner (rasio asli ~354x384 -> 0.92:1)
  static const double runnerX = 165.0;
  static const double runnerWidth = 112.0;
  static const double runnerHeight = 122.0;

  // Fisika lompatan (satuan unit dunia per detik)
  static const double gravity = 2900.0;
  static const double jumpVelocity = -1120.0;
  static const double jumpBufferDuration = 0.12;

  // Forgiveness hitbox (mengurangi kotak tabrakan agar terasa adil bagi pemain)
  static const double runnerHitboxInsetX = 24.0;
  static const double runnerHitboxInsetTop = 18.0;
  static const double runnerHitboxInsetBottom = 6.0;
  static const double obstacleHitboxInsetRatio = 0.15;

  // Kecepatan gulir dasar & offset kemunculan Wave
  static const double baseScrollSpeed = 420.0;
  static const double obstacleSpawnOffsetX = 90.0;

  // Batas maksimum delta time per frame untuk mencegah lompatan fisika saat lag
  static const double maxDeltaTime = 0.05;
}
