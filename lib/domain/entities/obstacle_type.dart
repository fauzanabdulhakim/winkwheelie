/// Kategori perilaku fisik objek di lintasan.
enum ObstacleKind {
  /// Obstacle standar yang mengakhiri Run saat tertabrak (kecuali saat Dash/Shield/Invulnerable).
  solid,

  /// Obstacle rapuh yang fatal bila ditabrak biasa, tetapi hancur dan memberi bonus saat Wheelie Dash.
  destructible,

  /// Ramp pelontar yang melempar Runner tinggi ke udara tanpa melukai.
  ramp,

  /// Collectible yang dapat diambil untuk mengurangi cooldown Skill dan menambah skor.
  collectible,
}

/// Jenis objek lintasan (Obstacle, Ramp, dan Collectible) murni di lapisan domain tanpa path aset UI.
enum ObstacleType {
  woodenBox(
    displayName: 'Peti Kayu',
    kind: ObstacleKind.solid,
    width: 82.0,
    height: 82.0,
  ),
  banana(
    displayName: 'Kulit Pisang',
    kind: ObstacleKind.solid,
    width: 94.0,
    height: 48.0,
  ),
  trafficCone(
    displayName: 'Kerucut Jalan',
    kind: ObstacleKind.solid,
    width: 78.0,
    height: 86.0,
  ),
  roadSpikes(
    displayName: 'Paku Jalanan',
    kind: ObstacleKind.solid,
    width: 96.0,
    height: 70.0,
  ),
  aerialDrone(
    displayName: 'Drone Udara',
    kind: ObstacleKind.solid,
    width: 86.0,
    height: 56.0,
    defaultAltitude: 132.0,
    speedMultiplier: 1.08,
    hitboxInsetRatio: 0.16,
  ),
  rollingTire(
    displayName: 'Ban Menggelinding',
    kind: ObstacleKind.solid,
    width: 74.0,
    height: 74.0,
    speedMultiplier: 1.28,
    hitboxInsetRatio: 0.16,
  ),
  fragileCrate(
    displayName: 'Peti Rapuh',
    kind: ObstacleKind.destructible,
    width: 84.0,
    height: 84.0,
    hitboxInsetRatio: 0.12,
  ),
  jumpRamp(
    displayName: 'Ramp Loncatan',
    kind: ObstacleKind.ramp,
    width: 104.0,
    height: 46.0,
    hitboxInsetRatio: 0.08,
  ),
  energyBattery(
    displayName: 'Baterai Energi',
    kind: ObstacleKind.collectible,
    width: 54.0,
    height: 54.0,
    defaultAltitude: 120.0,
    hitboxInsetRatio: 0.05,
  );

  const ObstacleType({
    required this.displayName,
    required this.kind,
    required this.width,
    required this.height,
    this.defaultAltitude = 0.0,
    this.speedMultiplier = 1.0,
    this.hitboxInsetRatio = 0.15,
  });

  final String displayName;
  final ObstacleKind kind;
  final double width;
  final double height;
  final double defaultAltitude;
  final double speedMultiplier;
  final double hitboxInsetRatio;

  bool get isDangerous =>
      kind == ObstacleKind.solid || kind == ObstacleKind.destructible;

  bool get isDestructible => kind == ObstacleKind.destructible;
  bool get isRamp => kind == ObstacleKind.ramp;
  bool get isCollectible => kind == ObstacleKind.collectible;
}
