import 'obstacle_type.dart';

/// Kotak pembatas 2D murni (pure Dart) untuk perhitungan tabrakan AABB.
class HitboxRect {
  const HitboxRect({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final double left;
  final double top;
  final double right;
  final double bottom;

  /// Mengembalikan `true` jika dua kotak AABB saling beririsan.
  bool overlaps(HitboxRect other) {
    return left < other.right &&
        right > other.left &&
        top < other.bottom &&
        bottom > other.top;
  }
}

/// Entitas rintangan yang bergerak dari kanan ke kiri di atas jalur tanah.
class ObstacleEntity {
  const ObstacleEntity({
    required this.id,
    required this.type,
    required this.x,
    required this.groundY,
    this.isScored = false,
  });

  final int id;
  final ObstacleType type;

  /// Posisi horizontal tepi kiri rintangan di dunia virtual.
  final double x;

  /// Koordinat garis tanah tempat dasar rintangan berpijak.
  final double groundY;

  /// Menandai apakah rintangan ini sudah dihitung ke dalam skor pemain.
  final bool isScored;

  double get width => type.width;
  double get height => type.height;
  double get topY => groundY - height;
  double get rightX => x + width;

  /// Menghitung kotak hitbox dengan margin toleransi agar tabrakan terasa adil.
  HitboxRect toHitbox({double insetRatio = 0.15}) {
    final double insetX = width * insetRatio;
    final double insetY = height * insetRatio;
    return HitboxRect(
      left: x + insetX,
      top: topY + insetY,
      right: rightX - insetX,
      bottom: groundY - (insetY * 0.3),
    );
  }

  ObstacleEntity copyWith({
    double? x,
    bool? isScored,
  }) {
    return ObstacleEntity(
      id: id,
      type: type,
      x: x ?? this.x,
      groundY: groundY,
      isScored: isScored ?? this.isScored,
    );
  }
}
