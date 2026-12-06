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

/// Entitas Runner (pesepeda) beserta kondisi fisika vertikal, pose animasi, dan status buff.
class RunnerEntity {
  const RunnerEntity({
    required this.x,
    required this.bottomY,
    required this.velocityY,
    required this.isGrounded,
    required this.pedalElapsedSeconds,
    this.landingRemainingSeconds = 0.0,
    this.width = GameConfig.runnerWidth,
    this.height = GameConfig.runnerHeight,
    this.isDashing = false,
    this.hasShield = false,
    this.isInvulnerable = false,
  });

  /// Durasi pose mendarat (detik) saat roda kembali menyentuh aspal.
  static const double landingPoseDuration = 0.15;

  /// Durasi per frame dalam siklus gowes 4-frame pada kecepatan dasar.
  static const double pedalFrameDuration = 0.08;

  /// Membuat kondisi awal Runner menapak sempurna di garis tanah.
  factory RunnerEntity.initial({
    double x = GameConfig.runnerX,
    double groundY = GameConfig.groundY,
    double width = GameConfig.runnerWidth,
    double height = GameConfig.runnerHeight,
  }) {
    return RunnerEntity(
      x: x,
      bottomY: groundY,
      velocityY: 0.0,
      isGrounded: true,
      pedalElapsedSeconds: 0.0,
      landingRemainingSeconds: 0.0,
      width: width,
      height: height,
    );
  }

  final double x;
  final double bottomY;
  final double velocityY;
  final bool isGrounded;
  final double pedalElapsedSeconds;
  final double landingRemainingSeconds;
  final double width;
  final double height;
  final bool isDashing;
  final bool hasShield;
  final bool isInvulnerable;

  double get topY => bottomY - height;
  double get rightX => x + width;
  double get centerX => x + (width * 0.5);
  double get centerY => topY + (height * 0.5);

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

  /// Menghitung hitbox Runner dengan inset agar tidak mudah tertabrak bagian kosong sprite.
  HitboxRect toHitbox({
    double insetX = GameConfig.runnerHitboxInsetX,
    double insetTop = GameConfig.runnerHitboxInsetTop,
    double insetBottom = GameConfig.runnerHitboxInsetBottom,
  }) {
    return HitboxRect(
      left: x + insetX,
      top: topY + insetTop,
      right: rightX - insetX,
      bottom: bottomY - insetBottom,
    );
  }

  RunnerEntity copyWith({
    double? x,
    double? bottomY,
    double? velocityY,
    bool? isGrounded,
    double? pedalElapsedSeconds,
    double? landingRemainingSeconds,
    bool? isDashing,
    bool? hasShield,
    bool? isInvulnerable,
  }) {
    return RunnerEntity(
      x: x ?? this.x,
      bottomY: bottomY ?? this.bottomY,
      velocityY: velocityY ?? this.velocityY,
      isGrounded: isGrounded ?? this.isGrounded,
      pedalElapsedSeconds: pedalElapsedSeconds ?? this.pedalElapsedSeconds,
      landingRemainingSeconds:
          landingRemainingSeconds ?? this.landingRemainingSeconds,
      width: width,
      height: height,
      isDashing: isDashing ?? this.isDashing,
      hasShield: hasShield ?? this.hasShield,
      isInvulnerable: isInvulnerable ?? this.isInvulnerable,
    );
  }
}
