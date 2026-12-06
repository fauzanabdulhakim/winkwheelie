import 'obstacle_type.dart';

/// Spesifikasi satu objek di dalam sebuah Wave.
class WaveSpawnSpec {
  const WaveSpawnSpec({
    required this.type,
    this.offsetX = 0.0,
    this.altitudeOverride,
    this.speedMultiplierOverride,
  });

  final ObstacleType type;

  /// Jarak horizontal tambahan dari titik awal Wave (unit dunia).
  final double offsetX;

  /// Ketinggian khusus di atas tanah bila berbeda dari bawaan tipe objek.
  final double? altitudeOverride;

  /// Pengali kecepatan khusus bila berbeda dari bawaan tipe objek.
  final double? speedMultiplierOverride;
}

/// Sekelompok Obstacle, Ramp, dan/atau Collectible berirama untuk satu Stage.
class Wave {
  const Wave({
    required this.id,
    required this.minStage,
    required this.spawns,
    this.recoveryGap = 460.0,
  });

  final String id;

  /// Stage minimal agar Wave ini dapat muncul secara acak.
  final int minStage;

  final List<WaveSpawnSpec> spawns;

  /// Jarak pemulihan minimum setelah ujung Wave sebelum Wave berikutnya muncul.
  final double recoveryGap;

  /// Total rentang horizontal dari objek paling kiri ke paling kanan pada Wave ini.
  double get spanWidth {
    double maxEnd = 0.0;
    for (final WaveSpawnSpec spec in spawns) {
      final double end = spec.offsetX + spec.type.width;
      if (end > maxEnd) {
        maxEnd = end;
      }
    }
    return maxEnd;
  }
}

