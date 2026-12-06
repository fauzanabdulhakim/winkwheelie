import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wink_wheelie/core/constants/game_config.dart';
import 'package:wink_wheelie/domain/entities/game_status.dart';
import 'package:wink_wheelie/domain/entities/obstacle_type.dart';
import 'package:wink_wheelie/domain/entities/player_profile.dart';
import 'package:wink_wheelie/domain/entities/skill_state.dart';
import 'package:wink_wheelie/domain/entities/wave_pattern.dart';
import 'package:wink_wheelie/domain/repositories/game_audio_repository.dart';
import 'package:wink_wheelie/domain/repositories/player_progress_store.dart';
import 'package:wink_wheelie/domain/services/run_simulation.dart';
import 'package:wink_wheelie/presentation/viewmodels/game_viewmodel.dart';

class _InMemoryProgressStore implements PlayerProgressStore {
  _InMemoryProgressStore({
    int highScore = 5,
    bool muted = false,
    int highestUnlockedStage = 1,
    int selectedStartingStage = 1,
  }) : profile = PlayerProfile(
          highScore: highScore,
          audioMuted: muted,
          highestUnlockedStage: highestUnlockedStage,
          selectedStartingStage: selectedStartingStage,
        );

  PlayerProfile profile;
  int commitCount = 0;

  @override
  Future<PlayerProfile> loadProfile() async => profile;

  @override
  Future<PlayerProfile> updateSettings({
    bool? audioMuted,
    int? selectedStartingStage,
  }) async {
    profile = profile.copyWith(
      audioMuted: audioMuted,
      selectedStartingStage: selectedStartingStage,
    );
    return profile;
  }

  @override
  Future<ProgressCommitResult> commitRun(RunSummary summary) async {
    commitCount++;
    final ProgressCommitResult res = profile.applyRunSummary(summary);
    profile = res.profile;
    return res;
  }
}

class _SpyAudioRepository implements GameAudioRepository {
  bool _muted = false;
  int bgmStarts = 0;
  int bgmPauses = 0;
  int bgmResumes = 0;
  int bgmStops = 0;
  final Map<SoundEffect, int> sfxCounts = <SoundEffect, int>{};

  int countOf(SoundEffect effect) => sfxCounts[effect] ?? 0;

  @override
  bool get isMuted => _muted;

  @override
  Future<void> setMuted(bool muted) async => _muted = muted;

  @override
  Future<void> startBgm() async => bgmStarts++;

  @override
  Future<void> pauseBgm() async => bgmPauses++;

  @override
  Future<void> resumeBgm() async => bgmResumes++;

  @override
  Future<void> stopBgm() async => bgmStops++;

