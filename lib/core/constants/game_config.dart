/// Konstanta konfigurasi fisika, dunia virtual, deteksi kedipan, dan kesulitan.
///
/// Dunia virtual memakai koordinat terstandarisasi agar simulasi fisika,
/// kecepatan, dan hitbox bersifat deterministik di seluruh ukuran layar.
abstract final class GameConfig {
  // Dimensi dunia virtual permainan (skala proporsional ke layar Flame)
  // Jalan aspal bg_road.png berada di worldY 400.6..600.0 (tengah vertikal = 500.3)
  static const double worldWidth = 1000.0;
  static const double worldHeight = 600.0;
  static const double groundY = 516.0;

  // Dimensi dan posisi dasar karakter pesepeda (rasio asli ~354x384 -> 0.92:1)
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

  // Kecepatan gulir dan penskalaan tingkat kesulitan (difficulty scaling)
  static const double baseScrollSpeed = 420.0;
  static const double maxScrollSpeed = 840.0;
  static const double speedIncrementPerScore = 14.0;

  // Jarak kemunculan antar-rintangan (dalam unit dunia)
  static const double minObstacleGap = 470.0;
  static const double maxObstacleGap = 720.0;
  static const double obstacleSpawnOffsetX = 90.0;

  // Konfigurasi default deteksi kedipan mata (MediaPipe blendshapes 0.0 - 1.0)
  static const double defaultBlinkSensitivity = 0.55;
  static const int defaultBlinkDebounceMs = 190;
  static const double minCloseThreshold = 0.30;
  static const double maxCloseThreshold = 0.68;
  static const double hysteresisGap = 0.14;

  // Batas maksimum delta time per frame untuk mencegah lompatan fisika saat lag
  static const double maxDeltaTime = 0.05;
}
