import '../entities/player_profile.dart';

/// Kontrak deep module penyimpanan progresi & pengaturan lokal pemain.
abstract interface class PlayerProgressStore {
  Future<PlayerProfile> loadProfile();

  Future<PlayerProfile> updateSettings({
    bool? audioMuted,
    int? selectedStartingStage,
  });

  Future<ProgressCommitResult> commitRun(RunSummary summary);
}
