import 'environment_state.dart';

/// Definisi satu Stage dalam progresi Run Wink Wheelie.
class StageDefinition {
  const StageDefinition({
    required this.number,
    required this.name,
    required this.subtitle,
    required this.unlockScoreThreshold,
    required this.dayPhase,
    required this.weather,
    required this.baseSpeed,
    required this.maxSpeed,
    required this.gravityScale,
    required this.scoreBonusMultiplier,
  });

  final int number;
  final String name;
  final String subtitle;

  /// Ambang skor minimal dalam satu Run untuk otomatis naik ke Stage ini.
  final int unlockScoreThreshold;

  /// Fase waktu langit utama pada Stage ini.
  final DayPhase dayPhase;

  /// Kondisi cuaca aktif yang memengaruhi atmosfer dan fisika pada Stage ini.
  final WeatherType weather;

  /// Kecepatan gulir dasar (unit dunia/detik) saat memasuki Stage ini.
  final double baseSpeed;

  /// Kecepatan gulir maksimum yang dapat dicapai pada Stage ini.
  final double maxSpeed;

  /// Pengali gravitasi (mis. `0.90` pada Senja Berangin memberi efek melayang lebih lama).
  final double gravityScale;

  /// Bonus pengali dasar untuk skor yang diraih pada Stage ini.
  final int scoreBonusMultiplier;
}

/// Katalog resmi 5 Stage berprogresi Wink Wheelie.
abstract final class StageCatalog {
  static const List<StageDefinition> stages = <StageDefinition>[
    StageDefinition(
      number: 1,
      name: 'Pagi Cerah',
      subtitle: 'Pengenalan lintasan, ramp, & baterai energi',
      unlockScoreThreshold: 0,
      dayPhase: DayPhase.morning,
      weather: WeatherType.clear,
      baseSpeed: 420.0,
      maxSpeed: 540.0,
      gravityScale: 1.0,
      scoreBonusMultiplier: 1,
    ),
    StageDefinition(
      number: 2,
      name: 'Siang Padat',
      subtitle: 'Ban menggelinding & peti rapuh mulai muncul',
      unlockScoreThreshold: 12,
      dayPhase: DayPhase.noon,
      weather: WeatherType.clear,
      baseSpeed: 495.0,
      maxSpeed: 640.0,
      gravityScale: 1.0,
      scoreBonusMultiplier: 1,
    ),
    StageDefinition(
      number: 3,
      name: 'Senja Berangin',
      subtitle: 'Drone udara hadir & angin memperpanjang lompatan',
      unlockScoreThreshold: 28,
      dayPhase: DayPhase.dusk,
      weather: WeatherType.windy,
      baseSpeed: 570.0,
      maxSpeed: 760.0,
      gravityScale: 0.90,
      scoreBonusMultiplier: 1,
    ),
    StageDefinition(
      number: 4,
      name: 'Malam Berkabut',
      subtitle: 'Hujan malam dengan lampu sorot & bonus skor ganda',
      unlockScoreThreshold: 48,
      dayPhase: DayPhase.night,
      weather: WeatherType.rain,
      baseSpeed: 650.0,
      maxSpeed: 890.0,
      gravityScale: 1.04,
      scoreBonusMultiplier: 2,
    ),
    StageDefinition(
      number: 5,
      name: 'Badai Pasir',
      subtitle: 'Tantangan puncak dengan seluruh variasi Wave rapat',
      unlockScoreThreshold: 72,
      dayPhase: DayPhase.afternoon,
      weather: WeatherType.sandstorm,
      baseSpeed: 730.0,
      maxSpeed: 1050.0,
      gravityScale: 1.08,
      scoreBonusMultiplier: 2,
    ),
  ];

  static int clampStageNumber(int stageNumber) =>
      stageNumber.clamp(1, stages.length);

  static StageDefinition byNumber(int stageNumber) {
    return stages[clampStageNumber(stageNumber) - 1];
  }

  /// Menentukan Stage tertinggi yang sah untuk [score] dengan batas bawah [minimumStage].
  static StageDefinition resolveForScore({
    required int score,
    int minimumStage = 1,
  }) {
    StageDefinition resolved = byNumber(minimumStage);
    for (final StageDefinition stage in stages) {
      if (stage.number >= minimumStage &&
          score >= stage.unlockScoreThreshold) {
        resolved = stage;
      }
    }
    return resolved;
  }
}
