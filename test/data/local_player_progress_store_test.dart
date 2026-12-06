import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wink_wheelie/data/repositories/local_player_progress_store.dart';
import 'package:wink_wheelie/domain/entities/player_profile.dart';

void main() {
  group('LocalPlayerProgressStore (local-substitutable SharedPreferences)', () {
    test('memigrasi data legacy v1 secara mulus tanpa kehilangan rekor lama',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'wink_wheelie_high_score': 24,
        'wink_wheelie_audio_muted': true,
      });

      final LocalPlayerProgressStore store = LocalPlayerProgressStore();
      final PlayerProfile profile = await store.loadProfile();

      expect(profile.highScore, 24);
      expect(profile.audioMuted, isTrue);
      expect(profile.highestUnlockedStage, 1);
      expect(profile.selectedStartingStage, 1);
    });

    test('commitRun membuka Stage baru, menyelesaikan Mission, dan bertahan lintas reload',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final LocalPlayerProgressStore store = LocalPlayerProgressStore();

      final ProgressCommitResult first = await store.commitRun(
        const RunSummary(
          score: 35,
          highestStageReached: 3,
          cratesSmashed: 5,
          nearMissCount: 4,
          collectiblesPicked: 2,
        ),
      );

      expect(first.isNewHighScore, isTrue);
      expect(first.newlyUnlockedStage, 3);
      expect(
        first.newlyCompletedMissions.map((MissionProgress m) => m.id),
        containsAll(<String>['smash_crates', 'reach_stage_3']),
      );

      await store.updateSettings(selectedStartingStage: 3);
      final LocalPlayerProgressStore reloadedStore = LocalPlayerProgressStore();
      final PlayerProfile reloaded = await reloadedStore.loadProfile();

      expect(reloaded.highScore, 35);
      expect(reloaded.highestUnlockedStage, 3);
      expect(reloaded.selectedStartingStage, 3);
      expect(reloaded.totalCratesSmashed, 5);
      expect(reloaded.totalNearMisses, 4);
    });
  });
}
