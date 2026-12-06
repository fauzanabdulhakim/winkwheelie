import 'dart:math';

import 'stage_definition.dart';

/// Progres satu Mission mini bagi pemain.
class MissionProgress {
  const MissionProgress({
    required this.id,
    required this.title,
    required this.description,
    required this.current,
    required this.target,
  });

  final String id;
  final String title;
  final String description;
  final int current;
  final int target;

  bool get isCompleted => current >= target;
  double get ratio => target <= 0 ? 1.0 : (current / target).clamp(0.0, 1.0);
}

/// Ringkasan hasil satu Run untuk dikomit ke [PlayerProgressStore].
class RunSummary {
  const RunSummary({
    required this.score,
    required this.highestStageReached,
    required this.cratesSmashed,
    required this.nearMissCount,
    required this.collectiblesPicked,
  });

  final int score;
  final int highestStageReached;
  final int cratesSmashed;
  final int nearMissCount;
  final int collectiblesPicked;
}

/// Rekaman progresi & pengaturan lokal pemain (Player Profile).
class PlayerProfile {
  const PlayerProfile({
    this.highScore = 0,
    this.highestUnlockedStage = 1,
    this.selectedStartingStage = 1,
    this.totalCratesSmashed = 0,
    this.totalNearMisses = 0,
    this.totalCollectiblesPicked = 0,
    this.audioMuted = false,
  });

  final int highScore;
  final int highestUnlockedStage;
  final int selectedStartingStage;
  final int totalCratesSmashed;
  final int totalNearMisses;
  final int totalCollectiblesPicked;
  final bool audioMuted;

  /// Tiga Mission mini aktif yang dihitung langsung dari progresi Player Profile.
  List<MissionProgress> get missions => <MissionProgress>[
        MissionProgress(
          id: 'smash_crates',
          title: 'Hancurkan 5 Peti Rapuh',
          description: 'Gunakan Skill Wheelie Dash untuk menembus Peti Rapuh.',
          current: min(totalCratesSmashed, 5),
          target: 5,
        ),
        MissionProgress(
          id: 'near_miss_master',
          title: 'Raih 8 Near-Miss',
          description: 'Lompat tipis melewati Obstacle tanpa bertabrakan.',
          current: min(totalNearMisses, 8),
          target: 8,
        ),
        MissionProgress(
          id: 'reach_stage_3',
          title: 'Capai Stage 3: Senja Berangin',
          description: 'Kumpulkan skor 28 dalam satu Run untuk membuka Stage 3.',
          current: min(highestUnlockedStage, 3),
          target: 3,
        ),
      ];

  /// Menggabungkan hasil satu [RunSummary] menjadi profil terbaru secara murni.
  ProgressCommitResult applyRunSummary(RunSummary summary) {
    final Set<String> completedBefore = missions
        .where((MissionProgress m) => m.isCompleted)
        .map((MissionProgress m) => m.id)
        .toSet();

    final bool isNewHighScore = summary.score > highScore;
    final int nextHighScore = max(highScore, summary.score);
    final int nextUnlocked = max(
      highestUnlockedStage,
      StageCatalog.clampStageNumber(summary.highestStageReached),
    );
    final int? newlyUnlocked =
        nextUnlocked > highestUnlockedStage ? nextUnlocked : null;

    final PlayerProfile updated = copyWith(
      highScore: nextHighScore,
      highestUnlockedStage: nextUnlocked,
      totalCratesSmashed: totalCratesSmashed + max(0, summary.cratesSmashed),
      totalNearMisses: totalNearMisses + max(0, summary.nearMissCount),
      totalCollectiblesPicked:
          totalCollectiblesPicked + max(0, summary.collectiblesPicked),
    );

    final List<MissionProgress> newlyCompleted = updated.missions
        .where(
          (MissionProgress m) =>
              m.isCompleted && !completedBefore.contains(m.id),
        )
        .toList(growable: false);

    return ProgressCommitResult(
      profile: updated,
      isNewHighScore: isNewHighScore,
      newlyUnlockedStage: newlyUnlocked,
      newlyCompletedMissions: newlyCompleted,
    );
  }

  PlayerProfile copyWith({
    int? highScore,
    int? highestUnlockedStage,
    int? selectedStartingStage,
    int? totalCratesSmashed,
    int? totalNearMisses,
    int? totalCollectiblesPicked,
    bool? audioMuted,
  }) {
    final int unlocked = StageCatalog.clampStageNumber(
      highestUnlockedStage ?? this.highestUnlockedStage,
    );
    final int selected =
        (selectedStartingStage ?? this.selectedStartingStage).clamp(1, unlocked);

    return PlayerProfile(
      highScore: highScore ?? this.highScore,
      highestUnlockedStage: unlocked,
      selectedStartingStage: selected,
      totalCratesSmashed: totalCratesSmashed ?? this.totalCratesSmashed,
      totalNearMisses: totalNearMisses ?? this.totalNearMisses,
      totalCollectiblesPicked:
          totalCollectiblesPicked ?? this.totalCollectiblesPicked,
      audioMuted: audioMuted ?? this.audioMuted,
    );
  }
}

/// Hasil penggabungan satu Run ke penyimpanan progresi.
class ProgressCommitResult {
  const ProgressCommitResult({
    required this.profile,
    required this.isNewHighScore,
    this.newlyUnlockedStage,
    this.newlyCompletedMissions = const <MissionProgress>[],
  });

  final PlayerProfile profile;
  final bool isNewHighScore;
  final int? newlyUnlockedStage;
  final List<MissionProgress> newlyCompletedMissions;
}
