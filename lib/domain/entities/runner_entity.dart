import '../../core/constants/game_config.dart';
import 'obstacle_entity.dart';

/// Enam fase animasi sprite karakter pesepeda (4 siklus gowes + lompat + mendarat).
enum RunnerPose {
  pedal1,
  pedal2,
  pedal3,
  pedal4,
  jumping,
  landing,
}

/// Entitas karakter utama pesepeda beserta kondisi fisika vertikal dan fase animasinya.
class RunnerEntity {
  const RunnerEntity({
    required this.x,
    required this.bottomY,
    required this.velocityY,
    required this.isGrounded,
    required this.pedalElapsedSeconds,
    this.landingRemainingSeconds = 0.0,
  });

  /// Durasi pose mendarat (detik) saat roda kembali menyentuh aspal.
  static const double landingPoseDuration = 0.15;

  /// Durasi per frame dalam siklus gowes 4-frame pada kecepatan dasar.
  static const double pedalFrameDuration = 0.08;

  /// Membuat kondisi awal pesepeda menapak sempurna di garis tanah.
  factory RunnerEntity.initial() {
    return const RunnerEntity(
      x: GameConfig.runnerX,
      bottomY: GameConfig.groundY,
      velocityY: 0.0,
      isGrounded: true,
      pedalElapsedSeconds: 0.0,
      landingRemainingSeconds: 0.0,
    );
  }

  final double x;
  final double bottomY;
  final double velocityY;
  final bool isGrounded;
  final double pedalElapsedSeconds;
  final double landingRemainingSeconds;

  double get width => GameConfig.runnerWidth;
  double get height => GameConfig.runnerHeight;
  double get topY => bottomY - height;
  double get rightX => x + width;

  /// Menentukan pose sprite berdasarkan status lompat, mendarat, dan siklus gowes 4-frame.
  RunnerPose get pose {
    if (!isGrounded) {
      return RunnerPose.jumping;
    }
    if (landingRemainingSeconds > 0.0) {
      return RunnerPose.landing;
    }
    final int frame = (pedalElapsedSeconds / pedalFrameDuration).floor() % 4;
    return switch (frame) {
      0 => RunnerPose.pedal1,
      1 => RunnerPose.pedal2,
      2 => RunnerPose.pedal3,
      _ => RunnerPose.pedal4,
    };
  }

  /// Progres normalisasi (0.0 - 1.0) dari fase mendarat untuk animasi squash-and-stretch.
  double get landingProgress => landingRemainingSeconds <= 0.0
      ? 0.0
      : (landingRemainingSeconds / landingPoseDuration).clamp(0.0, 1.0);

  /// Menghitung hitbox karakter dengan inset agar tidak mudah tertabrak bagian kosong sprite.
  HitboxRect toHitbox() {
    return HitboxRect(
      left: x + GameConfig.runnerHitboxInsetX,
      top: topY + GameConfig.runnerHitboxInsetTop,
      right: rightX - GameConfig.runnerHitboxInsetX,
      bottom: bottomY - GameConfig.runnerHitboxInsetBottom,
    );
  }

  RunnerEntity copyWith({
    double? x,
    double? bottomY,
    double? velocityY,
    bool? isGrounded,
    double? pedalElapsedSeconds,
    double? landingRemainingSeconds,
  }) {
    return RunnerEntity(
      x: x ?? this.x,
      bottomY: bottomY ?? this.bottomY,
      velocityY: velocityY ?? this.velocityY,
      isGrounded: isGrounded ?? this.isGrounded,
      pedalElapsedSeconds: pedalElapsedSeconds ?? this.pedalElapsedSeconds,
      landingRemainingSeconds:
          landingRemainingSeconds ?? this.landingRemainingSeconds,
    );
  }
}