/// Katalog Wave berjenjang untuk Stage 1 hingga Stage 5.
abstract final class WaveCatalog {
  static const List<Wave> allWaves = <Wave>[
    // --- Stage 1: Obstacle dasar, Ramp pelontar, & Baterai Energi ---
    Wave(
      id: 's1_single_box',
      minStage: 1,
      recoveryGap: 470.0,
      spawns: <WaveSpawnSpec>[
        WaveSpawnSpec(type: ObstacleType.woodenBox),
      ],
    ),
    Wave(
      id: 's1_single_banana',
      minStage: 1,
      recoveryGap: 450.0,
      spawns: <WaveSpawnSpec>[
        WaveSpawnSpec(type: ObstacleType.banana),
      ],
    ),
    Wave(
      id: 's1_single_cone',
      minStage: 1,
      recoveryGap: 460.0,
      spawns: <WaveSpawnSpec>[
        WaveSpawnSpec(type: ObstacleType.trafficCone),
      ],
    ),
    Wave(
      id: 's1_single_spikes',
      minStage: 1,
      recoveryGap: 480.0,
      spawns: <WaveSpawnSpec>[
        WaveSpawnSpec(type: ObstacleType.roadSpikes),
      ],
    ),
    Wave(
      id: 's1_ramp_energy_arc',
      minStage: 1,
      recoveryGap: 520.0,
      spawns: <WaveSpawnSpec>[
        WaveSpawnSpec(type: ObstacleType.jumpRamp, offsetX: 0.0),
        WaveSpawnSpec(
          type: ObstacleType.energyBattery,
          offsetX: 165.0,
          altitudeOverride: 195.0,
        ),
        WaveSpawnSpec(type: ObstacleType.roadSpikes, offsetX: 205.0),
      ],
    ),
    Wave(
      id: 's1_hop_battery',
      minStage: 1,
      recoveryGap: 470.0,
      spawns: <WaveSpawnSpec>[
        WaveSpawnSpec(type: ObstacleType.banana, offsetX: 0.0),
        WaveSpawnSpec(
          type: ObstacleType.energyBattery,
          offsetX: 30.0,
          altitudeOverride: 155.0,
        ),
      ],
    ),

    // --- Stage 2: Ban Menggelinding & Peti Rapuh ---
    Wave(
      id: 's2_fragile_crate_smash',
      minStage: 2,
      recoveryGap: 470.0,
      spawns: <WaveSpawnSpec>[
        WaveSpawnSpec(type: ObstacleType.fragileCrate, offsetX: 0.0),
        WaveSpawnSpec(
          type: ObstacleType.energyBattery,
          offsetX: 170.0,
          altitudeOverride: 45.0,
        ),
      ],
    ),
    Wave(
      id: 's2_rolling_tire_rush',
      minStage: 2,
      recoveryGap: 510.0,
      spawns: <WaveSpawnSpec>[
        WaveSpawnSpec(type: ObstacleType.rollingTire, offsetX: 0.0),
      ],
    ),
    Wave(
      id: 's2_double_crate_dash',
      minStage: 2,
      recoveryGap: 530.0,
      spawns: <WaveSpawnSpec>[
        WaveSpawnSpec(type: ObstacleType.fragileCrate, offsetX: 0.0),
        WaveSpawnSpec(type: ObstacleType.fragileCrate, offsetX: 120.0),
      ],
    ),

    // --- Stage 3: Drone Udara & kombinasi jalur atas-bawah ---
    Wave(
      id: 's3_aerial_drone_low_pass',
      minStage: 3,
      recoveryGap: 460.0,
      spawns: <WaveSpawnSpec>[
        WaveSpawnSpec(type: ObstacleType.aerialDrone, offsetX: 0.0),
      ],
    ),
    Wave(
      id: 's3_drone_then_cone',
      minStage: 3,
      recoveryGap: 520.0,
      spawns: <WaveSpawnSpec>[
        WaveSpawnSpec(type: ObstacleType.aerialDrone, offsetX: 0.0),
        WaveSpawnSpec(type: ObstacleType.trafficCone, offsetX: 290.0),
      ],
    ),
    Wave(
      id: 's3_ramp_over_crate_and_spikes',
      minStage: 3,
      recoveryGap: 540.0,
      spawns: <WaveSpawnSpec>[
        WaveSpawnSpec(type: ObstacleType.jumpRamp, offsetX: 0.0),
        WaveSpawnSpec(type: ObstacleType.roadSpikes, offsetX: 160.0),
        WaveSpawnSpec(type: ObstacleType.fragileCrate, offsetX: 280.0),
        WaveSpawnSpec(
          type: ObstacleType.energyBattery,
          offsetX: 230.0,
          altitudeOverride: 210.0,
        ),
      ],
    ),

    // --- Stage 4 & 5: Wave cepat & kombinasi rapat ---
    Wave(
      id: 's4_tire_and_drone',
      minStage: 4,
      recoveryGap: 540.0,
      spawns: <WaveSpawnSpec>[
        WaveSpawnSpec(type: ObstacleType.rollingTire, offsetX: 0.0),
        WaveSpawnSpec(
          type: ObstacleType.aerialDrone,
          offsetX: 350.0,
          altitudeOverride: 138.0,
        ),
      ],
    ),
    Wave(
      id: 's5_sandstorm_gauntlet',
      minStage: 5,
      recoveryGap: 560.0,
      spawns: <WaveSpawnSpec>[
        WaveSpawnSpec(type: ObstacleType.fragileCrate, offsetX: 0.0),
        WaveSpawnSpec(
          type: ObstacleType.energyBattery,
          offsetX: 155.0,
          altitudeOverride: 165.0,
        ),
        WaveSpawnSpec(type: ObstacleType.roadSpikes, offsetX: 250.0),
        WaveSpawnSpec(
          type: ObstacleType.aerialDrone,
          offsetX: 520.0,
          altitudeOverride: 136.0,
        ),
      ],
    ),
  ];

  /// Mengembalikan daftar Wave yang sah untuk [stageNumber].
  static List<Wave> forStage(int stageNumber) {
    return allWaves
        .where((Wave wave) => wave.minStage <= stageNumber)
        .toList(growable: false);
  }
}
