import 'obstacle_type.dart';

/// Kotak pembatas 2D murni (pure Dart) untuk perhitungan tabrakan AABB dan Near-Miss.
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

  /// Menghitung jarak tepi terdekat (0 bila saling beririsan) terhadap kotak lain.
  double edgeDistanceTo(HitboxRect other) {
    final double dx = right < other.left
        ? other.left - right
        : (other.right < left ? left - other.right : 0.0);
    final double dy = bottom < other.top
        ? other.top - bottom
        : (other.bottom < top ? top - other.bottom : 0.0);
    if (dx == 0.0) {
      return dy;
    }
    if (dy == 0.0) {
      return dx;
    }
    return dx > dy ? dx : dy;
  }
}

/// Entitas objek lintasan (Obstacle, Ramp, atau Collectible) di ruang dunia virtual.
class ObstacleEntity {
  const ObstacleEntity({
    required this.id,
    required this.type,
    required this.x,
    required this.groundY,
    double? altitude,
    double? speedMultiplier,
    this.isResolved = false,
    this.isConsumed = false,
    this.nearMissCandidate = false,
  })  : altitude = altitude ?? 0.0,
        speedMultiplier = speedMultiplier ?? 1.0;

  /// Membuat entitas baru dengan ketinggian & pengali kecepatan bawaan dari [type].
  factory ObstacleEntity.fromType({
    required int id,
    required ObstacleType type,
    required double x,
    required double groundY,
    double? altitudeOverride,
    double? speedMultiplierOverride,
  }) {
    return ObstacleEntity(
      id: id,
      type: type,
      x: x,
      groundY: groundY,
      altitude: altitudeOverride ?? type.defaultAltitude,
      speedMultiplier: speedMultiplierOverride ?? type.speedMultiplier,
    );
  }

  final int id;
  final ObstacleType type;
  final double x;
  final double groundY;
  final double altitude;
  final double speedMultiplier;

  /// Menandai apakah interaksi objek ini (skor lolos, Ramp terpicu, atau Shield) sudah diselesaikan.
  final bool isResolved;

  /// Menandai apakah objek telah terambil/hancur sehingga siap dihapus dari lintasan.
  final bool isConsumed;

  /// Menandai apakah Runner sempat melintas sangat tipis di udara (kandidat Near-Miss).
  final bool nearMissCandidate;

  double get width => type.width;
  double get height => type.height;
  double get bottomY => groundY - altitude;
  double get topY => bottomY - height;
  double get rightX => x + width;
  double get centerX => x + (width * 0.5);
  double get centerY => topY + (height * 0.5);

  /// Menghitung kotak hitbox dengan margin toleransi sesuai tipe objek.
  HitboxRect toHitbox({double? insetRatio}) {
    final double ratio = insetRatio ?? type.hitboxInsetRatio;
    final double insetX = width * ratio;
    final double insetY = height * ratio;
    return HitboxRect(
      left: x + insetX,
      top: topY + insetY,
      right: rightX - insetX,
      bottom: bottomY - (insetY * 0.3),
    );
  }

  ObstacleEntity copyWith({
    double? x,
    double? altitude,
    double? speedMultiplier,
    bool? isResolved,
    bool? isConsumed,
    bool? nearMissCandidate,
  }) {
    return ObstacleEntity(
      id: id,
      type: type,
      x: x ?? this.x,
      groundY: groundY,
      altitude: altitude ?? this.altitude,
      speedMultiplier: speedMultiplier ?? this.speedMultiplier,
      isResolved: isResolved ?? this.isResolved,
      isConsumed: isConsumed ?? this.isConsumed,
      nearMissCandidate: nearMissCandidate ?? this.nearMissCandidate,
    );
  }
}