  @override
  Future<void> playSfx(SoundEffect effect) async {
    sfxCounts[effect] = (sfxCounts[effect] ?? 0) + 1;
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  group('GameViewModel (Mode Ketuk Layar, Skill, Stage, Audio, & ProgressStore)',
      () {
    test('initialize memuat profil, sinkronkan pratinjau Stage, tanpa SFX tombol palsu',
        () async {
      final _InMemoryProgressStore store = _InMemoryProgressStore(
        highScore: 22,
        highestUnlockedStage: 3,
        selectedStartingStage: 2,
      );
      final _SpyAudioRepository audio = _SpyAudioRepository();

      final GameViewModel vm = GameViewModel(
        simulation: RunSimulation(random: Random(10)),
        progressStore: store,
        audioRepository: audio,
      );

      await vm.initialize();

      expect(vm.highScore, 22);
      expect(vm.highestUnlockedStage, 3);
      expect(vm.selectedStartingStage, 2);
      expect(vm.stage.number, 2);
      // BGM langsung menyala di Lobi tanpa bunyi tombol palsu
      expect(audio.bgmStarts, 1);
      expect(audio.countOf(SoundEffect.button), 0);

      // Interaksi tombol Lobi memutar SFX tombol
      vm.playUiButtonSfx();
      expect(audio.countOf(SoundEffect.button), 1);

      vm.dispose();
    });

    test('selectStartingStage menerima Stage terbuka dan menolak Stage terkunci',
        () async {
      final _InMemoryProgressStore store = _InMemoryProgressStore(
        highestUnlockedStage: 3,
      );
      final _SpyAudioRepository audio = _SpyAudioRepository();
      final GameViewModel vm = GameViewModel(
        simulation: RunSimulation(random: Random(11)),
        progressStore: store,
        audioRepository: audio,
      );

      await vm.initialize();
      await vm.selectStartingStage(3);
      expect(vm.selectedStartingStage, 3);
      expect(vm.stage.number, 3);

      // Stage 4 masih terkunci -> harus diabaikan
      await vm.selectStartingStage(4);
      expect(vm.selectedStartingStage, 3);

      vm.startGame();
      expect(vm.status, GameStatus.playing);
      expect(vm.stage.number, 3);

      vm.dispose();
    });

    test('tap layar memicu lompat + Double Jump, dan triggerSkill mengaktifkan Dash & Shield',
        () async {
      final _InMemoryProgressStore store = _InMemoryProgressStore();
      final _SpyAudioRepository audio = _SpyAudioRepository();
      final GameViewModel vm = GameViewModel(
        simulation: RunSimulation(
          config: const RunConfig(initialSpawnDistance: 5000.0),
          random: Random(12),
        ),
        progressStore: store,
        audioRepository: audio,
      );

      await vm.initialize();
      vm.startGame();
      expect(audio.bgmStarts, 2);

      // Tap pertama di tanah -> lompat
      vm.triggerTapJump();
      vm.tick(0.03);
      expect(vm.worldSnapshot.runner.isGrounded, isFalse);
      expect(audio.countOf(SoundEffect.jump), 1);

      // Tap kedua di udara -> Double Jump
      vm.triggerTapJump();
      expect(vm.skills.doubleJumpAvailable, isFalse);
      expect(audio.countOf(SoundEffect.jump), 2);

      // Skill Dash & Shield via tombol HUD
      vm.triggerSkill(PlayerAction.wheelieDash);
      expect(vm.skills.isDashing, isTrue);
      expect(audio.countOf(SoundEffect.dash), 1);

      vm.triggerSkill(PlayerAction.energyShield);
      expect(vm.skills.shieldActive, isTrue);
      expect(audio.countOf(SoundEffect.shieldOn), 1);

      vm.dispose();
    });

    test('skor baru, pause/resume BGM, commitRun tepat 1x saat crash, dan simpan mute',
        () async {
      final _InMemoryProgressStore store = _InMemoryProgressStore(highScore: 1);
      final _SpyAudioRepository audio = _SpyAudioRepository();

      final GameViewModel vm = GameViewModel(
        simulation: RunSimulation(
          config: const RunConfig(
            initialSpawnDistance: 0.0,
            spawnStartX: GameConfig.runnerX + 55.0,
            scriptedWaves: <Wave>[
              Wave(
                id: 'score_then_crash',
                minStage: 1,
                recoveryGap: 800.0,
                spawns: <WaveSpawnSpec>[
                  WaveSpawnSpec(type: ObstacleType.banana, offsetX: -240.0),
                  WaveSpawnSpec(type: ObstacleType.banana, offsetX: -240.0),
                  WaveSpawnSpec(type: ObstacleType.woodenBox, offsetX: 90.0),
                ],
              ),
            ],
          ),
          random: Random(13),
        ),
        progressStore: store,
        audioRepository: audio,
      );

      await vm.initialize();
      vm.startGame();

      vm.tick(0.016);
      vm.tick(0.016);

      expect(vm.score, 2);
      expect(vm.highScore, 2);
      expect(vm.isNewHighScore, isTrue);
      expect(audio.countOf(SoundEffect.score), greaterThanOrEqualTo(1));
      // Belum memanggil commitRun di tengah Run (bebas race condition)
      expect(store.commitCount, 0);

      vm.pauseGame();
      expect(vm.status, GameStatus.paused);
      expect(audio.bgmPauses, 1);

      vm.resumeGame();
      expect(vm.status, GameStatus.playing);
      expect(audio.bgmResumes, 1);

      for (int i = 0; i < 20 && vm.status == GameStatus.playing; i++) {
        vm.tick(0.03);
      }
      await Future<void>.delayed(Duration.zero);

      expect(vm.status, GameStatus.gameOver);
      expect(audio.bgmStops, 1);
      expect(audio.countOf(SoundEffect.newRecord), 1);
      expect(store.commitCount, 1);
      expect(store.profile.highScore, 2);

      await vm.toggleAudioMuted();
      expect(vm.isAudioMuted, isTrue);
      expect(store.profile.audioMuted, isTrue);

      vm.dispose();
    });

    test('prepareAppExit menjeda gameplay dan menghentikan BGM', () async {
      final _InMemoryProgressStore store = _InMemoryProgressStore();
      final _SpyAudioRepository audio = _SpyAudioRepository();

      final GameViewModel vm = GameViewModel(
        simulation: RunSimulation(random: Random(16)),
        progressStore: store,
        audioRepository: audio,
      );

      await vm.initialize();
      vm.startGame();
      expect(vm.status, GameStatus.playing);

      await vm.prepareAppExit();

      expect(vm.status, GameStatus.paused);
      expect(audio.bgmStops, 1);

      vm.dispose();
    });
  });
}
